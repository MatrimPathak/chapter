// The Android Gradle and Kotlin plugin versions come from the app's build
// (android/settings.gradle.kts): this plugin is only ever built inside it.
plugins {
    id("com.android.library")
    id("kotlin-android")
}

android {
    namespace = "com.chapterreads.chapter_focus"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        minSdk = 23
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
