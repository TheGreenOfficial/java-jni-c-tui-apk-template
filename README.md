# Android apk -  Use C to do stuffs in android linux (Simple Template)

A simple template I made because Android Studio was giving me too much pain didn't understand anything gradle or wahtever idk what it is was failing too many files and folders after this I understood some stuffs.

This lets me build an APK using **Java + C without Gradle or Android Studio**. The app can also communicate with Termux through a local TCP server, so I can use Termux as the interface and do most of my actual work in Java/C cuz idk how to make gui and xml and android stuffs much for now so lol..

## Setup

First, install Java:

```bash
sudo apt install openjdk-21-jdk
```

Then make the project directory in your home folder:

```bash
mkdir ~/pro
cd ~/pro
```

Put the folders/files from this repo inside `~/pro` so the structure looks like:

```text
~/pro/
├── app/
└── make
```

Then run:

```bash
chmod +x make
./make
```

## What `make` does

The script handles the Android build stuff for you.

If the required Android tools are not already inside `~/pro/sdk`, it downloads them and installs:

* Android command-line tools
* Android 34 platform
* Android Build Tools 34.0.0
* Android NDK

It then:

1. Compiles the C code into `libnative.so`
2. Compiles the Java code
3. Converts the Java classes to `classes.dex`
4. Creates the APK
5. Adds the native library
6. Zipaligns the APK
7. Signs the APK

The final APK will be:

```text
~/pro/build/app-debug.apk
```

You can copy it to your phone and install it.

**After opening it:**

The current example starts a local server on:

```text
127.0.0.1:8888
```

From Termux:

```bash
nc 127.0.0.1 8888
```

That's your tui like console application for android made over java socket to run my c progs inside android for some stuffs..

That's basically it. I made this so I don't have to deal with Android Studio/Gradle every time I want to mess around with Java, C, JNI, and Android stuff.
