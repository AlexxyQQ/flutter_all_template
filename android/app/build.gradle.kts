import java.io.FileInputStream
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    // brick:if use_firebase
    id("com.google.gms.google-services")
    // brick:end
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// Release signing — reads android/key.properties (git-ignored).
// See docs/CODE_SIGNING.md. If the file is missing, release builds FAIL
// (see the taskGraph check below) so a debug-signed APK/AAB is never produced
// by accident. Debug builds and tests are unaffected. To test a release build
// locally with the debug key, pass -Pallow-debug-signing=true (such builds can
// NOT be uploaded to Google Play).
// ---------------------------------------------------------------------------
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    // To rename the app: change BOTH `namespace` and `applicationId`, move
    // MainActivity.kt to the matching package folder, and update the iOS
    // PRODUCT_BUNDLE_IDENTIFIER in Xcode. Then re-run `flutterfire configure`.
    namespace = "com.alexxy.flutter_all_template"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Unique Application ID (https://developer.android.com/studio/build/application-id.html).
        // Change it before your first Play Store upload — it can never change afterwards.
        applicationId = "com.alexxy.flutter_all_template"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // The debug fallback only keeps configuration valid; the taskGraph
            // check below refuses to actually run a release task with it.
            signingConfig =
                signingConfigs.getByName(if (hasReleaseKeystore) "release" else "debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

// Fail closed: a release build without android/key.properties must not silently
// fall back to the debug key. Checked on the task graph (not at configuration
// time) so `assembleDebug`, tests and IDE sync still work without the file.
gradle.taskGraph.whenReady {
    val releaseTaskName = Regex("^(assemble|bundle|package|sign|validateSigning).*Release.*$")
    val buildsRelease = allTasks.any { it.project == project && releaseTaskName.matches(it.name) }
    if (buildsRelease && !hasReleaseKeystore) {
        if (project.findProperty("allow-debug-signing") == "true") {
            logger.warn(
                "WARNING: android/key.properties not found — release signed with the " +
                    "DEBUG key (-Pallow-debug-signing=true). Not publishable.",
            )
        } else {
            throw GradleException(
                "android/key.properties not found: refusing to sign a release build with " +
                    "the debug key. Create the keystore (docs/CODE_SIGNING.md), or pass " +
                    "-Pallow-debug-signing=true for a local, non-publishable release build.",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
