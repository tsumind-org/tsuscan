// BG-0008: biểu tượng đang chọn / chưa chọn của thanh điều hướng phải tương phản >= 3:1 với nền thật chứa nó (viên chỉ
// báo hoặc nền thanh), ở cả Sáng và Tối (DESIGN_SYSTEM "Biểu tượng trên nền trạng thái"). Đo màu mà widget thật vẽ ra,
// không chỉ đọc lại ThemeData, để lỗi "biểu tượng trắng trên viên nhạt" không quay lại.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/ui/theme/app_theme.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Trộn màu có độ phủ [top] lên nền đặc [bottom].
Color over(Color top, Color bottom) => Color.alphaBlend(top, bottom);

Color iconColor(WidgetTester tester, IconData icon) => IconTheme.of(tester.element(find.byIcon(icon))).color!;

const _items = [Icons.description_outlined, Icons.document_scanner_outlined, Icons.search, Icons.settings_outlined];

void main() {
  for (final brightness in Brightness.values) {
    final name = brightness == Brightness.light ? 'Sáng' : 'Tối';
    final theme = buildTheme(brightness);
    final nav = theme.navigationBarTheme;

    testWidgets('NavigationBar $name: biểu tượng chọn/chưa chọn >= 3:1 với nền thật', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            bottomNavigationBar: NavigationBar(
              selectedIndex: 0,
              destinations: [
                for (final (i, icon) in _items.indexed) NavigationDestination(icon: Icon(icon), label: 'Tab $i'),
              ],
            ),
          ),
        ),
      );
      final bar = nav.backgroundColor!;
      final pill = over(nav.indicatorColor!, bar);
      final selected = iconColor(tester, _items[0]);
      expect(
        selected,
        isNot(theme.colorScheme.onPrimary),
        reason: 'biểu tượng chọn không được là màu chữ trên nền primary',
      );
      expect(contrast(selected, pill), greaterThanOrEqualTo(3.0), reason: 'chọn trên viên chỉ báo');
      for (final icon in _items.skip(1)) {
        expect(contrast(iconColor(tester, icon), bar), greaterThanOrEqualTo(3.0), reason: 'chưa chọn trên nền thanh');
      }
      const sel = {WidgetState.selected};
      expect(
        contrast(nav.labelTextStyle!.resolve(sel)!.color!, bar),
        greaterThanOrEqualTo(4.5),
        reason: 'nhãn tab đang chọn trên nền thanh',
      );
      // Viên chỉ báo phải phân biệt được với nền thanh (không trùng màu như bgHover cũ trên nền sáng).
      expect(pill, isNot(bar));
    });

    testWidgets('NavigationRail $name: biểu tượng chọn/chưa chọn >= 3:1 với nền thật', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: NavigationRail(
              selectedIndex: 0,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final (i, icon) in _items.indexed)
                  NavigationRailDestination(icon: Icon(icon), label: Text('Tab $i')),
              ],
            ),
          ),
        ),
      );
      final rail = theme.navigationRailTheme;
      final bg = rail.backgroundColor!;
      final pill = over(rail.indicatorColor!, bg);
      expect(contrast(iconColor(tester, _items[0]), pill), greaterThanOrEqualTo(3.0));
      for (final icon in _items.skip(1)) {
        expect(contrast(iconColor(tester, icon), bg), greaterThanOrEqualTo(3.0));
      }
    });

    if (brightness == Brightness.dark) {
      test('Chip trên nền đen của màn camera (luôn dùng chủ đề Tối) đọc được', () {
        final chip = theme.chipTheme;
        final selectedBg = over(chip.selectedColor!, Colors.black);
        final label = chip.labelStyle!.color! as WidgetStateColor;
        expect(contrast(label.resolve({WidgetState.selected}), selectedBg), greaterThanOrEqualTo(4.5));
        expect(contrast(label.resolve({}), Colors.black), greaterThanOrEqualTo(4.5));
        expect(contrast(chip.iconTheme!.color!, selectedBg), greaterThanOrEqualTo(3.0));
      });
    }

    testWidgets('ChoiceChip/SegmentedButton $name: nội dung mục chọn >= 4.5:1 với nền mục chọn', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              children: [
                ChoiceChip(label: const Text('Chọn'), selected: true, onSelected: (_) {}),
                ChoiceChip(label: const Text('Không'), selected: false, onSelected: (_) {}),
              ],
            ),
          ),
        ),
      );
      Color labelColor(String t) => tester
          .widget<RichText>(find.descendant(of: find.text(t), matching: find.byType(RichText)))
          .text
          .style!
          .color!;
      final chip = theme.chipTheme;
      final selectedBg = over(chip.selectedColor!, theme.colorScheme.surface);
      expect(contrast(labelColor('Chọn'), selectedBg), greaterThanOrEqualTo(4.5));
      expect(contrast(chip.checkmarkColor!, selectedBg), greaterThanOrEqualTo(3.0));
      expect(contrast(chip.iconTheme!.color!, selectedBg), greaterThanOrEqualTo(3.0));
      expect(contrast(labelColor('Không'), theme.colorScheme.surface), greaterThanOrEqualTo(4.5));
      final seg = theme.segmentedButtonTheme.style!;
      const sel = {WidgetState.selected};
      expect(
        contrast(seg.foregroundColor!.resolve(sel)!, seg.backgroundColor!.resolve(sel)!),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
