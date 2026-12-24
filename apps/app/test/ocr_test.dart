import 'dart:async';
import 'dart:convert';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/l10n/app_localizations_vi.dart';
import 'package:tsuscan/src/app.dart';
import 'package:tsuscan/src/app_scope.dart';
import 'package:tsuscan/src/data/library_repository.dart';
import 'package:tsuscan/src/data/memory_library.dart';
import 'package:tsuscan/src/data/ocr.dart';
import 'package:tsuscan/src/features/ocr/ocr_actions.dart';
import 'package:tsuscan/src/services/model_download.dart';
import 'package:tsuscan/src/services/ocr_queue.dart';

import 'support.dart';

/// PNG 1x1 hợp lệ (ảnh thu nhỏ giải mã được trong test widget).
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

Future<FakePlatform> _pumpWith(WidgetTester tester, Future<void> Function(FakePlatform) seed) async {
  final platform = FakePlatform();
  await tester.runAsync(() => seed(platform));
  final settings = await freshSettings({'locale': 'vi'});
  await tester.pumpWidget(TsuScanApp(platform: platform, settings: settings));
  await tester.pumpAndSettle();
  return platform;
}

void main() {
  final l = AppLocalizationsVi();

  group('tầng thông minh phía Dart', () {
    test('tên mặc định do app đặt mới được gợi ý đổi', () {
      expect(isDefaultDocumentTitle('Tài liệu 10:05 01/02/2026'), isTrue);
      expect(isDefaultDocumentTitle('CCCD 08:00 31/12/2026'), isTrue);
      expect(isDefaultDocumentTitle('Hợp đồng thuê nhà'), isFalse);
      expect(isDefaultDocumentTitle('Ghi chú 10:05'), isFalse);
    });

    test('tên gợi ý ghép loại + chủ thể + ngày dd/MM/yyyy, thiếu thông tin ⇒ null', () {
      expect(
        suggestedTitle(
          l,
          const SmartInfo(kind: DocKind.citizenId, confidence: 0.9, subject: 'Nguyễn Văn An', date: '1990-02-03'),
        ),
        'CCCD Nguyễn Văn An 03/02/1990',
      );
      expect(suggestedTitle(l, const SmartInfo(kind: DocKind.invoice, confidence: 0.8)), 'Hóa đơn');
      expect(suggestedTitle(l, SmartInfo.unknown), isNull);
    });
  });

  group('hàng đợi OCR', () {
    test('lần lượt từng trang, ưu tiên trang đang xem, thiếu mô hình ⇒ dừng cả hàng', () async {
      final repo = MemoryLibraryRepository();
      final doc = await repo.createDocument('A');
      final ids = [for (var i = 0; i < 3; i++) await repo.importImagePage(doc, _png)];
      final backend = FakeOcrBackend(installed: true);
      final touched = <String>[];
      final queue = OcrQueue(backend: backend, repository: repo, onLibraryChanged: touched.add);
      final done = <String>[];
      final sub = queue.completed.listen((e) => done.add(e.pageId));

      queue.enqueue(doc, ids);
      queue.prioritize(ids[2]);
      expect(queue.remainingFor(doc), 3);
      await Future<void>.delayed(Duration.zero);
      await pumpEventQueue();
      expect(done, [ids[0], ids[2], ids[1]]);
      expect(touched, done);
      expect(await repo.pageText(ids[1]), 'Chữ của trang ${ids[1]}');
      expect(queue.remainingFor(doc), 0);

      backend.installed = false;
      final failures = <Object>[];
      final failSub = queue.failures.listen(failures.add);
      queue.enqueue(doc, ids);
      await pumpEventQueue();
      expect(failures.single, isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.modelMissing));
      expect(queue.remainingFor(doc), 0);
      await sub.cancel();
      await failSub.cancel();
      queue.dispose();
    });
  });

  group('tải mô hình', () {
    test('từ chối URL không phải HTTPS (kể cả qua chuyển hướng), không tạo tệp', () async {
      final dir = await Directory.systemTemp.createTemp('tsuscan-model-');
      addTearDown(() => dir.delete(recursive: true));
      final part = File('${dir.path}/.ocr-det.part');
      final stream = ModelDownloader().download(
        url: Uri.parse('http://example.invalid/model.onnx'),
        destination: part,
        expectedSize: 10,
      );
      await expectLater(
        stream,
        emitsError(isA<OcrDownloadException>().having((e) => e.reason, 'reason', OcrDownloadFailure.insecureRedirect)),
      );
      expect(part.existsSync(), isFalse);
    });

    test('chuyển hướng tới máy chủ ngoài danh sách đã khai ⇒ từ chối, không yêu cầu thêm, không tạo tệp', () async {
      final dir = await Directory.systemTemp.createTemp('tsuscan-model-');
      addTearDown(() => dir.delete(recursive: true));
      for (final diaChi in [
        'https://huggingface.co/x.onnx',
        'https://evil.example/x.onnx',
        'https://github.com.evil.example/x',
      ]) {
        final client = _FakeClient(diaChi);
        final part = File('${dir.path}/.ocr-det.part');
        final stream = ModelDownloader(clientFactory: () => client).download(
          url: Uri.parse('https://github.com/tsumind-org/tsuscan/releases/download/models-v1/m.onnx'),
          destination: part,
          expectedSize: 10,
        );
        await expectLater(
          stream,
          emitsError(
            isA<OcrDownloadException>().having((e) => e.reason, 'reason', OcrDownloadFailure.insecureRedirect),
          ),
        );
        expect(client.requested, ['github.com'], reason: diaChi);
        expect(part.existsSync(), isFalse);
      }
    });

    test('chuyển hướng github.com → release-assets.githubusercontent.com được theo', () async {
      final dir = await Directory.systemTemp.createTemp('tsuscan-model-');
      addTearDown(() => dir.delete(recursive: true));
      final client = _FakeClient('https://release-assets.githubusercontent.com/abc', body: List.filled(10, 7));
      final part = File('${dir.path}/.ocr-det.part');
      var got = 0;
      final done = Completer<void>();
      // Như RustOcrBackend: nghe tới hết luồng (không huỷ đăng ký) rồi mới đọc tệp.
      ModelDownloader(clientFactory: () => client)
          .download(
            url: Uri.parse('https://github.com/tsumind-org/tsuscan/releases/download/models-v1/m.onnx'),
            destination: part,
            expectedSize: 10,
          )
          .listen((n) => got = n, onError: done.completeError, onDone: done.complete);
      await done.future;
      expect(got, 10);
      expect(client.requested, ['github.com', 'release-assets.githubusercontent.com']);
      expect(part.readAsBytesSync(), List.filled(10, 7));
    });
  });

  testWidgets('Cài đặt › Nhận dạng chữ: dung lượng, tải, xóa mô hình', (tester) async {
    final platform = await _pumpWith(tester, (_) async {});
    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Tự nhận dạng sau khi quét'), 200);
    expect(find.text('Chưa tải mô hình (48 MB)'), findsOneWidget);

    await tester.tap(find.text('Chưa tải mô hình (48 MB)'));
    await tester.pumpAndSettle();
    expect(find.text('Dung lượng cần tải: 48 MB'), findsOneWidget);
    expect(find.textContaining('Giấy phép Apache-2.0'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Tải mô hình'));
    await tester.tap(find.text('Tải mô hình'));
    await tester.pumpAndSettle();
    expect(platform.ocr.downloads, 1);
    expect(find.text('Đã sẵn sàng, nhận dạng ngay trên máy'), findsOneWidget);
    // Toast "Đã tải xong" che đáy màn hình - chờ nó tắt.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Xóa mô hình'));
    await tester.tap(find.text('Xóa mô hình'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa mô hình'));
    await tester.pumpAndSettle();
    expect(platform.ocr.removals, 1);
    expect(find.text('Tải mô hình'), findsOneWidget);
  });

  testWidgets('nhận dạng trang 1 ⇒ chip loại giấy tờ + gợi ý đổi tên (không tự đổi); tab Chữ sửa/lưu', (tester) async {
    late String pageId;
    final platform = await _pumpWith(tester, (p) async {
      final doc = await p.repo.createDocument('Tài liệu 10:05 01/02/2026');
      pageId = await p.repo.importImagePage(doc, _png);
      p.ocr
        ..installed = true
        ..pageTexts[pageId] = 'CĂN CƯỚC CÔNG DÂN\nHọ và tên: NGUYỄN VĂN AN';
    });
    await tester.tap(find.text('Tài liệu 10:05 01/02/2026'));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.byType(AppBar), matching: find.byType(PopupMenuButton<String>)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhận dạng chữ cả tài liệu'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Gợi ý tên: CCCD Nguyễn Văn An 03/02/1990'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'CCCD'), findsOneWidget);
    // Chưa bấm "Đổi tên" ⇒ tên giữ nguyên.
    expect(find.text('Tài liệu 10:05 01/02/2026'), findsWidgets);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Đổi tên'));
    await tester.pumpAndSettle();
    expect(find.text('CCCD Nguyễn Văn An 03/02/1990'), findsWidgets);

    // Tab Chữ: sửa rồi lưu.
    await tester.tap(find.byTooltip('Thao tác với trang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chữ').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('CĂN CƯỚC CÔNG DÂN'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Đã sửa tay');
    await tester.pump(); // dựng lại nút Lưu (bật khi chữ khác bản đã lưu)
    await tester.tap(find.widgetWithText(TextButton, 'Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Đã lưu chữ'), findsOneWidget);
    expect(await tester.runAsync(() => platform.repo.pageText(pageId)), 'Đã sửa tay');
  });

  testWidgets('danh thiếp (gợi ý chế độ quét) ⇒ chip loại + nút Lưu vào danh bạ', (tester) async {
    late String docId;
    late String pageId;
    await _pumpWith(tester, (p) async {
      docId = await p.repo.createDocument('Danh thiếp 09:00 02/02/2026');
      pageId = await p.repo.importImagePage(docId, _png);
      p.ocr
        ..installed = true
        ..pageTexts[pageId] = 'Nguyễn Văn An\n0901 234 567';
    });
    await tester.tap(find.text('Danh thiếp 09:00 02/02/2026'));
    await tester.pumpAndSettle();
    AppScope.of(tester.element(find.byType(CustomScrollView))).ocrQueue
        .enqueue(docId, [pageId], hint: DocKind.businessCard);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'Lưu vào danh bạ'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Danh thiếp'), findsOneWidget);
  });

  test('vCard giả của repo giả không rỗng khi có chữ', () {
    expect(FakeOcrBackend().businessCardVcard('x'), contains('BEGIN:VCARD'));
    expect(FakeOcrBackend().businessCardVcard(''), isNull);
  });
}

/// HttpClient giả: máy chủ đầu chuyển hướng tới [redirectTo]; máy chủ sau trả [body] (200).
final class _FakeClient implements HttpClient {
  _FakeClient(this.redirectTo, {this.body = const []});
  final String redirectTo;
  final List<int> body;
  final requested = <String>[];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requested.add(url.host);
    return _FakeRequest(first: requested.length == 1, redirectTo: redirectTo, body: body);
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null; // userAgent, connectionTimeout, idleTimeout: đặt tuỳ ý
}

final class _FakeRequest implements HttpClientRequest {
  _FakeRequest({required this.first, required this.redirectTo, required this.body});
  final bool first;
  final String redirectTo;
  final List<int> body;

  @override
  Future<HttpClientResponse> close() async => _FakeResponse(first ? 302 : 200, first ? redirectTo : null, body);

  @override
  dynamic noSuchMethod(Invocation invocation) => null; // followRedirects, persistentConnection
}

final class _FakeHeaders implements HttpHeaders {
  _FakeHeaders(this.location);
  final String? location;

  @override
  String? value(String name) => name == HttpHeaders.locationHeader ? location : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this.statusCode, String? location, this._body) : headers = _FakeHeaders(location);
  @override
  final int statusCode;
  @override
  final HttpHeaders headers;
  final List<int> _body;

  @override
  bool get isRedirect => statusCode == 302;
  @override
  int get contentLength => isRedirect ? 0 : _body.length;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(_body).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  Future<S> drain<S>([S? futureValue]) async => futureValue as S;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
