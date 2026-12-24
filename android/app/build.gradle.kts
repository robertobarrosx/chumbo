plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Plugins bring native code for every processor, and Flutter only for the ones
// asked for: the others would install and then fail to open.
val abis = mapOf("android-arm" to "armeabi-v7a", "android-arm64" to "arm64-v8a", "android-x64" to "x86_64")
val asked = (project.findProperty("target-platform") as String?)?.split(",")?.mapNotNull { abis[it] }

android {
    namespace = "com.robertobarros.chumbo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    if (asked != null) {
        packaging.jniLibs.excludes += (abis.values - asked.toSet()).map { "lib/$it/**" }
    }

    defaultConfig {
        applicationId = "com.robertobarros.chumbo"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Debug keys: enough to sideload over adb, not for store distribution.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
