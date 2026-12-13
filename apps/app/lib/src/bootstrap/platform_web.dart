import '../data/memory_library.dart';
import '../data/ocr.dart';
import '../data/scan_engine.dart';
import '../services/app_lock.dart';
import '../services/app_updater.dart';
import '../services/backup_files.dart';
import '../services/device_guard.dart';
import '../services/key_storage.dart';
import '../services/update_gate.dart';
import '../services/url_opener.dart';
import 'platform.dart';

/// Web xem trước: chưa có lõi WASM (P11) ⇒ kho bộ nhớ, không khóa app, không sinh trắc.
Future<PlatformBindings> loadPlatform() async => _WebBindings();

final class _WebBindings implements PlatformBindings {
  @override
  final KeyStorage storage = MemoryKeyStorage();
  @override
  final PinCrypto pin = const _NoPin();
  @override
  final BiometricAuth biometric = const _NoBiometric();
  @override
  String get coreVersion => 'web-preview';
  @override
  final ScanEngine scan = const MemoryScanEngine();
  @override
  final OcrBackend ocr = const UnsupportedOcrBackend();
  @override
  final BackupFiles backupFiles = const _NoBackupFiles();
  @override
  final UpdateChecker updates = const NoUpdateChecker();
  @override
  final AppUpdater updater = const ManualAppUpdater();
  @override
  final DeviceGuard guard = const NoDeviceGuard();
  @override
  final UrlOpener urls = const SystemUrlOpener();

  @override
  Future<LibraryOpenResult> openLibrary() async => LibraryReady(MemoryLibraryRepository());

  @override
  Future<LibraryOpenResult> resetLibrary() => openLibrary();
}

final class _NoPin implements PinCrypto {
  const _NoPin();
  @override
  Future<String> createVerifier(String pin) async => throw UnsupportedError('web: không có khóa app');
  @override
  Future<bool> verify(String pin, String verifier) async => false;
  @override
  int lockoutSeconds(int failures) => 0;
}

final class _NoBiometric implements BiometricAuth {
  const _NoBiometric();
  @override
  Future<bool> available() async => false;
  @override
  Future<bool> authenticate(BiometricText text) async => false;
}

/// Web xem trước không có sao lưu (kho bộ nhớ, `repository.backup == null`).
final class _NoBackupFiles implements BackupFiles {
  const _NoBackupFiles();
  @override
  Future<ExportTarget?> chooseExport(String suggestedName) async => null;
  @override
  Future<ImportSource?> chooseImport() async => null;
}
