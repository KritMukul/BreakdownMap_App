import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The Google Maps key for the native Android manifest. --dart-define only
// reaches Dart code, not AndroidManifest.xml, so it needs its own file:
// secrets.properties (gitignored). Copy secrets.properties.example to make
// one. There is deliberately no checked-in fallback — the build fails with a
// clear message instead of shipping a shared key.
val secretsFile = rootProject.file("../secrets.properties")
val secrets = Properties()
if (secretsFile.exists()) {
    FileInputStream(secretsFile).use { secrets.load(it) }
}
val mapsApiKey: String =
    secrets.getProperty("MAPS_API_KEY")
        ?: System.getenv("MAPS_API_KEY")
        ?: throw GradleException(
            "MAPS_API_KEY is not set. Copy secrets.properties.example to " +
                "secrets.properties and fill in your Google Maps key."
        )

android {
    namespace = "com.example.breakdown_map"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.breakdown_map"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true

        // Fills in ${mapsApiKey} in AndroidManifest.xml.
        manifestPlaceholders["mapsApiKey"] = mapsApiKey
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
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
