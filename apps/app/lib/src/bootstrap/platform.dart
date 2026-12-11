import '../data/library_repository.dart';
import '../data/ocr.dart';
import '../data/scan_engine.dart';
import '../services/app_lock.dart';
import '../services/app_updater.dart';
import '../services/backup_files.dart';
import '../services/device_guard.dart';
import '../services/key_storage.dart';
import '../services/update_gate.dart';
import '../services/url_opener.dart';
import 'platform_native.dart' if (dart.library.js_interop) 'platform_web.dart' as impl;

/// Kết quả mở kho lúc khởi động.
sealed class LibraryOpenResult {
  const LibraryOpenResult();
}

final class LibraryReady extends LibraryOpenResult {
  const LibraryReady(this.repository);
  final LibraryRepository repository;
}

/// Có kho trên đĩa nhưng kho bí mật của máy không còn khóa (khôi phục máy, gỡ cài đặt dở).
final class LibraryKeyMissing extends LibraryOpenResult {
  const LibraryKeyMissing();
}

final class LibraryFailed extends LibraryOpenResult {
  const LibraryFailed(this.error);
  final Object error;
}

/// Mọi thứ phụ thuộc nền tảng mà giao diện cần.
abstract interface class PlatformBindings {
  KeyStorage get storage;
  PinCrypto get pin;
  BiometricAuth get biometric;
  String get coreVersion;

  /// Dò mép, nắn, lọc ảnh quét.
  ScanEngine get scan;

  /// Nhận dạng chữ trên máy + quản lý mô hình (web: không hỗ trợ).
  OcrBackend get ocr;

  /// Hộp chọn tệp của hệ điều hành cho xuất/nhập `.tsubak`.
  BackupFiles get backupFiles;

  /// Cổng phiên bản (A2, `APP_INTEGRITY.md` mục 2.2): bản kê có chữ ký, đệm ở thư mục hỗ trợ của app.
  UpdateChecker get updates;

  /// Cập nhật một chạm (DP-0003, `APP_INTEGRITY.md` mục 2.7).
  AppUpdater get updater;

  /// Tự kiểm bản chính thức (Android; nơi khác bản rỗng).
  DeviceGuard get guard;

  /// Mở trang ngoài app - chỉ URL trong danh sách trắng (`PRODUCT_POLICY.md` 3.9).
  UrlOpener get urls;

  /// Mở kho có sẵn hoặc tạo kho mới ở lần chạy đầu.
  Future<LibraryOpenResult> openLibrary();

  /// Xóa hẳn kho cũ (không đọc được nữa) và tạo kho mới.
  Future<LibraryOpenResult> resetLibrary();
}

/// Nạp lõi Rust (native) hoặc bản xem trước bộ nhớ (web).
Future<PlatformBindings> loadPlatform() => impl.loadPlatform();
