// PRODUCT_POLICY.md mục 1.4: lần chạy đầu luôn tiếng Việt (ADR-0021 bộ quy ước), giao diện theo hệ thống.

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/app.dart';
import 'package:tsuscan/src/ui/theme/app_theme.dart';

import 'support.dart';

void main() {
  for (final system in ['vi', 'en', 'ja']) {
    testWidgets('ngôn ngữ hệ thống $system ⇒ giao diện tiếng Việt', (tester) async {
      tester.platformDispatcher.localesTestValue = [Locale(system)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final settings = await freshSettings();
      await tester.pumpWidget(TsuScanApp(platform: FakePlatform(), settings: settings));
      await tester.pumpAndSettle();
      expect(find.text('Tài liệu'), findsWidgets);
      expect(find.text('Documents'), findsNothing);
    });
  }

  for (final (brightness, palette) in [(Brightness.light, TsPalette.light), (Brightness.dark, TsPalette.dark)]) {
    testWidgets('giao diện hệ thống ${brightness.name} ⇒ đúng bảng màu', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final settings = await freshSettings();
      await tester.pumpWidget(TsuScanApp(platform: FakePlatform(), settings: settings));
      await tester.pumpAndSettle();
      final ctx = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(ctx).scaffoldBackgroundColor, palette.bgBase);
    });
  }

  test('giao diện đã lưu thắng mặc định hệ thống', () async {
    final settings = await freshSettings({'theme': 'dark'});
    expect(settings.theme, ThemeChoice.dark);
  });

  testWidgets('lựa chọn cũ locale=en đã lưu ⇒ vẫn tiếng Việt, không lỗi', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final settings = await freshSettings({'locale': 'en'});
    await tester.pumpWidget(TsuScanApp(platform: FakePlatform(), settings: settings));
    await tester.pumpAndSettle();
    expect(find.text('Tài liệu'), findsWidgets);
  });
}
