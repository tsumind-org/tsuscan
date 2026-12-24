// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/app.dart';
import 'package:tsuscan/src/data/library_repository.dart';
import 'package:tsuscan/src/data/memory_library.dart';

import 'support.dart';

/// Mở app tới màn Cài đặt; [backup] = `null` ⇒ kho không hỗ trợ sao lưu (web xem trước).
Future<FakePlatform> openSettings(WidgetTester tester, {FakeBackup? backup}) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = MemoryLibraryRepository(persistent: true)..backup = backup;
  final platform = FakePlatform(repo: repo);
  final settings = await freshSettings({'locale': 'vi'});
  await tester.pumpWidget(TsuScanApp(platform: platform, settings: settings));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cài đặt').last);
  await tester.pumpAndSettle();
  return platform;
}

Finder field(String label) => find.widgetWithText(TextField, label);

Future<void> startExport(WidgetTester tester) async {
  await tester.tap(find.text('Xuất dữ liệu'));
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester, String action) async {
  await tester.tap(find.widgetWithText(FilledButton, action));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mục Sao lưu chỉ hiện khi kho hỗ trợ', (tester) async {
    await openSettings(tester);
    expect(find.text('Xuất dữ liệu'), findsNothing);
    expect(find.text('Nhập dữ liệu'), findsNothing);
  });

  testWidgets('xuất có mật khẩu: kiểm độ dài, nhập lại khớp, lưu vào nơi đã chọn', (tester) async {
    final backup = FakeBackup();
    final platform = await openSettings(tester, backup: backup);
    expect(find.text('Sao lưu'), findsOneWidget);
    await startExport(tester);

    await tester.enterText(field('Mật khẩu'), 'ngan');
    await submit(tester, 'Xuất');
    expect(find.text('Mật khẩu cần ít nhất 10 ký tự.'), findsOneWidget);

    await tester.enterText(field('Mật khẩu'), 'mat-khau-dai-1');
    await tester.enterText(field('Nhập lại mật khẩu'), 'mat-khau-dai-2');
    await submit(tester, 'Xuất');
    expect(find.text('Hai mật khẩu không khớp.'), findsOneWidget);
    expect(backup.exports, isEmpty);

    await tester.enterText(field('Nhập lại mật khẩu'), 'mat-khau-dai-1');
    await submit(tester, 'Xuất');
    expect(platform.backupFiles.suggested.single, matches(RegExp(r'^tsuscan-\d{4}-\d{2}-\d{2}\.tsubak$')));
    expect(backup.exports.single, ('/giả/sao-luu.tsubak', 'mat-khau-dai-1'));
    expect(platform.backupFiles.commits, 1);
    expect(platform.backupFiles.discards, 0);
    expect(find.text('Đã xuất bản sao lưu (7 tệp)'), findsOneWidget);
  });

  testWidgets('tắt mã hóa phải qua hộp xác nhận rủi ro', (tester) async {
    final backup = FakeBackup();
    await openSettings(tester, backup: backup);
    await startExport(tester);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Mã hóa bằng mật khẩu'));
    await tester.pumpAndSettle();
    expect(find.text('Xuất không mã hóa?'), findsOneWidget);
    expect(find.textContaining('Ai có tệp sẽ đọc được giấy tờ'), findsOneWidget);
    await tester.tap(find.text('Hủy').last);
    await tester.pumpAndSettle();
    // Từ chối ⇒ vẫn mã hóa.
    expect(field('Mật khẩu'), findsOneWidget);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Mã hóa bằng mật khẩu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vẫn xuất không mã hóa'));
    await tester.pumpAndSettle();
    expect(field('Mật khẩu'), findsNothing);
    expect(find.text('Tệp sẽ không được mã hóa.'), findsOneWidget);
    await submit(tester, 'Xuất');
    expect(backup.exports.single.$2, isNull);
  });

  testWidgets('hủy hộp "Lưu thành" ⇒ không xuất gì', (tester) async {
    final backup = FakeBackup();
    final platform = await openSettings(tester, backup: backup);
    platform.backupFiles.exportPath = null;
    await startExport(tester);
    await tester.enterText(field('Mật khẩu'), 'mat-khau-dai-1');
    await tester.enterText(field('Nhập lại mật khẩu'), 'mat-khau-dai-1');
    await submit(tester, 'Xuất');
    expect(backup.exports, isEmpty);
  });

  testWidgets('hủy giữa chừng ⇒ bỏ tệp đích, báo thư viện không đổi', (tester) async {
    final backup = FakeBackup()..blockUntilCancel = true;
    final platform = await openSettings(tester, backup: backup);
    await startExport(tester);
    await tester.enterText(field('Mật khẩu'), 'mat-khau-dai-1');
    await tester.enterText(field('Nhập lại mật khẩu'), 'mat-khau-dai-1');
    await tester.tap(find.widgetWithText(FilledButton, 'Xuất'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Đang đọc thư viện…'), findsOneWidget);

    // Hộp mật khẩu còn đang đóng (hiệu ứng) ⇒ nút Hủy của hộp tiến độ là nút cuối.
    await tester.tap(find.widgetWithText(TextButton, 'Hủy').last);
    await tester.pumpAndSettle();
    expect(platform.backupFiles.commits, 0);
    expect(platform.backupFiles.discards, 1);
    expect(find.text('Đã hủy, thư viện không đổi.'), findsOneWidget);
  });

  testWidgets('lỗi lõi khi xuất ⇒ thông báo tiếng Việt, bỏ tệp đích', (tester) async {
    final backup = FakeBackup()..failWith = const ApiError(kind: ApiErrorKind.backupTooLarge, detail: 'x');
    final platform = await openSettings(tester, backup: backup);
    await startExport(tester);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Mã hóa bằng mật khẩu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vẫn xuất không mã hóa'));
    await tester.pumpAndSettle();
    await submit(tester, 'Xuất');
    expect(find.text('Dữ liệu vượt giới hạn sao lưu của bản này.'), findsOneWidget);
    expect(platform.backupFiles.discards, 1);
  });

  testWidgets('nhập tệp mã hóa: sai mật khẩu thì hỏi lại, đúng thì gộp và báo số mục', (tester) async {
    final backup = FakeBackup();
    final platform = await openSettings(tester, backup: backup);
    await tester.tap(find.text('Nhập dữ liệu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('không quay lại'), findsOneWidget);

    await tester.enterText(field('Mật khẩu'), 'sai-mat-khau');
    await submit(tester, 'Nhập');
    expect(find.text('Mật khẩu không đúng.'), findsOneWidget);
    expect(platform.backupFiles.releases, 0);

    await tester.enterText(field('Mật khẩu'), kTestBackupPhrase);
    await submit(tester, 'Nhập');
    expect(backup.imports.map((e) => e.$2), ['sai-mat-khau', kTestBackupPhrase]);
    expect(find.text('Đã nhập: thêm 2, cập nhật 1, giữ nguyên 3'), findsOneWidget);
    expect(platform.backupFiles.releases, 1);
  });

  testWidgets('nhập có thư mục bị phá vòng thì báo thêm số thư mục đưa lên cấp gốc', (tester) async {
    final backup = FakeBackup()..cyclesBroken = 2;
    await openSettings(tester, backup: backup);
    await tester.tap(find.text('Nhập dữ liệu'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Mật khẩu'), kTestBackupPhrase);
    await submit(tester, 'Nhập');
    expect(
      find.text('Đã nhập: thêm 2, cập nhật 1, giữ nguyên 3. 2 thư mục được đưa lên cấp gốc để tránh vòng lặp thư mục'),
      findsOneWidget,
    );
  });

  testWidgets('nhập tệp không mã hóa: không hỏi mật khẩu', (tester) async {
    final backup = FakeBackup()..encrypted = false;
    await openSettings(tester, backup: backup);
    await tester.tap(find.text('Nhập dữ liệu'));
    await tester.pumpAndSettle();
    expect(find.text('Tệp này không được mã hóa.'), findsOneWidget);
    expect(field('Mật khẩu'), findsNothing);
    await submit(tester, 'Nhập');
    expect(backup.imports.single, ('/giả/nhap.tsubak', null));
  });

  testWidgets('nhập tệp của bản mới hơn ⇒ báo cập nhật app, dọn bản sao tạm', (tester) async {
    final backup = FakeBackup()
      ..encrypted = false
      ..failWith = const ApiError(kind: ApiErrorKind.backupNewerVersion, detail: 'x');
    final platform = await openSettings(tester, backup: backup);
    await tester.tap(find.text('Nhập dữ liệu'));
    await tester.pumpAndSettle();
    await submit(tester, 'Nhập');
    expect(find.textContaining('bản TsuScan mới hơn'), findsOneWidget);
    expect(platform.backupFiles.releases, 1);
  });
}
