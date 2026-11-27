import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import java.nio.file.Files
import java.nio.file.StandardCopyOption

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.stone_paper"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlin {
        compilerOptions {
            jvmTarget = JvmTarget.JVM_11
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.stone_paper"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
    }

    buildTypes {
        debug {
            // Apply keep rules even in debug so MediaPipe protobuf fields survive R8 in debug APKs.
            isMinifyEnabled = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    androidResources {
        noCompress += listOf("task", "tflite")
    }
}

dependencies {
    implementation("com.google.mediapipe:tasks-vision:0.10.35")
}

flutter {
    source = "../.."
}

val syncFlutterApks by tasks.registering {
    doLast {
        val flutterApkDir = rootProject.file("../build/app/outputs/flutter-apk")
        flutterApkDir.mkdirs()
        val buildDir = project.layout.buildDirectory.asFile.get()

        val flutterOutputDir = buildDir.resolve("outputs/flutter-apk")
        var syncedFromFlutter = false

        if (flutterOutputDir.exists()) {
            flutterOutputDir.listFiles()?.forEach { file ->
                if (file.isFile && file.extension == "apk") {
                    val dest = flutterApkDir.resolve(file.name)
                    if (!dest.exists() || dest.length() != file.length() || dest.lastModified() < file.lastModified()) {
                        try {
                            Files.copy(
                                file.toPath(),
                                dest.toPath(),
                                StandardCopyOption.REPLACE_EXISTING
                            )
                            logger.lifecycle("Syncing APK to Flutter expected location: ${dest.absolutePath}")
                        } catch (_: Exception) {
                            try {
                                Thread.sleep(200)
                                Files.copy(
                                    file.toPath(),
                                    dest.toPath(),
                                    StandardCopyOption.REPLACE_EXISTING
                                )
                            } catch (e: Exception) {
                                logger.warn("Could not copy ${file.name} to ${dest.absolutePath}: ${e.message}")
                            }
                        }
                    }
                    syncedFromFlutter = true
                }
            }
        }

        // Only fall back to AGP output dir if flutter-apk output directory did not produce APKs
        if (!syncedFromFlutter) {
            val agpOutputDir = buildDir.resolve("outputs/apk")
            if (agpOutputDir.exists()) {
                agpOutputDir.walkTopDown().filter { it.isFile && it.extension == "apk" }.forEach { file ->
                    val dest = flutterApkDir.resolve(file.name)
                    if (!dest.exists() || dest.length() != file.length() || dest.lastModified() < file.lastModified()) {
                        try {
                            Files.copy(
                                file.toPath(),
                                dest.toPath(),
                                StandardCopyOption.REPLACE_EXISTING
                            )
                            logger.lifecycle("Syncing AGP APK to Flutter expected location: ${dest.absolutePath}")
                        } catch (e: Exception) {
                            logger.warn("Could not copy AGP APK ${file.name}: ${e.message}")
                        }
                    }
                }
            }
        }
    }
}

tasks.matching { it.name.startsWith("assemble") }.configureEach {
    finalizedBy(syncFlutterApks)
}



