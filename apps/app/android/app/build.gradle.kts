plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.tsumind.tsuscan"
    // androidx.biometric 1.4.0 đòi API 36.1 trở lên khi biên dịch; targetSdk vẫn theo Flutter.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.tsumind.tsuscan"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // API 26: mức thấp nhất đã kiểm build chéo SQLite3MC (phiếu 20261119-05) + Keystore AES/GCM của flutter_secure_storage.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Kênh phát hành (ADR-0016): `github` (APK, PackageInstaller, quyền REQUEST_INSTALL_PACKAGES chỉ ở src/github) và
    // `play` (AAB, In-App Updates). Cùng applicationId; khoá ký khác nhau ⇒ không cập nhật chéo. Kênh Dart đặt bằng
    // `--dart-define=TSUSCAN_CHANNEL=` và PHẢI khớp flavor.
    flavorDimensions += "kenh"
    productFlavors {
        // Vân tay SHA-256 chứng thư ký ghim lúc dựng cho tự kiểm bản chính thức (APP_INTEGRITY.md 2.3). `play`: để trống
        // tới Phase `⏰ Play Console` (thêm vân tay khoá Play App Signing) ⇒ không kiểm, không khoá nhầm.
        create("github") {
            dimension = "kenh"
            val pin = rootProject.file("../../../data/android/apk-signing-cert.sha256").readText().trim()
            // Sai khuôn ⇒ dựng đỏ (không lặng lẽ thành "không kiểm").
            require(Regex("^[0-9a-f]{64}(,[0-9a-f]{64})*$").matches(pin)) { "data/android/apk-signing-cert.sha256 sai khuôn" }
            buildConfigField("String", "SIGNING_CERT_SHA256", "\"$pin\"")
        }
        create("play") {
            dimension = "kenh"
            buildConfigField("String", "SIGNING_CERT_SHA256", "\"\"")
        }
    }

    buildFeatures { buildConfig = true }

    buildTypes {
        release {
            // Gradle (và mọi plugin/mã dựng bên thứ ba) KHÔNG bao giờ thấy khoá phát hành: bản dựng ký khoá debug, job ký
            // của release.yml (Phase A3) ký lại bằng apksigner trong Environment `release` rồi đối chiếu vân tay ghim.
            signingConfig = signingConfigs.getByName("debug")
            // Gia cố bản phát hành (APP_INTEGRITY.md 5.2: R8 thường, không full mode/làm rối).
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    testOptions { unitTests.isReturnDefaultValues = true }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
        // Cảnh báo = lỗi (LANGUAGE_SELECTION.md 5.2 điểm 4).
        allWarningsAsErrors = true
    }
}

flutter {
    source = "../.."
}

dependencies {
    // local_auth_android 2.3.0 kéo androidx.biometric 1.1.0, vốn hỏi FingerprintManagerCompat của androidx.core trên
    // Android 8/9. Từ androidx.core 1.18.0 lớp đó là bản rỗng (luôn false) ⇒ app báo "chưa cài sinh trắc" dù đã có vân
    // tay (thử máy ảo API 28, 13/12/2026). biometric 1.4.0 có FingerprintManagerCompat nội bộ. Gỡ khi local_auth_android
    // tự kéo biometric >= 1.4.0.
    implementation("androidx.biometric:biometric:1.4.0")
    // In-App Updates CHỈ ở bản Play; bản GitHub không có mã đóng của Google.
    "playImplementation"("com.google.android.play:app-update:2.1.0")
    testImplementation("junit:junit:4.13.2")
}
