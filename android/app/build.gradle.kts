plugins {
    id("com.android.application")
    id("kotlin-android")
    // Firebase (needed for messaging/analytics processing)
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.cloud.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // ✅ Use Java 17 with AGP 8.x (recommended)
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // ✅ Required for flutter_local_notifications v17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.cloud.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// 👇 ADD THIS: dependencies block with desugaring lib
dependencies {
    // Required for core library desugaring (fixes your error)
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")

    // Optional: if you reference these directly; FlutterFire usually adds them via BOM
    // implementation("com.google.firebase:firebase-messaging:24.0.0")
    // implementation("com.google.firebase:firebase-analytics:22.0.0")
}
