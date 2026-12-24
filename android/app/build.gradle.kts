import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

dependencies {
    // The Mobile Ads SDK still requests WorkManager 2.7.0, whose generated
    // Room database fails after AGP 9 release optimization. Keep the runtime
    // on the current stable AndroidX version so release builds can start.
    implementation("androidx.work:work-runtime:2.11.2")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use(keystoreProperties::load)
}

android {
    namespace = "com.asenousy.bedoonkalaam"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.asenousy.bedoonkalaam.game"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            // CI reads these from its protected environment. Local releases
            // continue to use the ignored android/key.properties file.
            keyAlias = providers.environmentVariable("ANDROID_UPLOAD_KEY_ALIAS").orNull
                ?: keystoreProperties.getProperty("keyAlias")
            keyPassword = providers.environmentVariable("ANDROID_UPLOAD_KEY_PASSWORD").orNull
                ?: keystoreProperties.getProperty("keyPassword")
            storeFile = (providers.environmentVariable("ANDROID_UPLOAD_STORE_FILE").orNull
                ?: keystoreProperties.getProperty("storeFile"))?.let(::file)
            storePassword = providers.environmentVariable("ANDROID_UPLOAD_STORE_PASSWORD").orNull
                ?: keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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

// A Play reviewer must be able to preview the optional ad-free purchase state.
// Validate before any release task runs, including when a release is a dependency
// of a broader Gradle task. The code itself stays out of source control.
val appTaskPrefix = "${project.path}:"
gradle.taskGraph.whenReady {
    val buildsReleaseArtifact = allTasks.any { task ->
        task.path.startsWith(appTaskPrefix) &&
            task.name.endsWith("Release") &&
            (task.name.startsWith("bundle") || task.name.startsWith("assemble"))
    }
    if (buildsReleaseArtifact) {
        val reviewerCode = providers.gradleProperty("dart-defines").orNull
            .orEmpty()
            .split(',')
            .mapNotNull { encoded ->
                runCatching {
                    String(Base64.getDecoder().decode(encoded), Charsets.UTF_8)
                }.getOrNull()
            }
            .firstOrNull { it.startsWith("REVIEW_ACCESS_CODE=") }
            ?.substringAfter('=')

        check(reviewerCode?.matches(Regex("[A-Z0-9]{20,32}")) == true) {
            "Android release builds require REVIEW_ACCESS_CODE (20-32 uppercase letters or digits) via --dart-define."
        }
    }
}
