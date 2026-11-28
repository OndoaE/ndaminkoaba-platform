import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.example.ndaminkoaba_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Google sign-in note: register THIS applicationId + your debug/release
        // keystore SHA-1 as an Android OAuth Client in Google Cloud Console (see
        // README "OAuth sign-in setup"). No google-services.json or Gradle
        // plugin is needed — that's only required if this app also used
        // Firebase, which it doesn't.
        applicationId = "com.ndaminkoaba.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Without android/key.properties the release build would otherwise
            // be signed with the public debug key, which Play rejects and
            // anyone can forge. The guard below stops that for real release
            // artifacts. For a deliberate debug-signed release build (local
            // testing only), set allowDebugSigning=true in android/gradle.properties
            // or pass -PallowDebugSigning=true to Gradle.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

// Runs once the set of tasks to execute is known, so plain debug builds and IDE
// syncs are unaffected: only a request for a release APK/bundle can fail here.
gradle.taskGraph.whenReady {
    val releaseArtifactRequested = allTasks.any { task ->
        task.name.startsWith("assemble") && task.name.endsWith("Release") ||
            task.name.startsWith("bundle") && task.name.endsWith("Release")
    }
    val allowDebugSigning = project.findProperty("allowDebugSigning") == "true"
    if (releaseArtifactRequested && !keystorePropertiesFile.exists() && !allowDebugSigning) {
        throw GradleException(
            "android/key.properties is missing, so this release build would be signed " +
                "with the debug key. Create the keystore config (see README), or pass " +
                "-PallowDebugSigning=true if a debug-signed build is intended."
        )
    }
}

flutter {
    source = "../.."
}
