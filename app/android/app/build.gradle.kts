import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.inodes.brainbattle"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Permanent Play Store application ID (approved in Phase 0, DECISIONS.md Q1).
        applicationId = "com.inodes.brainbattle"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "Brain Battle Dev"
        }
        create("prod") {
            dimension = "env"
            manifestPlaceholders["appName"] = "Brain Battle"
        }
    }

    buildTypes {
        release {
            // Release signing is configured in Phase 5 from a keystore kept outside
            // the repository. Until then release builds use the debug key so that
            // `flutter run --release` works locally; never upload these builds.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Firebase settings from --dart-define-from-file must belong to the flavor
// being built. Builds without settings are offline-only and always allowed.
val firebaseSettings: Map<String, String> =
    (findProperty("dart-defines") as String?).orEmpty()
        .split(",")
        .filter { it.isNotEmpty() }
        .map { String(Base64.getDecoder().decode(it)) }
        .associate { it.substringBefore("=") to it.substringAfter("=") }
        .filterKeys { it.startsWith("FIREBASE_") || it.startsWith("GOOGLE_") }
        .filterValues { it.isNotEmpty() }

fun settingsProblem(flavor: String, buildType: String): String? {
    if (firebaseSettings.isEmpty()) return null
    val project = firebaseSettings["FIREBASE_PROJECT_ID"].orEmpty()
    val isDevProject = project.split("-").contains("dev")
    val usesEmulator = "FIREBASE_EMULATOR_HOST" in firebaseSettings
    val required = listOf(
        "FIREBASE_PROJECT_ID", "FIREBASE_API_KEY", "FIREBASE_APP_ID",
        "FIREBASE_SENDER_ID", "GOOGLE_SERVER_CLIENT_ID",
    )
    val missing = required - firebaseSettings.keys
    return when {
        missing.isNotEmpty() -> "missing: ${missing.joinToString()}"
        usesEmulator && (flavor != "dev" || buildType != "debug") ->
            "FIREBASE_EMULATOR_HOST is only for dev debug builds"
        flavor == "dev" && !isDevProject && !project.startsWith("demo-") ->
            "the dev flavor needs a project with \"dev\" in its id"
        flavor == "prod" && isDevProject -> "the prod flavor can't use a dev project"
        // Debug builds use App Check's debug provider, whose tokens must
        // never be registered in the production project.
        flavor == "prod" && buildType != "release" ->
            "the production project only accepts release builds"
        else -> null
    }
}

androidComponents {
    onVariants { variant ->
        val problem = settingsProblem(variant.flavorName.orEmpty(), variant.buildType.orEmpty())
        if (problem != null) {
            val name = variant.name.replaceFirstChar { it.uppercase() }
            tasks.configureEach {
                if (this.name == "pre${name}Build") {
                    doFirst { throw GradleException("Firebase settings refused for $name: $problem") }
                }
            }
        }
    }
}

flutter {
    source = "../.."
}
