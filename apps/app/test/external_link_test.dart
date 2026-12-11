import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/l10n/app_localizations.dart';
import 'package:tsuscan/src/services/url_opener.dart';
import 'package:tsuscan/src/ui/widgets/external_link.dart';

import 'support.dart';

const _id = 'com.tsumind.tsuscan';

void main() {
  group('danh sách trắng (bảng ca mẫu UNG_HO_VA_MO_NGOAI_APP mục 3 điểm 9d)', () {
    final qua = <String>[
      'https://tsumind.com/ung-ho?app=x',
      'HTTPS://TSUMIND.COM/',
      'https://files.tsumind.com/',
      'https://tsumind.com:443/',
      'https://tsumind.com/a%20b',
      'https://github.com/tsumind-org/tsuscan',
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

  Future<(FakeUrlOpener, GlobalKey)> pumpButton(WidgetTester tester, {required bool support}) async {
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
              onPressed: () => support
                  ? showSupportDialog(context, urls)
                  : confirmAndOpenExternal(context, urls, 'https://tsumind.com/ung-ho?app=scan', dich: 'trang ủng hộ'),
              child: const Text('mở'),
            ),
          ),
        ),
      ),
    );
    return (urls, key);
  }

  testWidgets('bấm lối ra ⇒ modal hiện, chưa mở; Huỷ ⇒ không mở', (tester) async {
    final (urls, _) = await pumpButton(tester, support: false);
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    expect(find.text('Mở trang ủng hộ trên tsumind.com?'), findsOneWidget);
    expect(urls.opened, isEmpty);
    await tester.tap(find.byKey(const ValueKey('external-cancel')));
    await tester.pumpAndSettle();
    expect(urls.opened, isEmpty);
    expect(find.byKey(const ValueKey('external-dialog')), findsNothing);
  });

  testWidgets('focus mặc định ở Huỷ; Esc = Huỷ', (tester) async {
    final (urls, _) = await pumpButton(tester, support: false);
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
    final (urls, _) = await pumpButton(tester, support: false);
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('external-open')));
    await tester.pumpAndSettle();
    expect(urls.opened, ['https://tsumind.com/ung-ho?app=scan']);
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
    final ok = await confirmAndOpenExternal(ctx, urls, 'https://evil.vn/', dich: 'x');
    await tester.pumpAndSettle();
    expect(ok, isFalse);
    expect(find.byKey(const ValueKey('external-dialog')), findsNothing);
    expect(urls.opened, isEmpty);
  });

  testWidgets('Ủng hộ: modal nguyên văn → modal xác nhận → mở trang ủng hộ', (tester) async {
    final (urls, _) = await pumpButton(tester, support: true);
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    expect(find.text('Ủng hộ tính năng mới'), findsOneWidget);
    expect(find.text('Kênh ủng hộ được công bố duy nhất tại tsumind.com.'), findsOneWidget);
    expect(urls.opened, isEmpty);
    await tester.tap(find.byKey(const ValueKey('support-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('external-dialog')), findsOneWidget);
    expect(urls.opened, isEmpty, reason: 'còn modal xác nhận');
    await tester.tap(find.byKey(const ValueKey('external-open')));
    await tester.pumpAndSettle();
    expect(urls.opened, [kSupportUrl]);
  });

  test('bản dựng play không có nút Ủng hộ (hằng biên dịch)', () {
    // Mặc định kênh `github` ⇒ có nút; `--dart-define=TSUSCAN_CHANNEL=play` ⇒ hằng false, nhánh bị cắt.
    expect(kShowSupport, isTrue);
  });
}
