
#include <jni.h>
#include <string.h>
#include <stdio.h>

JNIEXPORT jstring JNICALL
Java_com_thegreen_test_TuiServerService_do_1shi(JNIEnv *env, jobject obj)
{

    // make it here in c

    return (*env)->NewStringUTF(env, "done");
}
