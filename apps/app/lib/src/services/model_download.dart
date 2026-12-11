import 'dart:async';
import 'dart:io';

import '../data/ocr.dart';

/// Tải byte một mô hình về tệp tạm (ADR-0011 mục 2). Dart CHỈ tải; kiểm toàn vẹn (kích thước + sha256 theo manifest
/// nhúng) và đổi tên nguyên tử do lõi Rust làm ở `ocrInstallModel`.
///
/// Rào chắn: chỉ HTTPS, tự theo chuyển hướng (tối đa [maxRedirects]) và mỗi bước cũng phải HTTPS VÀ thuộc [allowedHosts]
/// (khớp `update_hosts` của `network-egress.json`; bước đầu là URL của manifest nhúng nên không kiểm); dừng ngay khi vượt
/// kích thước manifest; không gửi header định danh (không cookie, User-Agent chung); hủy được giữa chừng (tệp `.part`
/// bị xóa). Mọi lần tải do người dùng chủ động bấm.
final class ModelDownloader {
  ModelDownloader({HttpClient Function()? clientFactory}) : _clientFactory = clientFactory ?? HttpClient.new;

  static const maxRedirects = 5;
  static const userAgent = 'TsuScan-ModelFetch/1';

  /// Máy chủ được phép nhận yêu cầu sau một chuyển hướng: GitHub Releases + CDN của nó. Khớp `update_hosts` trong
  /// `network-egress.json` (cổng 5f); đổi một nơi ⇒ đổi cả hai.
  static const allowedHosts = {'github.com', 'release-assets.githubusercontent.com', 'objects.githubusercontent.com'};

  final HttpClient Function() _clientFactory;

  /// Tải [url] vào [destination] (ghi đè). Luồng phát số byte đã nhận; xong thì đóng. Hủy đăng ký ⇒ dừng + xóa tệp.
  Stream<int> download({required Uri url, required File destination, required int expectedSize}) {
    late final StreamController<int> controller;
    HttpClient? client;
    IOSink? sink;
    StreamSubscription<List<int>>? body;
    var cancelled = false;
    // Luồng đóng xong ⇒ Dart vẫn gọi onCancel (trước onDone): lúc đó KHÔNG được xóa tệp vừa tải.
    var finished = false;

    Future<void> cleanup({required bool deleteFile}) async {
      await body?.cancel();
      body = null;
      try {
        await sink?.close();
      } on Object {
        // tệp có thể đã đóng
      }
      sink = null;
      client?.close(force: true);
      client = null;
      if (deleteFile && destination.existsSync()) {
        await destination.delete();
      }
    }

    Future<void> run() async {
      try {
        client = _clientFactory()
          ..userAgent = userAgent
          ..connectionTimeout = const Duration(seconds: 20)
          ..idleTimeout = const Duration(seconds: 15);
        final response = await _follow(client!, url);
        if (cancelled) return;
        if (response.statusCode != HttpStatus.ok) {
          throw const OcrDownloadException(OcrDownloadFailure.httpStatus);
        }
        final declared = response.contentLength;
        if (declared >= 0 && declared != expectedSize) {
          throw const OcrDownloadException(OcrDownloadFailure.sizeMismatch);
        }
        await destination.parent.create(recursive: true);
        sink = destination.openWrite();
        var received = 0;
        final done = Completer<void>();
        body = response.listen(
          (chunk) {
            received += chunk.length;
            if (received > expectedSize) {
              done.completeError(const OcrDownloadException(OcrDownloadFailure.sizeMismatch));
              return;
            }
            sink!.add(chunk);
            controller.add(received);
          },
          onError: (Object e) {
            if (!done.isCompleted) done.completeError(const OcrDownloadException(OcrDownloadFailure.network));
          },
          onDone: () {
            if (done.isCompleted) return;
            received == expectedSize
                ? done.complete()
                : done.completeError(const OcrDownloadException(OcrDownloadFailure.sizeMismatch));
          },
          cancelOnError: true,
        );
        await done.future;
        await sink!.flush();
        await cleanup(deleteFile: false);
        finished = true;
        if (!cancelled) await controller.close();
      } on Object catch (e, st) {
        await cleanup(deleteFile: true);
        if (cancelled) return;
        final error = e is OcrDownloadException ? e : const OcrDownloadException(OcrDownloadFailure.network);
        controller.addError(error, st);
        await controller.close();
      }
    }

    controller = StreamController<int>(
      onListen: () => unawaited(run()),
      onCancel: () async {
        if (finished) return;
        cancelled = true;
        await cleanup(deleteFile: true);
      },
    );
    return controller.stream;
  }

  /// Gửi GET, tự theo chuyển hướng CHỈ sang HTTPS.
  static Future<HttpClientResponse> _follow(HttpClient client, Uri start) async {
    var url = start;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      if (url.scheme != 'https') throw const OcrDownloadException(OcrDownloadFailure.insecureRedirect);
      final request = await client.getUrl(url)
        ..followRedirects = false
        ..persistentConnection = false;
      final response = await request.close();
      if (!response.isRedirect) return response;
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>();
      if (location == null) throw const OcrDownloadException(OcrDownloadFailure.httpStatus);
      url = url.resolve(location);
      if (!allowedHosts.contains(url.host.toLowerCase())) {
        throw const OcrDownloadException(OcrDownloadFailure.insecureRedirect);
      }
    }
    throw const OcrDownloadException(OcrDownloadFailure.tooManyRedirects);
  }
}
