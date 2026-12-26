plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.scentory"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.scentory"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        manifestPlaceholders["ADMOB_APP_ID"] =
            providers.gradleProperty("ADMOB_APP_ID").orNull
                ?: "ca-app-pub-3940256099942544~6300978111"
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val productionAdsEnabled =
        providers.gradleProperty("ADMOB_PRODUCTION_ENABLED").orNull == "true"
    val productionBannerUnitId =
        providers.gradleProperty("ADMOB_BANNER_UNIT_ID").orNull.orEmpty()
    val productionAppId = providers.gradleProperty("ADMOB_APP_ID").orNull.orEmpty()
    tasks.configureEach {
        if ((name.startsWith("assemble", ignoreCase = true) &&
                name.contains("Release", ignoreCase = true)) ||
            name.startsWith("bundle", ignoreCase = true)
        ) {
            doFirst {
                require(productionAdsEnabled) {
                    "Release AdMob requires -PADMOB_PRODUCTION_ENABLED=true"
                }
                require(productionBannerUnitId.isNotBlank() &&
                    !productionBannerUnitId.contains("3940256099942544")
                ) { "Release requires a non-test -PADMOB_BANNER_UNIT_ID" }
                require(productionAppId.isNotBlank() &&
                    !productionAppId.contains("3940256099942544")
                ) { "Release requires a non-test -PADMOB_APP_ID" }
            }
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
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
