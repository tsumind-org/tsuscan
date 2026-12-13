import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsuscan/src/bootstrap/platform.dart';
import 'package:tsuscan/src/data/library_repository.dart';
import 'package:tsuscan/src/data/memory_library.dart';
import 'package:tsuscan/src/data/ocr.dart';
import 'package:tsuscan/src/data/scan_engine.dart';
import 'package:tsuscan/src/services/app_lock.dart';
import 'package:tsuscan/src/services/app_updater.dart';
import 'package:tsuscan/src/services/backup_files.dart';
import 'package:tsuscan/src/services/device_guard.dart';
import 'package:tsuscan/src/services/key_storage.dart';
import 'package:tsuscan/src/services/settings_store.dart';
import 'package:tsuscan/src/services/update_gate.dart';
import 'package:tsuscan/src/services/url_opener.dart';

/// PIN giả: bộ kiểm = `fake$<pin>` (logic mật mã thật được test trong crate Rust).
final class FakePin implements PinCrypto {
  @override
  Future<String> createVerifier(String pin) async => 'fake\$$pin';
  @override
  Future<bool> verify(String pin, String verifier) async => verifier == 'fake\$$pin';
  @override
  int lockoutSeconds(int failures) => failures < 5 ? 0 : 30;
}

final class FakeBiometric implements BiometricAuth {
  FakeBiometric({this.ok = false});
  bool ok;
  int calls = 0;
  BiometricText? lastText;
  @override
  Future<bool> available() async => ok;
  @override
  Future<bool> authenticate(BiometricText text) async {
    calls++;
    lastText = text;
    return ok;
  }
}

/// Nền tảng giả: kho bộ nhớ nhưng báo "persistent" để màn cài đặt hiện phần khóa app.
final class FakePlatform implements PlatformBindings {
  FakePlatform({MemoryLibraryRepository? repo}) : repo = repo ?? MemoryLibraryRepository(persistent: true);
  final MemoryLibraryRepository repo;
  @override
  final KeyStorage storage = MemoryKeyStorage();
  @override
  final PinCrypto pin = FakePin();
  @override
  final FakeBiometric biometric = FakeBiometric();
  @override
  String get coreVersion => '0.1.0';
  @override
  ScanEngine scan = const MemoryScanEngine();
  @override
  FakeOcrBackend ocr = FakeOcrBackend();
  @override
  FakeBackupFiles backupFiles = FakeBackupFiles();
  @override
  UpdateChecker updates = const NoUpdateChecker();
  @override
  AppUpdater updater = const ManualAppUpdater();
  @override
  DeviceGuard guard = const NoDeviceGuard();
  @override
  FakeUrlOpener urls = FakeUrlOpener();
  LibraryOpenResult result = const LibraryKeyMissing();
  bool useResult = false;
  int resets = 0;

  @override
  Future<LibraryOpenResult> openLibrary() async => useResult ? result : LibraryReady(repo);

  @override
  Future<LibraryOpenResult> resetLibrary() async {
    resets++;
    useResult = false;
    return LibraryReady(repo);
  }
}

/// Mở URL giả: ghi lại, áp đúng danh sách trắng như bản thật.
final class FakeUrlOpener implements UrlOpener {
  final opened = <String>[];
  @override
  Future<bool> open(String url) async {
    final uri = allowedExternalUri(url);
    if (uri == null) return false;
    opened.add(uri.toString());
    return true;
  }
}

/// OCR giả: mô hình "tải" tức thì theo 2 nấc tiến độ, engine trả [pageTexts] (mặc định chữ theo mã trang).
final class FakeOcrBackend implements OcrBackend {
  FakeOcrBackend({this.installed = false});
  bool installed;
  final pageTexts = <String, String>{};
  int downloads = 0;
  int removals = 0;

  @override
  bool get supported => true;

  @override
  Future<List<OcrModel>> models() async => [
    for (final (id, size) in [('ocr-det', 4826518), ('ocr-rec-vi', 42742163)])
      OcrModel(
        id: id,
        name: 'Mô hình $id',
        url: 'https://example.invalid/$id.onnx',
        sizeBytes: size,
        license: 'Apache-2.0',
        source: 'https://example.invalid/$id',
        required: true,
        installed: installed,
      ),
  ];

  @override
  Future<bool> ready() async => installed;

  @override
  Stream<OcrDownloadProgress> downloadRequired() async* {
    downloads++;
    yield const OcrDownloadProgress(modelId: 'ocr-det', receivedBytes: 4826518, totalBytes: 47568681);
    yield const OcrDownloadProgress(modelId: 'ocr-rec-vi', receivedBytes: 47568681, totalBytes: 47568681);
    installed = true;
  }

  @override
  Future<void> removeModels() async {
    removals++;
    installed = false;
  }

  @override
  Future<OcrEngine> engine() async {
    if (!installed) throw const ApiError(kind: ApiErrorKind.modelMissing, detail: 'chưa tải');
    return MemoryOcrEngine((pageId) => pageTexts[pageId] ?? 'Chữ của trang $pageId');
  }

  @override
  SmartInfo smartInfo(String text, {DocKind? hint}) {
    if (hint != null) return SmartInfo(kind: hint, confidence: 1, subject: 'Nguyễn Văn An');
    if (text.contains('CĂN CƯỚC')) {
      return const SmartInfo(kind: DocKind.citizenId, confidence: 0.9, subject: 'Nguyễn Văn An', date: '1990-02-03');
    }
    return SmartInfo.unknown;
  }

  @override
  String? businessCardVcard(String text) =>
      text.isEmpty ? null : 'BEGIN:VCARD\r\nVERSION:3.0\r\nFN:Nguyễn Văn An\r\nEND:VCARD\r\n';
}

Future<SettingsStore> freshSettings([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsStore(await SharedPreferences.getInstance());
}

final class FakeBackupCancel implements BackupCancel {
  final _done = Completer<void>();
  bool get cancelled => _done.isCompleted;
  Future<void> get onCancel => _done.future;
  @override
  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }
}

/// Cụm mở tệp sao lưu GIẢ dùng trong test (không phải bí mật thật).
const kTestBackupPhrase = 'test-only-not-real-01';

/// Sao lưu giả: ghi lại lời gọi; [password] đúng mới nhập được tệp mã hóa (logic thật test trong crate Rust).
final class FakeBackup implements LibraryBackup {
  @override
  int minPasswordLength = 10;
  bool encrypted = true;

  /// Số thư mục bị phá vòng mà lần nhập giả báo về.
  int cyclesBroken = 0;
  String password = kTestBackupPhrase;
  bool blockUntilCancel = false;
  ApiError? failWith;
  final exports = <(String, String?)>[];
  final imports = <(String, String?)>[];

  @override
  BackupCancel newCancel() => FakeBackupCancel();

  @override
  Future<bool> isEncrypted(String path) async => encrypted;

  Future<void> _maybeFail(BackupCancel cancel) async {
    if (blockUntilCancel) {
      await (cancel as FakeBackupCancel).onCancel;
      throw const ApiError(kind: ApiErrorKind.cancelled, detail: 'hủy');
    }
    if (failWith != null) throw failWith!;
  }

  @override
  Stream<BackupProgress> exportTo(String path, {required String? password, required BackupCancel cancel}) async* {
    exports.add((path, password));
    yield const BackupProgress(phase: BackupPhase.collect, done: 1, total: 2);
    await _maybeFail(cancel);
    yield const BackupProgress(phase: BackupPhase.write, done: 10, total: 10);
    yield const BackupProgress(phase: BackupPhase.write, done: 1, total: 1, finished: true, files: 7);
  }

  @override
  Stream<BackupProgress> importFrom(String path, {required String? password, required BackupCancel cancel}) async* {
    imports.add((path, password));
    yield const BackupProgress(phase: BackupPhase.read, done: 5, total: 10);
    if (encrypted && password != this.password) {
      throw const ApiError(kind: ApiErrorKind.wrongPassword, detail: 'sai');
    }
    await _maybeFail(cancel);
    yield const BackupProgress(phase: BackupPhase.merge, done: 3, total: 6);
    yield BackupProgress(
      phase: BackupPhase.merge,
      done: 1,
      total: 1,
      finished: true,
      merge: BackupMergeResult(added: 2, updated: 1, kept: 3, cyclesBroken: cyclesBroken),
    );
  }
}

/// Bộ chọn tệp giả: `null` ⇒ người dùng hủy hộp chọn.
final class FakeBackupFiles implements BackupFiles {
  String? exportPath = '/giả/sao-luu.tsubak';
  String? importPath = '/giả/nhap.tsubak';
  final suggested = <String>[];
  int commits = 0;
  int discards = 0;
  int releases = 0;

  @override
  Future<ExportTarget?> chooseExport(String suggestedName) async {
    suggested.add(suggestedName);
    final p = exportPath;
    if (p == null) return null;
    return ExportTarget(path: p, commit: () async => commits++, discard: () async => discards++);
  }

  @override
  Future<ImportSource?> chooseImport() async {
    final p = importPath;
    return p == null ? null : ImportSource(path: p, release: () async => releases++);
  }
}
