#!/usr/bin/env bash
set -e

# ============================================================
#  Manual Android APK build — no Gradle, no Android Studio.
#  Everything (SDK, NDK, build tools) lives inside ~/pro/sdk
#  so nothing touches your system outside this folder.
#  Run this from anywhere; it builds in ~/pro.
# ============================================================



PRO=~/pro
SDK="$PRO/sdk"
APP="$PRO/app"
BUILD="$PRO/build"

PKG="com.thegreen.test"
PKG_PATH="com/thegreen/test"

BUILD_TOOLS_VER="34.0.0"
PLATFORM_VER="android-34"
NDK_VER="27.0.12077973"

CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-15859902_latest.zip"

#rerun leanup
rm -rf ~/pro/build
# rm -rf "$BUILD/classes" "$BUILD/dex"

# ------------------------------------------------------------
echo "== 1. Directory structure =="
mkdir -p "$SDK"
mkdir -p "$APP/java/$PKG_PATH"
mkdir -p "$APP/cpp"
mkdir -p "$BUILD/classes" "$BUILD/dex" "$BUILD/libs/arm64-v8a"

# ------------------------------------------------------------
echo "== 2. Command-line tools (sdkmanager) =="
if [ ! -d "$SDK/cmdline-tools/latest" ]; then
    cd "$SDK"
    wget -q --show-progress "$CMDLINE_TOOLS_URL" -O cmdline-tools.zip
    unzip -q cmdline-tools.zip -d cmdline-tools-tmp
    mkdir -p cmdline-tools
    mv cmdline-tools-tmp/cmdline-tools "$SDK/cmdline-tools/latest"
    rm -rf cmdline-tools-tmp cmdline-tools.zip
fi

SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"

echo "== 3. Installing platform, build-tools, NDK (into $SDK) =="
yes | "$SDKMANAGER" --sdk_root="$SDK" --licenses > /dev/null
"$SDKMANAGER" --sdk_root="$SDK" \
    "platforms;$PLATFORM_VER" \
    "build-tools;$BUILD_TOOLS_VER" \
    "ndk;$NDK_VER"

BUILD_TOOLS="$SDK/build-tools/$BUILD_TOOLS_VER"
PLATFORM_JAR="$SDK/platforms/$PLATFORM_VER/android.jar"
NDK_CLANG="$SDK/ndk/$NDK_VER/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang"

# ------------------------------------------------------------
echo "== 4. Compiling native.c -> libnative.so (arm64, via NDK clang) =="
"$NDK_CLANG" -shared -fPIC -o "$BUILD/libs/arm64-v8a/libnative.so" "$APP/cpp/native.c"

echo "== 5. Compiling Java -> .class (against android.jar) =="
javac -source 8 -target 8 \
    -bootclasspath "$PLATFORM_JAR" \
    -d "$BUILD/classes" \
    "$APP/java/$PKG_PATH"/*.java

echo "== 6. Converting .class -> classes.dex (d8) =="
"$BUILD_TOOLS/d8" --output "$BUILD/dex" $(find "$BUILD/classes" -name "*.class")

echo "== 7. Linking resources + manifest -> base APK (aapt2) =="
"$BUILD_TOOLS/aapt2" link \
    -I "$PLATFORM_JAR" \
    --manifest "$APP/AndroidManifest.xml" \
    -o "$BUILD/base.apk"

echo "== 8. Injecting classes.dex and libnative.so into the APK =="
cd "$BUILD"
cp base.apk unsigned.apk
zip -uj unsigned.apk dex/classes.dex
mkdir -p lib/arm64-v8a
cp libs/arm64-v8a/libnative.so lib/arm64-v8a/
zip -ur unsigned.apk lib/arm64-v8a/libnative.so
cd "$PRO"

echo "== 9. Zipaligning =="
"$BUILD_TOOLS/zipalign" -f -p 4 "$BUILD/unsigned.apk" "$BUILD/aligned.apk"

echo "== 10. Generating a debug key (first run only) and signing =="
if [ ! -f "$BUILD/debug.keystore" ]; then
    keytool -genkeypair -v \
        -keystore "$BUILD/debug.keystore" \
        -alias androiddebugkey \
        -keyalg RSA -keysize 2048 -validity 10000 \
        -storepass android -keypass android \
        -dname "CN=Debug,O=Debug,C=US"
fi

"$BUILD_TOOLS/apksigner" sign \
    --ks "$BUILD/debug.keystore" --ks-pass pass:android --key-pass pass:android \
    --out "$BUILD/app-debug.apk" "$BUILD/aligned.apk"

"$BUILD_TOOLS/apksigner" verify "$BUILD/app-debug.apk"

echo ""
echo "============================================="
echo " DONE. APK is at: $BUILD/app-debug.apk"
echo " Install on a connected phone with:"
echo "   $SDK/platform-tools/adb install -r $BUILD/app-debug.apk"
echo " Or just copy app-debug.apk to the phone and tap it."
echo "============================================="
