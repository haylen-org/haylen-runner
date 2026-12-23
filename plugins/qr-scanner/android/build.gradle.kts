// Android library module of the Qr Scanner plugin. The tooling copies it into `plugins/qr-scanner` of the Android project that it generates for an app, which depends on it. The `haylen-plugin-api` library brings the faces of the plugin API that the `haylen` library of the app implements, and the module of the System Permissions plugin reaches it through the dependency that the tooling adds.
plugins {
    id("com.android.library")
}

android {
    namespace = "com.haylen.plugins.qrscanner"
    compileSdk {
        version = release(37) {
            minorApiLevel = 2
        }
    }

    defaultConfig {
        minSdk = 27
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

// The Android project of the app gives every module the engine version it builds with.
val haylenEngineVersion = extra["haylenEngineVersion"] as String

dependencies {
    implementation("dev.haylen:haylen-plugin-api:$haylenEngineVersion")
    implementation("com.google.android.gms:play-services-code-scanner:16.1.0")
}
