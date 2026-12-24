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

// Push über Firebase Cloud Messaging (docs/PUSH.md). Die vier Werte stehen auch
// in der fertigen App und sind nicht geheim. Fehlt einer, baut und läuft die App
// ohne Push. Quelle: Gradle-Eigenschaft oder Umgebungsvariable gleichen Namens.
val firebaseNames =
    listOf(
        "FIREBASE_PROJECT_ID",
        "FIREBASE_APPLICATION_ID",
        "FIREBASE_API_KEY",
        "FIREBASE_SENDER_ID",
    )
val firebaseValues =
    firebaseNames.associateWith { name ->
        val value =
            providers.gradleProperty(name).orElse(providers.environmentVariable(name)).getOrElse("").trim()
        if (!Regex("[A-Za-z0-9:_-]*").matches(value)) throw GradleException("$name enthält unerwartete Zeichen.")
        value
    }
if (firebaseValues.values.any { it.isEmpty() } && firebaseValues.values.any { it.isNotEmpty() }) {
    logger.warn(
        "Push bleibt aus, es fehlt: " + firebaseValues.filterValues { it.isEmpty() }.keys.joinToString(),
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

    buildFeatures {
        buildConfig = true
    }

    defaultConfig {
        applicationId = "de.wachbuch.mobile"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        firebaseValues.forEach { (name, value) -> buildConfigField("String", name, "\"$value\"") }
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
            // Andere Paket-ID, in Firebase nicht angemeldet: immer ohne Push.
            firebaseNames.forEach { buildConfigField("String", it, "\"\"") }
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
    // Bewusst ohne Firebase Analytics und ohne google-services-Plugin.
    implementation("com.google.firebase:firebase-messaging:26.0.3")
    // Videos für den Chat verkleinern. Dieselbe Media3-Fassung wie in
    // video_player_android, sonst passen die Bibliotheken nicht zusammen.
    //noinspection GradleDependency
    implementation("androidx.media3:media3-transformer:1.9.2")
    //noinspection GradleDependency
    implementation("androidx.media3:media3-effect:1.9.2")
    constraints {
        implementation("com.google.guava:guava:33.7.2-android") {
            because("Media3 zieht 33.3.1 mit GHSA-xxph-c9ww-hj94")
        }
    }
}
