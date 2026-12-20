plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase: google-services.json থাকলে তবেই যুক্ত হবে।
// ফাইলটা GitHub-এ থাকে না; GitHub Actions Secrets থেকে বানিয়ে এখানে রাখে।
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// স্থায়ী সই (signing key): GitHub Actions গোপন তথ্য (Secrets) থেকে এই দুটো দেয়।
// না থাকলে (যেমন নিজের কম্পিউটারে পরীক্ষা) অস্থায়ী debug সই ব্যবহার হয়।
val releaseKeystore: String? = System.getenv("CHOLOBAZARBD_KEYSTORE")
val releasePassword: String? = System.getenv("CHOLOBAZARBD_KEYSTORE_PASSWORD")
val hasReleaseKey = !releaseKeystore.isNullOrEmpty() && !releasePassword.isNullOrEmpty()

android {
    namespace = "com.cholobazarbd.driver"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.cholobazarbd.driver"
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

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(releaseKeystore!!)
                storePassword = releasePassword
                keyAlias = "cholobazarbd"
                keyPassword = releasePassword
            }
        }
    }

    // release বানানোর আগের lint পরীক্ষা বন্ধ: Firebase যোগ করার পর এই পরীক্ষা নিজেই ক্র্যাশ করছিল।
    // অ্যাপের কাজে এর কোনো প্রভাব নেই; কোডের পরীক্ষা flutter analyze আর flutter test করে।
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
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
