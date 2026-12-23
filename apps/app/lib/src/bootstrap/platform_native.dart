import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:path_provider/path_provider.dart';

import '../app_version.dart';
import '../bridge/generated/api.dart' as api;
import '../bridge/generated/api/library.dart' show LibraryHandle, generateDbKey, libraryExists;
import '../bridge/generated/api/pin.dart' as pin_api;
import '../bridge/generated/frb_generated.dart';
import '../data/library_repository.dart';
import '../data/ocr.dart';
import '../data/rust_ocr_backend.dart';
import '../data/scan_engine.dart';
import '../services/app_lock.dart';
import '../services/app_updater.dart';
import '../services/backup_files.dart';
import '../services/backup_files_system.dart';
import '../services/device_guard.dart';
import '../services/key_storage.dart';
import '../services/update_gate.dart';
import '../services/url_opener.dart';
import 'platform.dart';

Future<PlatformBindings> loadPlatform() async {
  await RustLib.init();
  final support = await getApplicationSupportDirectory();
  final sep = Platform.pathSeparator;
  final updates = RustUpdateChecker(
    cacheDir: '${support.path}${sep}versions',
    current: appVersion,
    channel: appChannel,
    platform: Platform.operatingSystem,
  );
  // Android: `<cacheDir>/update` - Kotlin chỉ nhận APK trong đúng thư mục này. Windows (P10) và nơi khác: Tải thủ công.
  final AppUpdater updater = Platform.isAndroid
      ? AndroidAppUpdater(
          current: appVersion,
          channel: appChannel,
          tempDir: AndroidAppUpdater.tempDirFor((await getApplicationCacheDirectory()).path),
        )
      : const ManualAppUpdater();
  // Dọn APK còn lại của lượt cập nhật trước (hệ điều hành dừng app khi thay gói nên không dọn được lúc đó).
  updater.clean();
  return _NativeBindings(
    SecureKeyStorage(),
    '${support.path}${sep}library',
    RustOcrBackend('${support.path}${sep}models'),
    updates,
    updater,
  );
}

final class _NativeBindings implements PlatformBindings {
  _NativeBindings(this.storage, this._root, this.ocr, this.updates, this.updater);

  @override
  final UpdateChecker updates;
  @override
  final AppUpdater updater;
  @override
  final DeviceGuard guard = ChannelDeviceGuard.forPlatform();
  @override
  final UrlOpener urls = const SystemUrlOpener();

  @override
  final KeyStorage storage;
  final String _root;
  @override
  final PinCrypto pin = const _RustPin();
  @override
  final BiometricAuth biometric = _LocalBiometric();
  @override
  String get coreVersion => api.coreVersion();
  @override
  final ScanEngine scan = const RustScanEngine();
  @override
  final OcrBackend ocr;
  @override
  final BackupFiles backupFiles = const SystemBackupFiles();

  @override
  Future<LibraryOpenResult> openLibrary() async {
    try {
      final stored = await storage.read(SecretKeys.dbKey);
      if (libraryExists(root: _root)) {
        if (stored == null) return const LibraryKeyMissing();
        final h = await LibraryHandle.open(root: _root, dbKey: base64Decode(stored));
        await _purgeExpiredTrash(h);
        return LibraryReady(RustLibraryRepository(h));
      }
      return await _create();
    } on ApiError catch (e) {
      return e.kind == ApiErrorKind.wrongKey ? const LibraryKeyMissing() : LibraryFailed(e);
    } on Object catch (e) {
      return LibraryFailed(e);
    }
  }

  /// Xóa hẳn tài liệu đã nằm trong thùng rác quá 30 ngày. Lỗi ở đây không được chặn việc mở kho (thử lại lần sau).
  static Future<void> _purgeExpiredTrash(LibraryHandle h) async {
    try {
      await h.purgeTrash(expiredOnly: true);
    } on Object catch (e) {
      debugPrint('dọn thùng rác lỗi: ${e.runtimeType}');
    }
  }

  Future<LibraryOpenResult> _create() async {
    // Ghi khóa vào kho bí mật TRƯỚC khi tạo kho: nếu ghi lỗi thì chưa có dữ liệu nào bị mã hóa bằng khóa mất.
    final key = await generateDbKey();
    await storage.write(SecretKeys.dbKey, base64Encode(key));
    key.fillRange(0, key.length, 0);
    final stored = await storage.read(SecretKeys.dbKey);
    if (stored == null) throw StateError('kho bí mật không lưu được khóa');
    final h = await LibraryHandle.create(root: _root, dbKey: base64Decode(stored));
    return LibraryReady(RustLibraryRepository(h));
  }

  @override
  Future<LibraryOpenResult> resetLibrary() async {
    try {
      final dir = Directory(_root);
      if (dir.existsSync()) await dir.delete(recursive: true);
      await storage.delete(SecretKeys.dbKey);
      return await _create();
    } on Object catch (e) {
      return LibraryFailed(e);
    }
  }
}

final class _RustPin implements PinCrypto {
  const _RustPin();
  @override
  Future<String> createVerifier(String pin) => pin_api.pinCreateVerifier(pin: pin);
  @override
  Future<bool> verify(String pin, String verifier) async {
    try {
      return await pin_api.pinVerify(pin: pin, verifier: verifier);
    } on ApiError {
      return false;
    }
  }

  @override
  int lockoutSeconds(int failures) => pin_api.pinLockoutSeconds(failures: failures);
}

final class _LocalBiometric implements BiometricAuth {
  final _auth = LocalAuthentication();

  // local_auth chưa có bản Linux.
  bool get _platformHasPlugin => !Platform.isLinux;

  @override
  Future<bool> available() async {
    if (!_platformHasPlugin) return false;
    try {
      return await _auth.isDeviceSupported() && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> authenticate(BiometricText text) async {
    if (!_platformHasPlugin) return false;
    try {
      return await _auth.authenticate(
        localizedReason: text.reason,
        biometricOnly: true,
        authMessages: [AndroidAuthMessages(signInTitle: text.title, signInHint: text.hint, cancelButton: text.cancel)],
      );
    } on PlatformException {
      return false;
    } on LocalAuthException {
      return false;
    }
  }
}
