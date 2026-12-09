import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Parte 9H. El entorno llega en las --dart-define de Flutter, las mismas que
// lee la app (config/*.json). Flutter las pasa a Gradle en base64, separadas
// por comas.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        .orEmpty()
        .split(",")
        .filter { it.isNotBlank() }
        .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
        .filter { it.contains("=") }
        .associate { it.substringBefore("=") to it.substringAfter("=") }

// La versión de tiendas (APP_ENV=prod) es "Al Paso", pe.alpaso.app. Todas las
// demás son "Al Paso DEMO", pe.alpaso.app.demo, con su propio ícono: así las
// dos conviven en el mismo teléfono y nadie confunde la demo con la real.
val isProd = dartDefines["APP_ENV"] == "prod"

// Firma propia (docs/FIRMA-ANDROID.md). android/key.properties y la llave
// nunca se suben al repositorio: los crea el dueño en su laptop, o la
// automatización con los secretos de GitHub.
val keyProperties =
    Properties().apply {
        val file = rootProject.file("key.properties")
        if (file.exists()) FileInputStream(file).use { load(it) }
    }
val hasReleaseKey =
    listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
        .all { !keyProperties.getProperty(it).isNullOrBlank() }

// La versión de tiendas no se compila con la llave de depuración: Google Play
// la rechaza y cada APK nuevo obligaría a desinstalar el anterior.
val buildsRelease =
    gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
if (isProd && buildsRelease && !hasReleaseKey) {
    throw GradleException(
        "La versión de tiendas (APP_ENV=prod) necesita la firma propia y falta " +
            "android/key.properties. Ver docs/FIRMA-ANDROID.md."
    )
}

android {
    namespace = "pe.alpaso.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = if (isProd) "pe.alpaso.app" else "pe.alpaso.app.demo"
        manifestPlaceholders["appLabel"] = if (isProd) "Al Paso" else "Al Paso DEMO"
        manifestPlaceholders["appIcon"] =
            if (isProd) "@mipmap/ic_launcher" else "@mipmap/ic_launcher_demo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // El número de compilación (--build-number) es el versionCode. La app lo
        // compara con la versión mínima del servidor (parte 9E), así que no
        // cambia con el tipo de procesador: ver force-version-code-ignoring-abi
        // en gradle.properties.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Sin llave propia, la demo se firma con la de depuración, como
            // antes de la parte 9H. La de tiendas no llega aquí sin llave.
            signingConfig =
                signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }

    // El APK demo se reparte como archivo suelto y se descarga con datos
    // móviles: sus librerías van comprimidas para que pese menos. La versión de
    // tiendas no lo necesita, porque Google Play arma un paquete por teléfono.
    packaging {
        jniLibs {
            useLegacyPackaging = !isProd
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
