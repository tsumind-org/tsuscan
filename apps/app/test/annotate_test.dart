import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/data/annotations.dart';
import 'package:tsuscan/src/data/library_repository.dart';
import 'package:tsuscan/src/data/memory_library.dart';

import 'app_flow_test.dart' show pumpApp;

final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0]);
final _png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3]);

void main() {
  group('lớp chú thích (định dạng v1, khớp lõi Rust)', () {
    test('ghi/đọc đủ 4 loại đối tượng, làm tròn tọa độ', () {
      final layer = AnnotationLayer([
        const InkStroke(
          highlighter: false,
          color: Color(0xFF111111),
          width: 0.004,
          points: [Offset(0.1, 0.2), Offset(0.123456789, 0.4)],
        ),
        const InkStroke(
          highlighter: true,
          color: Color(0x88F9A825),
          width: 0.025,
          points: [Offset(0, 0), Offset(1, 1)],
        ),
        const TextNote(color: Color(0xFFC62828), position: Offset(0.1, 0.1), size: 0.035, text: 'Đã duyệt'),
        SignatureStamp(rect: const Rect.fromLTWH(0.6, 0.8, 0.3, 0.1), png: _png),
      ]);
      final json = layer.toJsonString();
      expect(json, contains('"v":1'));
      expect(json, contains('0.12346'));
      final back = AnnotationLayer.parse(json);
      expect(back.items, hasLength(4));
      expect((back.items[1] as InkStroke).highlighter, isTrue);
      expect((back.items[2] as TextNote).text, 'Đã duyệt');
      expect((back.items[3] as SignatureStamp).png, _png);
      expect(AnnotationLayer.parse(back.toJsonString()).toJsonString(), json);
    });

    test('dữ liệu hỏng/phiên bản lạ ⇒ lớp rỗng, đối tượng lạ bị bỏ', () {
      for (final bad in [null, '', '{', '[]', '{"v":2,"items":[]}', '{"v":1}']) {
        expect(AnnotationLayer.parse(bad).isEmpty, isTrue, reason: '$bad');
      }
      final mixed = AnnotationLayer.parse(
        '{"v":1,"items":[{"t":"js"},{"t":"text","c":1,"x":0,"y":0,"s":0.1,"r":0,"text":"a"}]}',
      );
      expect(mixed.items.single, isA<TextNote>());
    });

    test('dịch chuyển + đổi cỡ chữ ký quanh tâm', () {
      final s = SignatureStamp(rect: const Rect.fromLTWH(0.2, 0.2, 0.2, 0.1), png: _png);
      expect(s.translated(0.1, 0).rect.left, closeTo(0.3, 1e-9));
      final big = s.scaled(2);
      expect(big.rect.center, s.rect.center);
      expect(big.rect.width, closeTo(0.4, 1e-9));
    });
  });

  group('kho bộ nhớ - P7b', () {
    late MemoryLibraryRepository repo;
    setUp(() => repo = MemoryLibraryRepository());

    test('lớp chú thích theo trang, rỗng = xóa', () async {
      final d = await repo.createDocument('A');
      final p = await repo.importImagePage(d, _jpeg);
      expect(await repo.pageAnnotations(p), isNull);
      await repo.setPageAnnotations(p, '{"v":1,"items":[{"t":"text"}]}');
      expect(await repo.pageAnnotations(p), contains('text'));
      await repo.setPageAnnotations(p, '{"v":1,"items":[]}');
      expect(await repo.pageAnnotations(p), isNull);
      await expectLater(repo.pageAnnotations('khong-co'), throwsA(isA<ApiError>()));
      await expectLater(repo.redactPage(p, [0.1, 0.1]), throwsA(isA<ApiError>()));
      expect(await repo.redactPage(p, [0.1, 0.1, 0.2, 0.2]), 1);
    });

    test('chữ ký: thêm, đổi tên, xóa; tên rỗng bị từ chối', () async {
      final id = await repo.addSignature(' Ký tắt ', _png);
      expect((await repo.listSignatures()).single.name, 'Ký tắt');
      expect(await repo.signaturePng(id), _png);
      await repo.renameSignature(id, 'Chính');
      expect((await repo.listSignatures()).single.name, 'Chính');
      await expectLater(repo.addSignature('  ', _png), throwsA(isA<ApiError>()));
      await repo.deleteSignature(id);
      expect(await repo.listSignatures(), isEmpty);
      await expectLater(repo.signaturePng(id), throwsA(isA<ApiError>()));
    });
  });

  group('màn chú thích', () {
    Future<(MemoryLibraryRepository, String)> openEditor(WidgetTester tester, String menu) async {
      final platform = await pumpApp(tester, size: const Size(1000, 1400));
      final repo = platform.repo;
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Tài liệu mới'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Hợp đồng');
      await tester.tap(find.widgetWithText(FilledButton, 'Lưu'));
      await tester.pumpAndSettle();
      final d = (await repo.listDocuments(const AllFolders(), limit: 10, offset: 0)).items.single.id;
      final page = await repo.importImagePage(d, _jpeg);
      // Quay lại thư viện rồi mở lại tài liệu ⇒ thấy trang vừa thêm.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hợp đồng'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Thao tác với trang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(menu));
      await tester.pumpAndSettle();
      return (repo, page);
    }

    testWidgets('vẽ nét bút, hoàn tác/làm lại, lưu vào kho', (tester) async {
      final (repo, page) = await openEditor(tester, 'Chú thích & ký');
      expect(find.text('Chú thích trang 1'), findsOneWidget);
      final canvas = find.byKey(const ValueKey('annotate-canvas'));
      await tester.drag(canvas, const Offset(120, 60));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Hoàn tác'));
      await tester.pump();
      await tester.tap(find.byTooltip('Làm lại'));
      await tester.pump();
      await tester.tap(find.byTooltip('Lưu'));
      await tester.pumpAndSettle();
      final json = await repo.pageAnnotations(page);
      expect(json, contains('"t":"pen"'));
      expect(find.text('Đã lưu chú thích'), findsOneWidget);
    });

    testWidgets('rời màn khi chưa lưu ⇒ hỏi bỏ thay đổi', (tester) async {
      final (repo, page) = await openEditor(tester, 'Chú thích & ký');
      await tester.drag(find.byKey(const ValueKey('annotate-canvas')), const Offset(80, 40));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Bỏ thay đổi?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Bỏ'));
      await tester.pumpAndSettle();
      expect(find.text('Chú thích trang 1'), findsNothing);
      expect(await repo.pageAnnotations(page), isNull);
    });

    testWidgets('che: khoanh vùng, xác nhận đỏ, báo đã che', (tester) async {
      await openEditor(tester, 'Che thông tin');
      expect(find.text('Kéo để khoanh vùng cần che'), findsOneWidget);
      final canvas = find.byKey(const ValueKey('annotate-canvas'));
      await tester.dragFrom(tester.getTopLeft(canvas) + const Offset(40, 40), const Offset(150, 80));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('redact-apply')));
      await tester.pumpAndSettle();
      expect(find.text('Che vĩnh viễn 1 vùng?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Che vĩnh viễn'));
      await tester.pumpAndSettle();
      expect(find.text('Đã che 1 vùng'), findsOneWidget);
      // Không còn vùng chờ ⇒ rời màn không bị hỏi.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Bỏ thay đổi?'), findsNothing);
    });
  });
}
