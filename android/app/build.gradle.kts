import java.util.Properties

plugins {
    id("com.android.application")
}

// Release signing — keystore.properties + keystore/ are gitignored; if absent,
// the release build falls back to unsigned.
val keystoreProps = Properties().apply {
    val f = rootProject.file("keystore.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val hasReleaseKey = keystoreProps["storeFile"] != null
val tuigoVersion = providers.gradleProperty("tuigoVersion").orElse("0.2.1")
fun versionCodeFor(version: String): Int {
    val parts = version.split('.')
    require(parts.size == 3) { "tuigoVersion must be MAJOR.MINOR.PATCH: $version" }
    val major = parts[0].toIntOrNull()
        ?: throw IllegalArgumentException("Invalid major version in tuigoVersion: $version")
    val minor = parts[1].toIntOrNull()
        ?: throw IllegalArgumentException("Invalid minor version in tuigoVersion: $version")
    val patch = parts[2].toIntOrNull()
        ?: throw IllegalArgumentException("Invalid patch version in tuigoVersion: $version")
    require(major in 0..99) { "Invalid major version in tuigoVersion: $version" }
    require(minor in 0..99) { "Invalid minor version in tuigoVersion: $version" }
    require(patch in 0..99) { "Invalid patch version in tuigoVersion: $version" }
    return major * 10000 + minor * 100 + patch
}

android {
    namespace = "com.tuigo"
    compileSdk {
        version = release(37)
    }

    defaultConfig {
        applicationId = "com.tuigo.tiengviet"
        minSdk {
            version = release(26)
        }
        targetSdk {
            version = release(37)
        }
        versionCode = versionCodeFor(tuigoVersion.get())
        versionName = providers.gradleProperty("tuigoVersion").orElse("0.2.1").get()
        testInstrumentationRunner = "com.tuigo.MobileSmokeTest"
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = rootProject.file(keystoreProps["storeFile"] as String)
                storePassword = keystoreProps["storePassword"] as String
                keyAlias = keystoreProps["keyAlias"] as String
                keyPassword = keystoreProps["keyPassword"] as String
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            optimization {
                enable = true
            }
            if (hasReleaseKey) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    implementation(project(":engine"))
    // Inline-autofill suggestion styling (chips rendered by autofill providers).
    implementation("androidx.autofill:autofill:1.3.0")
    implementation("com.google.android.flexbox:flexbox:3.0.0")
    // FileProvider for re-pasting clipboard-history images via commitContent.
    implementation("androidx.core:core:1.20.0")
}
