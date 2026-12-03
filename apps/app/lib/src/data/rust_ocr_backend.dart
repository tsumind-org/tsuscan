import 'dart:async';
import 'dart:io';

import '../bridge/generated/api/ocr.dart' as ffi;
import '../services/model_download.dart';
import 'library_repository.dart';
import 'ocr.dart';

/// OCR trên máy qua `tsuscan_ffi` (tract). Mô hình ở `<application support>/models`, tải theo manifest nhúng.
final class RustOcrBackend implements OcrBackend {
  RustOcrBackend(this.modelsDir, {ModelDownloader? downloader}) : _downloader = downloader ?? ModelDownloader();

  final String modelsDir;
  final ModelDownloader _downloader;
  Future<OcrEngine>? _engine;

  @override
  bool get supported => true;

  @override
  Future<List<OcrModel>> models() async => [
    for (final m in await ffi.ocrModels(modelsDir: modelsDir))
      OcrModel(
        id: m.id,
        name: m.name,
        url: m.url,
        sizeBytes: m.size.toInt(),
        license: m.license,
        source: m.source,
        required: m.required_,
        installed: m.installed,
      ),
  ];

  @override
  Future<bool> ready() => ffi.ocrReady(modelsDir: modelsDir);

  @override
  Stream<OcrDownloadProgress> downloadRequired() {
    StreamSubscription<int>? current;
    late final StreamController<OcrDownloadProgress> controller;
    var cancelled = false;

    Future<void> run() async {
      try {
        final missing = [
          for (final m in await models())
            if (m.required && !m.installed) m,
        ];
        final total = missing.fold<int>(0, (sum, m) => sum + m.sizeBytes);
        var before = 0;
        for (final model in missing) {
          if (cancelled) return;
          final part = File('$modelsDir${Platform.pathSeparator}.${model.id}.part');
          final done = Completer<void>();
          current = _downloader
              .download(url: Uri.parse(model.url), destination: part, expectedSize: model.sizeBytes)
              .listen(
                (received) => controller.add(
                  OcrDownloadProgress(modelId: model.id, receivedBytes: before + received, totalBytes: total),
                ),
                onError: done.completeError,
                onDone: done.complete,
                cancelOnError: true,
              );
          await done.future;
          current = null;
          if (cancelled) return;
          // Lõi Rust kiểm kích thước + sha256 theo manifest nhúng, sai ⇒ xóa tệp và báo ModelIntegrity.
          await ffi.ocrInstallModel(modelsDir: modelsDir, id: model.id, downloadedPath: part.path);
          before += model.sizeBytes;
        }
        _engine = null;
        if (!cancelled) await controller.close();
      } on Object catch (e, st) {
        if (cancelled) return;
        controller.addError(e, st);
        await controller.close();
      }
    }

    controller = StreamController<OcrDownloadProgress>(
      onListen: () => unawaited(run()),
      onCancel: () async {
        cancelled = true;
        await current?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> removeModels() async {
    _engine = null;
    await ffi.ocrRemoveModels(modelsDir: modelsDir);
  }

  @override
  Future<OcrEngine> engine() {
    final pending = _engine ??= ffi.OcrEngineHandle.load(modelsDir: modelsDir).then(RustOcrEngine.new);
    // Nạp lỗi (thiếu/hỏng mô hình) không được kẹt lại: lần sau thử nạp lại.
    return pending.catchError((Object e) {
      if (identical(_engine, pending)) _engine = null;
      throw e;
    });
  }

  @override
  SmartInfo smartInfo(String text, {DocKind? hint}) {
    final info = ffi.smartInfo(text: text, hint: hint == null ? null : ffi.DocKindDto.values.byName(hint.name));
    return SmartInfo(
      kind: DocKind.values.byName(info.kind.name),
      confidence: info.confidence,
      subject: info.subject,
      date: info.date,
    );
  }

  @override
  String? businessCardVcard(String text) => ffi.businessCardVcard(text: text);
}
