pluginManagement {
    repositories {
        maven { url = uri("/home/overl1te/Documents/GitHub/kinetra/android/local_repo") }

        // 1. Движок Flutter (Китайское зеркало)
        maven { url = uri("https://storage.flutter-io.cn/download.flutter.io") }
        
        // 2. Google и Maven Central (Зеркала Huawei и Alibaba)
        maven { url = uri("https://repo.huaweicloud.com/repository/google/") }
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        
        maven { url = uri("https://repo.huaweicloud.com/repository/maven/") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        
        // 3. Плагины Gradle
        maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
        
        // 4. Fallback (на всякий случай)
        google()
        mavenCentral()
        gradlePluginPortal()
    }

    val localPropertiesFile = java.io.File(rootDir, "local.properties")
    if (localPropertiesFile.exists()) {
        val properties = java.util.Properties()
        properties.load(java.io.FileInputStream(localPropertiesFile))
        val flutterSdkPath = properties.getProperty("flutter.sdk")
        
        if (flutterSdkPath != null) {
            includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")
        }
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.2.1" apply false
    id("org.jetbrains.kotlin.android") version "1.9.24" apply false
}

dependencyResolutionManagement {
    // 👇 ВОТ ЭТО ИСПРАВЛЕНИЕ.
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    
    repositories {
        // 👇 ДОБАВЛЯЕМ ЛОКАЛЬНЫЙ РЕПО СЮДА!
        maven { url = uri("/home/overl1te/Documents/GitHub/kinetra/android/local_repo") }
        maven { url = uri("https://storage.googleapis.com/download.flutter.io") }
        maven { url = uri("https://storage.flutter-io.cn/download.flutter.io") }
        
        maven { url = uri("https://repo.huaweicloud.com/repository/google/") }
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        
        maven { url = uri("https://repo.huaweicloud.com/repository/maven/") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
       
        maven { url = uri("https://jitpack.io") }
        
        google()
        mavenCentral()
    }
}

include(":app")