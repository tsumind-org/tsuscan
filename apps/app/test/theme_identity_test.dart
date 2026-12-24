// Lớp bản sắc `scan` (bộ quy ước tokens/products/scan.json, DESIGN_SYSTEM.md mục 1.2) phải tới được theme của app:
// màu nhấn xanh dương tươi (bảng `xanh-tuoi`), bộ bo góc `mem`, tiêu đề h1-h3 bằng Lexend còn thân bài giữ Inter.
import 'dart:convert';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/ui/theme/app_theme.dart';

Color _hex(String v) => Color(int.parse('FF${v.substring(1)}', radix: 16));

void main() {
  final product =
      jsonDecode(File('../../.standards/tokens/products/scan.json').readAsStringSync()) as Map<String, dynamic>;

  for (final (mode, brightness) in [('light', Brightness.light), ('dark', Brightness.dark)]) {
    test('màu nhấn chế độ $mode khớp products/scan.json', () {
      final colors = (product['colors'] as Map<String, dynamic>)[mode] as Map<String, dynamic>;
      final theme = buildTheme(brightness);
      expect(theme.colorScheme.primary, _hex(colors['primary'] as String));
      expect(theme.colorScheme.onPrimary, _hex(colors['on-primary'] as String));
    });
  }

  test('bo góc theo shape mem và tiêu đề dùng fontDisplay', () {
    expect(product['shape'], 'mem');
    expect([TsRadius.sm, TsRadius.md, TsRadius.lg, TsRadius.control], [6.0, 10.0, 14.0, 10.0]);
    expect(TsFont.display, product['fontDisplay']);
    final t = buildTheme(Brightness.dark).textTheme;
    for (final s in [t.headlineMedium, t.headlineSmall, t.titleLarge]) {
      expect(s?.fontFamily, TsFont.display);
    }
    expect(t.bodyMedium?.fontFamily, 'Inter');
  });

  test('họ phông Lexend được khai trong pubspec.yaml', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('family: ${TsFont.display}'));
  });
}
