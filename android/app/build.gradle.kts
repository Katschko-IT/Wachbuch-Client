import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use(keystoreProperties::load)
}

fun signingValue(propertyName: String, environmentName: String): String? =
    keystoreProperties.getProperty(propertyName)?.takeIf { it.isNotBlank() }
        ?: System.getenv(environmentName)?.takeIf { it.isNotBlank() }

val releaseStorePath = signingValue("storeFile", "ANDROID_KEYSTORE_PATH")
val releaseStorePassword = signingValue("storePassword", "ANDROID_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "ANDROID_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "ANDROID_KEY_PASSWORD")
val hasReleaseSigning =
    listOf(
        releaseStorePath,
        releaseStorePassword,
        releaseKeyAlias,
        releaseKeyPassword,
    ).all { !it.isNullOrBlank() }

val requireReleaseSigning =
    System.getenv("REQUIRE_RELEASE_SIGNING")?.equals("true", ignoreCase = true) == true
if (requireReleaseSigning && !hasReleaseSigning) {
    throw GradleException(
        "Production signing is required. Configure android/key.properties or the " +
            "ANDROID_KEYSTORE_PATH, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS and " +
            "ANDROID_KEY_PASSWORD environment variables.",
    )
}

android {
    namespace = "de.wachbuch.wachbuch_mobile"
    // permission_handler_android 14 kompiliert gegen API 37; Flutter setzt noch 36.
    // targetSdk bleibt beim Flutter-Standard, das Laufzeitverhalten ändert sich nicht.
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications (geplante Erinnerungen) braucht
        // Core-Library-Desugaring für java.time auf älteren Android-Versionen.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "de.wachbuch.mobile"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = rootProject.file(releaseStorePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
                enableV4Signing = true
            }
        }
    }

    flavorDimensions += "distribution"
    productFlavors {
        create("internal") {
            dimension = "distribution"
            applicationIdSuffix = ".internal"
            versionNameSuffix = "-internal"
            manifestPlaceholders["appLabel"] = "Staffeta Internal"
            manifestPlaceholders["appScheme"] = "wachbuch-internal"
            signingConfig = signingConfigs.getByName("debug")
        }
        // „production“ geht an Google Play, „direct“ ist dieselbe App als APK von
        // app.katschko.de mit Selbst-Update (docs/UPDATES.md). Gleiche Paket-ID und
        // gleicher Schlüssel, damit ein Wechsel ohne Deinstallation möglich bleibt.
        create("direct") {
            dimension = "distribution"
            manifestPlaceholders["appLabel"] = "Staffeta"
            manifestPlaceholders["appScheme"] = "wachbuch"
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        create("production") {
            dimension = "distribution"
            manifestPlaceholders["appLabel"] = "Staffeta"
            manifestPlaceholders["appScheme"] = "wachbuch"
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }

    sourceSets {
        // Leere Update-Schnittstelle für alle Varianten ohne Selbst-Update.
        getByName("internal").kotlin.srcDir("src/store/kotlin")
        getByName("production").kotlin.srcDir("src/store/kotlin")
    }

    buildTypes {
        debug {
            isMinifyEnabled = false
            isShrinkResources = false
        }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    lint {
        abortOnError = true
        checkReleaseBuilds = true
        warningsAsErrors = true
        lintConfig = file("lint.xml")
        // See lint.xml — AGP 9.3 BidirectionalTextDetector / JDK pairing.
        disable += "BidiSpoofing"
        htmlReport = true
        textReport = true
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
