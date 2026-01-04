// android/app/build.gradle.kts

plugins {
    id("com.android.application")
    id("kotlin-android")
    // El plugin de Flutter debe ir después de Android y Kotlin
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.gestor_tiempo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    defaultConfig {
        applicationId = "com.example.gestor_tiempo"

        // Estos valores los toma del objeto `flutter` generado por el plugin
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // 🔴 AQUÍ activamos el desugaring
    compileOptions {
        // versión de Java que usa tu app
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17

        // MUY IMPORTANTE: esto es lo que pide flutter_local_notifications
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    buildTypes {
        release {
            // Firma con la clave de debug por ahora
            signingConfig = signingConfigs.getByName("debug")
            // (opcional) puedes activar proguard más adelante
            // isMinifyEnabled = true
        }
    }
}

flutter {
    source = "../.."
}

// 🔴 DEPENDENCIAS EXTRA DEL MÓDULO APP
dependencies {
    // Necesario para usar las APIs java.time y demás con desugaring
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}
