// Kiểu phẳng hoàn toàn (ADR-0074, DESIGN_SYSTEM.md mục 5.1): dựng thật các thành phần có bóng theo mặc định của Material 3
// rồi kiểm không lớp nào còn độ nổi, kể cả khi rê chuột; lớp nổi tách khỏi trang bằng viền.
import 'dart:ui' show PointerDeviceKind;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/ui/theme/app_theme.dart';

void _expectFlat(WidgetTester tester, String when) {
  final raised = tester.widgetList<Material>(find.byType(Material)).where((m) => m.elevation != 0).toList();
  expect(raised, isEmpty, reason: '$when còn lớp có bóng');
  for (final box in tester.widgetList<DecoratedBox>(find.byType(DecoratedBox))) {
    final d = box.decoration;
    if (d is BoxDecoration) {
      expect(d.boxShadow ?? const <BoxShadow>[], isEmpty, reason: when);
      expect(d.gradient, isNull, reason: when);
    }
  }
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('không có bóng ở chế độ ${brightness.name}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(brightness),
          home: Scaffold(
            appBar: AppBar(title: const Text('Tiêu đề')),
            floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add)),
            bottomNavigationBar: NavigationBar(
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home), label: 'Một'),
                NavigationDestination(icon: Icon(Icons.info), label: 'Hai'),
              ],
            ),
            body: Builder(
              builder: (context) => ListView(
                children: [
                  const Card(child: Text('Thẻ')),
                  ElevatedButton(onPressed: () {}, child: const Text('Nổi')),
                  FilledButton(onPressed: () {}, child: const Text('Chính')),
                  ActionChip(label: const Text('Chip'), onPressed: () {}),
                  PopupMenuButton<int>(
                    key: const Key('menu'),
                    itemBuilder: (_) => const [PopupMenuItem(value: 1, child: Text('Mục menu'))],
                  ),
                  MenuAnchor(
                    menuChildren: const [MenuItemButton(child: Text('Mục neo'))],
                    builder: (_, c, _) => TextButton(onPressed: c.open, child: const Text('Neo')),
                  ),
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const AlertDialog(content: Text('Nội dung hộp thoại')),
                    ),
                    child: const Text('Hộp thoại'),
                  ),
                  TextButton(
                    onPressed: () =>
                        showModalBottomSheet<void>(context: context, builder: (_) => const Text('Nội dung tấm trượt')),
                    child: const Text('Tấm trượt'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      _expectFlat(tester, 'màn chính');

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      for (final target in [find.text('Nổi'), find.text('Chính'), find.byIcon(Icons.add)]) {
        await mouse.moveTo(tester.getCenter(target));
        await tester.pumpAndSettle();
        _expectFlat(tester, 'rê chuột');
      }
      await mouse.removePointer();

      for (final (open, content) in [
        (find.byKey(const Key('menu')), 'Mục menu'),
        (find.text('Neo'), 'Mục neo'),
        (find.text('Hộp thoại'), 'Nội dung hộp thoại'),
        (find.text('Tấm trượt'), 'Nội dung tấm trượt'),
      ]) {
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(find.text(content), findsOneWidget);
        _expectFlat(tester, content);
        await tester.tapAt(const Offset(790, 5));
        await tester.pumpAndSettle();
      }
    });
  }
}
