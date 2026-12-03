import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsuscan/src/bootstrap/platform.dart';
import 'package:tsuscan/src/data/library_repository.dart';
import 'package:tsuscan/src/data/memory_library.dart';
import 'package:tsuscan/src/data/ocr.dart';
import 'package:tsuscan/src/data/scan_engine.dart';
import 'package:tsuscan/src/services/app_lock.dart';
import 'package:tsuscan/src/services/key_storage.dart';
import 'package:tsuscan/src/services/settings_store.dart';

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
  @override
  Future<bool> available() async => ok;
  @override
  Future<bool> authenticate(String reason) async {
    calls++;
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
