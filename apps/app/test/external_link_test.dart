// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/l10n/app_localizations.dart';
import 'package:tsuscan/src/services/url_opener.dart';
import 'package:tsuscan/src/ui/widgets/external_link.dart';

import 'support.dart';

const _id = 'com.tsumind.tsuscan';

void main() {
  group('danh sách trắng (bảng ca mẫu MO_NGOAI_APP mục 3 điểm 9d)', () {
    final qua = <String>[
      'https://tsumind.com/apps?app=x',
      'HTTPS://TSUMIND.COM/',
      'https://files.tsumind.com/',
      'https://tsumind.com:443/',
      'https://tsumind.com/a%20b',
      'https://tsumind.com/apps?url=a%2Fb',
      'market://details?id=$_id',
      'https://play.google.com/store/apps/details?id=$_id',
    ];
    final truot = <String>[
      'http://tsumind.com/',
      'https://tsumind.com.evil.vn/',
      'https://eviltsumind.com/',
      'https://user@tsumind.com/',
      'https://@tsumind.com/',
      'https://:@tsumind.com/',
      'https://tsumind.com:8443/',
      'https://tsumind.com./',
      r'https://tsumind.com\@evil.vn/',
      'https://%74sumind.com/',
      'https://github.com/khac/tsuscan',
      'https://github.com/tsumind-org/tsuscan',
      'https://tsumind.com/%2e%2e/khac',
      'https://tsumind.com/a%2Fb',
      'https://tsumind.com/a%5cb',
      'https://github.com/tsumind-orgx/a',
      'https://github.com/tsumind-org/../khac/x',
      'https://github.com/tsumind-org/%2e%2e/khac',
      'https://github.com.evil.vn/tsumind-org/',
      'https://play.google.com/store/apps/details?id=com.khac.app',
      'https://play.google.com/store/apps/details?id=$_id&id=$_id',
      'market://details?id=com.khac.app',
      'https://xn--tsumnd-x.com/',
      'https://tsumínd.com/',
      'https://tsumind.com/ a',
      'javascript:alert(1)',
      'intent://x#Intent;end',
      'file:///etc/passwd',
      'data:text/html,x',
    ];
    for (final u in qua) {
      test('qua: $u', () => expect(allowedExternalUri(u), isNotNull));
    }
    for (final u in truot) {
      test('trượt: $u', () => expect(allowedExternalUri(u), isNull));
    }
  });

  Future<(FakeUrlOpener, GlobalKey)> pumpButton(WidgetTester tester) async {
    final urls = FakeUrlOpener();
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: key,
              onPressed: () =>
                  confirmAndOpenExternal(context, urls, 'https://tsumind.com/apps?tu=scan', dich: 'trang sản phẩm'),
              child: const Text('mở'),
            ),
          ),
        ),
      ),
    );
    return (urls, key);
  }

  testWidgets('bấm lối ra ⇒ modal hiện, chưa mở; Huỷ ⇒ không mở', (tester) async {
    final (urls, _) = await pumpButton(tester);
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    expect(find.text('Mở trang sản phẩm trên tsumind.com?'), findsOneWidget);
    expect(urls.opened, isEmpty);
    await tester.tap(find.byKey(const ValueKey('external-cancel')));
    await tester.pumpAndSettle();
    expect(urls.opened, isEmpty);
    expect(find.byKey(const ValueKey('external-dialog')), findsNothing);
  });

  testWidgets('focus mặc định ở Huỷ; Esc = Huỷ', (tester) async {
    final (urls, _) = await pumpButton(tester);
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    final cancel = tester.widget<TextButton>(find.byKey(const ValueKey('external-cancel')));
    expect(cancel.autofocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('external-dialog')), findsNothing);
    expect(urls.opened, isEmpty);
  });

  testWidgets('"Mở" ⇒ mở đúng một lần, đúng URL đã tuần tự hoá lại', (tester) async {
    final (urls, _) = await pumpButton(tester);
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('external-open')));
    await tester.pumpAndSettle();
    expect(urls.opened, ['https://tsumind.com/apps?tu=scan']);
  });

  testWidgets('URL ngoài danh sách trắng ⇒ không modal, không mở', (tester) async {
    final urls = FakeUrlOpener();
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final kq = await confirmAndOpenExternal(ctx, urls, 'https://evil.vn/', dich: 'x');
    await tester.pumpAndSettle();
    expect(kq, KetQuaMo.loi);
    expect(find.byKey(const ValueKey('external-dialog')), findsNothing);
    expect(urls.opened, isEmpty);
  });
}
