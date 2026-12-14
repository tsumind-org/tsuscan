import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/l10n/app_localizations.dart';
import 'package:tsuscan/src/app.dart';
import 'package:tsuscan/src/app_version.dart';
import 'package:tsuscan/src/bootstrap/platform.dart';
import 'package:tsuscan/src/bridge/generated/api/error.dart';
import 'package:tsuscan/src/data/memory_library.dart';
import 'package:tsuscan/src/features/lock/lock_screen.dart';
import 'package:tsuscan/src/features/update/unofficial_gate.dart';
import 'package:tsuscan/src/features/update/update_lock.dart';
import 'package:tsuscan/src/services/app_updater.dart';
import 'package:tsuscan/src/services/device_guard.dart';
import 'package:tsuscan/src/services/key_storage.dart';
import 'package:tsuscan/src/services/update_gate.dart';
import 'package:tsuscan/src/services/url_opener.dart';

import 'support.dart';

/// Cổng phiên bản phía giao diện (A2, `APP_INTEGRITY.md` mục 2.2, 2.3, 2.6, 2.7, 6). Chữ ký/hạn/chống phát lại/kênh/nền
/// tảng của bản kê kiểm ở `crates/tsuscan-integrity`; ở đây là modal, lịch kiểm, huy hiệu, luồng một chạm, danh sách trắng.

const _title = 'Cần cập nhật ứng dụng';
const _now = 'Cập nhật ngay';
const _export = 'Xuất dữ liệu';
const _latest = '26.12.1501';
const _releaseUrl = 'https://github.com/tsumind-org/tsuscan/releases/latest';

Finder get _modal => find.byKey(const ValueKey('update-lock'));

Finder get _modalButtons =>
    find.descendant(of: _modal, matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));

UpdateGateDto _gate({int behind = 1, bool? locked, String url = _releaseUrl}) => UpdateGateDto(
  locked: locked ?? behind > 0,
  latest: behind > 0 ? _latest : null,
  updateUrl: url,
  behind: behind,
  badge: switch (behind) {
    0 => UpdateBadge.none,
    1 => UpdateBadge.warning,
    _ => UpdateBadge.critical,
  },
  fresh: false,
);

final class FakeUpdateChecker implements UpdateChecker {
  UpdateGateDto cachedResult = unknownUpdateGate;

  /// `null` ⇒ lượt mạng lỗi (lõi trả bản đệm).
  UpdateGateDto? checkResult;
  int checks = 0;

  @override
  UpdateGateDto cached() => cachedResult;

  @override
  Future<UpdateGateDto> check() async {
    checks++;
    return checkResult ?? cachedResult;
  }
}

final class FakeAppUpdater implements AppUpdater {
  @override
  UpdateRoute route = UpdateRoute.apk;
  StreamController<UpdateProgressEvent>? stream;
  final installed = <UpdatePackage?>[];
  Object? installError;
  int cancels = 0;
  int cleans = 0;
  int reconfirms = 0;

  @override
  Future<void> reconfirm() async => reconfirms++;

  @override
  Stream<UpdateProgressEvent> download(String latest) => (stream = StreamController<UpdateProgressEvent>()).stream;

  @override
  void cancel() {
    cancels++;
    stream?.addError(const UpdateFailure(UpdateCodes.cancelled));
  }

  @override
  Future<void> install(UpdatePackage? package) async {
    installed.add(package);
    final e = installError;
    if (e != null) throw e;
  }

  @override
  void clean() => cleans++;
}

final class FakeGuard implements DeviceGuard {
  FakeGuard(this.result);
  final bool? result;
  @override
  Future<bool?> official() async => result;
}

final _pkg = UpdatePackage(
  version: _latest,
  asset: 'tsuscan_26.12.1501_android-arm64.apk',
  size: BigInt.from(10),
  sha256: '00',
);

typedef _Rig = ({FakePlatform platform, FakeUpdateChecker updates, FakeAppUpdater updater});

Future<_Rig> _pump(
  WidgetTester tester, {
  UpdateGateDto? cached,
  UpdateGateDto? check,
  FakeBackup? backup,
  DeviceGuard? guard,
  DateTime Function()? clock,
  Map<String, Object> prefs = const {},
  bool keyMissing = false,
  String? pin,
  MemoryLibraryRepository? repo,
}) async {
  tester.view.physicalSize = const Size(1000, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final updates = FakeUpdateChecker()
    ..cachedResult = cached ?? unknownUpdateGate
    ..checkResult = check;
  final updater = FakeAppUpdater();
  final platform = FakePlatform(repo: (repo ?? MemoryLibraryRepository(persistent: true))..backup = backup)
    ..updates = updates
    ..updater = updater;
  if (guard != null) platform.guard = guard;
  if (keyMissing) {
    platform
      ..result = const LibraryKeyMissing()
      ..useResult = true;
  }
  if (pin != null) await platform.storage.write(SecretKeys.pinVerifier, 'fake\$$pin');
  final settings = await freshSettings(prefs);
  await tester.pumpWidget(TsuScanApp(platform: platform, settings: settings, clock: clock));
  await tester.pumpAndSettle();
  return (platform: platform, updates: updates, updater: updater);
}

void main() {
  test('phiên bản trong mã khớp pubspec.yaml (khuôn YY.M.DDNN), kênh mặc định github', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(r'^version:\s*([0-9.]+)\+', multiLine: true).firstMatch(pubspec);
    expect(m, isNotNull);
    expect(appVersion, m!.group(1), reason: 'sửa cả lib/src/app_version.dart khi nâng version: trong pubspec.yaml');
    expect(appVersion, matches(RegExp(r'^\d{2}\.\d{1,2}\.\d{4}$')));
    expect(appChannel, 'github');
  });

  testWidgets('bản cũ thấy yêu cầu cập nhật: modal khoá, nguyên văn, đúng hai nút', (tester) async {
    await _pump(tester, cached: _gate());
    expect(_modal, findsOneWidget);
    expect(find.text(_title), findsOneWidget);
    expect(
      find.text(
        'Đã có phiên bản $_latest. Để bảo vệ an toàn cho bạn và hệ thống, phiên bản $appVersion không còn được '
        'sử dụng. Vui lòng cập nhật lên phiên bản mới nhất.',
      ),
      findsOneWidget,
    );
    expect(_modalButtons, findsNWidgets(2));
    expect(find.descendant(of: _modal, matching: find.text(_now)), findsOneWidget);
    expect(find.descendant(of: _modal, matching: find.text(_export)), findsOneWidget);
    expect(find.text('Cài đặt').hitTestable(), findsNothing, reason: 'app bên dưới không bấm được');
  });

  testWidgets('không biết (không bản đệm, mạng lỗi) ⇒ không khoá', (tester) async {
    final r = await _pump(tester);
    expect(r.updates.checks, 1);
    expect(_modal, findsNothing);
  });

  testWidgets('không đóng được: Esc, nút Quay lại', (tester) async {
    await _pump(tester, cached: _gate());
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_modal, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_modal, findsOneWidget);
  });

  testWidgets('bẫy focus: Tab chỉ đi giữa các nút của modal', (tester) async {
    await _pump(tester, cached: _gate());
    for (var i = 0; i < 6; i++) {
      final focused = FocusManager.instance.primaryFocus?.context;
      expect(focused, isNotNull);
      expect(focused!.findAncestorWidgetOfExactType<UpdateLockModal>(), isNotNull, reason: 'focus thoát ở lượt Tab $i');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
  });

  testWidgets('trình đọc màn hình: chỉ đọc modal, không đọc app bên dưới', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, cached: _gate());
    expect(find.bySemanticsLabel(_title), findsWidgets);
    expect(find.bySemanticsLabel('Cài đặt'), findsNothing);
    semantics.dispose();
  });

  testWidgets('APK: Cập nhật ngay KHÔNG qua modal xác nhận ⇒ tải, tiến trình, kiểm xong ⇒ cài + lưu resume_route', (
    tester,
  ) async {
    final r = await _pump(tester, cached: _gate());
    await tester.tap(find.text(_now));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('update-progress')),
      findsOneWidget,
      reason: 'không có hộp thoại xác nhận chen giữa',
    );
    r.updater.stream!.add(UpdateProgressEvent(5 * 1024 * 1024, 10 * 1024 * 1024));
    await tester.pump();
    expect(find.text('Đang tải bản cập nhật: 50% (5,0 MB / 10,0 MB)'), findsOneWidget);
    r.updater.stream!.add(UpdateProgressEvent(10, 10, _pkg));
    // Bước "đang cài" có thanh tiến trình không xác định (chạy mãi) ⇒ pump thay vì pumpAndSettle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(r.updater.installed, [_pkg]);
    expect(find.byKey(const ValueKey('update-installing')), findsOneWidget);
    expect(r.platform.urls.opened, isEmpty, reason: 'luồng APK không mở trình duyệt');
  });

  testWidgets('Hủy giữa lúc tải ⇒ về modal, không báo lỗi', (tester) async {
    final r = await _pump(tester, cached: _gate());
    await tester.tap(find.text(_now));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('update-cancel')));
    await tester.pumpAndSettle();
    expect(r.updater.cancels, 1);
    expect(find.byKey(const ValueKey('update-error')), findsNothing);
    expect(find.byKey(const ValueKey('update-now')), findsOneWidget);
  });

  testWidgets('gói không qua kiểm (chữ ký/SHA-256) ⇒ câu lỗi + Thử lại + Tải thủ công, vẫn khoá', (tester) async {
    final r = await _pump(tester, cached: _gate());
    await tester.tap(find.text(_now));
    await tester.pump();
    r.updater.stream!.addError(ApiError(kind: ApiErrorKind.updateHashMismatch, detail: 'x'));
    await tester.pumpAndSettle();
    expect(find.text('Bản cập nhật tải về không qua được bước kiểm tra an toàn nên chưa được cài.'), findsOneWidget);
    expect(find.byKey(const ValueKey('update-retry')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('update-manual')));
    await tester.pumpAndSettle();
    expect(r.platform.urls.opened, [_releaseUrl]);
    expect(_modal, findsOneWidget, reason: 'mở trang tải không gỡ khoá');
  });

  testWidgets('cài bị từ chối ở màn xác nhận Android ⇒ dọn tệp tạm, về modal', (tester) async {
    final r = await _pump(tester, cached: _gate());
    r.updater.installError = const UpdateFailure(UpdateCodes.cancelled);
    await tester.tap(find.text(_now));
    await tester.pump();
    r.updater.stream!.add(UpdateProgressEvent(10, 10, _pkg));
    await tester.pumpAndSettle();
    expect(r.updater.cleans, 1);
    expect(find.byKey(const ValueKey('update-now')), findsOneWidget);
  });

  testWidgets('đang cài không bao giờ kẹt: mở lại màn xác nhận, tải thủ công, xuất dữ liệu', (tester) async {
    final r = await _pump(tester, cached: _gate());
    await tester.tap(find.text(_now));
    await tester.pump();
    r.updater.stream!.add(UpdateProgressEvent(10, 10, _pkg));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('update-manual')), findsOneWidget);
    expect(find.byKey(const ValueKey('update-export')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('update-reconfirm')));
    expect(r.updater.reconfirms, 1);
  });

  testWidgets('chưa cấp quyền cài ⇒ câu hướng dẫn cho phép cài', (tester) async {
    final r = await _pump(tester, cached: _gate());
    r.updater.installError = const UpdateFailure(UpdateCodes.permission);
    await tester.tap(find.text(_now));
    await tester.pump();
    r.updater.stream!.add(UpdateProgressEvent(10, 10, _pkg));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cần cho phép TsuScan cài ứng dụng'), findsOneWidget);
  });

  testWidgets('Play: Cập nhật ngay ⇒ In-App Updates, không tải qua lõi', (tester) async {
    final r = await _pump(tester, cached: _gate());
    r.updater.route = UpdateRoute.play;
    await tester.tap(find.text(_now));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(r.updater.installed, [null]);
    expect(r.updater.stream, isNull);
  });

  testWidgets('không cài tại chỗ được ⇒ mở thẳng trang phát hành (không modal xác nhận)', (tester) async {
    final r = await _pump(tester, cached: _gate());
    r.updater.route = UpdateRoute.manual;
    await tester.tap(find.text(_now));
    await tester.pumpAndSettle();
    expect(r.platform.urls.opened, [_releaseUrl]);
    expect(_modal, findsOneWidget);
  });

  testWidgets('URL ngoài danh sách trắng (kể cả từ bản kê có chữ ký) ⇒ không mở, báo', (tester) async {
    final r = await _pump(tester, cached: _gate(url: 'https://github.com/ke-gian/tsuscan/releases'));
    r.updater.route = UpdateRoute.manual;
    await tester.tap(find.text(_now));
    await tester.pumpAndSettle();
    expect(r.platform.urls.opened, isEmpty);
    expect(find.textContaining('scan.tsumind.com'), findsOneWidget);
  });

  testWidgets('resume_route: lưu mục đang mở trước khi cài, lần mở sau quay lại đúng mục', (tester) async {
    final settings = await freshSettings();
    settings.currentTab = 2;
    await settings.saveResumeTab();
    expect(settings.takeResumeTab(4), 2);
    expect(settings.takeResumeTab(4), isNull, reason: 'chỉ dùng một lần');
    await settings.saveResumeTab();
    expect(settings.takeResumeTab(2), isNull, reason: 'chỉ số ngoài khung ⇒ bỏ');

    await _pump(tester, prefs: {'resume_tab': 3});
    expect(find.text('Giao diện'), findsWidgets, reason: 'mở thẳng mục Cài đặt');
  });

  testWidgets('resume_route: tài liệu đang mở lúc cài ⇒ mở lại đúng tài liệu; tài liệu không còn ⇒ ở lại mục', (tester) async {
    final settings = await freshSettings();
    settings.currentTab = 0;
    settings.documentOpened('d1');
    settings.currentTab = 2;
    await settings.saveResumeTab();
    expect(settings.takeResumeDocument(), isNull, reason: 'tài liệu ở mục khác mục đang hiện ⇒ không lưu');
    settings
      ..currentTab = 0
      ..documentOpened('d1');
    await settings.saveResumeTab();
    expect(settings.takeResumeDocument(), 'd1');
    expect(settings.takeResumeDocument(), isNull, reason: 'chỉ dùng một lần');
    settings.documentClosed('d1');
    await settings.saveResumeTab();
    expect(settings.takeResumeDocument(), isNull, reason: 'đã đóng tài liệu ⇒ không mở lại');

    final repo = MemoryLibraryRepository(persistent: true);
    final id = await repo.createDocument('Hợp đồng thuê nhà');
    await _pump(tester, repo: repo, prefs: {'resume_tab': 0, 'resume_document': id});
    expect(find.text('Hợp đồng thuê nhà'), findsWidgets);
    expect(find.byType(BackButton), findsOneWidget, reason: 'đang ở trang tài liệu, không phải danh sách');
  });

  testWidgets('resume_route: tài liệu đã bị xoá ⇒ không mở, ở lại mục', (tester) async {
    await _pump(tester, prefs: {'resume_tab': 0, 'resume_document': 'khong-ton-tai'});
    expect(find.byType(BackButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Xuất dữ liệu ⇒ hộp thoại mật khẩu PHÍA TRÊN modal, lưu .tsubak, vẫn khoá', (tester) async {
    final backup = FakeBackup();
    await _pump(tester, cached: _gate(), backup: backup);
    await tester.tap(find.text(_export));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Mật khẩu'), 'mat-khau-dai-1');
    await tester.enterText(find.widgetWithText(TextField, 'Nhập lại mật khẩu'), 'mat-khau-dai-1');
    await tester.tap(find.widgetWithText(FilledButton, 'Xuất'));
    await tester.pumpAndSettle();
    expect(backup.exports.single, ('/giả/sao-luu.tsubak', 'mat-khau-dai-1'));
    expect(_modal, findsOneWidget);
  });

  testWidgets('kho chưa mở được vẫn khoá; Xuất dữ liệu vô hiệu', (tester) async {
    await _pump(tester, cached: _gate(), keyMissing: true);
    expect(_modal, findsOneWidget);
    final export = tester.widget<ButtonStyleButton>(find.byKey(const ValueKey('update-export')));
    expect(export.onPressed, isNull);
  });

  testWidgets('app khoá PIN: màn khoá che modal (Xuất dữ liệu không vượt PIN)', (tester) async {
    await _pump(tester, cached: _gate(), backup: FakeBackup(), prefs: {'app_lock': true}, pin: '2468');
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.text(_export).hitTestable(), findsNothing);
    expect(find.text(_export), findsOneWidget, reason: 'modal vẫn ở dưới, hiện ngay sau khi mở khoá');
  });

  testWidgets('lịch kiểm: mở app (bản đệm + mạng), quay lại ≥ 30 phút, mỗi 6 giờ', (tester) async {
    var clock = DateTime(2026, 12, 10, 8);
    final r = await _pump(tester, check: unknownUpdateGate, clock: () => clock);
    expect(r.updates.checks, 1, reason: 'kiểm khi mở app');

    void cycle(Duration away) {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      clock = clock.add(away);
      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
    }

    cycle(const Duration(minutes: 29));
    await tester.pump();
    expect(r.updates.checks, 1, reason: 'ở nền 29 phút ⇒ không kiểm');
    cycle(const Duration(minutes: 30));
    await tester.pump();
    expect(r.updates.checks, 2, reason: 'ở nền 30 phút ⇒ kiểm');

    r.updates.checkResult = _gate(behind: 2);
    await tester.pump(const Duration(hours: 6));
    await tester.pumpAndSettle();
    expect(r.updates.checks, 3);
    expect(_modal, findsOneWidget, reason: 'lượt mạng thấy bản mới ⇒ khoá ngay');
  });

  group('huy hiệu bản cũ (mục 2.6)', () {
    Future<void> pumpBadge(WidgetTester tester, UpdateBadge badge, {bool hc = false}) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(highContrast: hc),
          child: MaterialApp(
            locale: const Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(child: UpdateBadgeIcon(badge: badge)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('k = 0 ⇒ không huy hiệu', (tester) async {
      await pumpBadge(tester, UpdateBadge.none);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('k = 1 ⇒ vàng + nhãn trợ năng', (tester) async {
      await pumpBadge(tester, UpdateBadge.warning);
      expect(find.byTooltip('Có phiên bản mới - cần cập nhật'), findsOneWidget);
      final img = tester.widget<Image>(find.byType(Image));
      expect((img.image as AssetImage).assetName, 'assets/update-badge/badge-update-warning-24.png');
    });

    testWidgets('k ≥ 2 ⇒ đỏ; tương phản cao ⇒ bản -hc', (tester) async {
      await pumpBadge(tester, UpdateBadge.critical, hc: true);
      expect(find.byTooltip('Đã cũ nhiều phiên bản - cần cập nhật ngay'), findsOneWidget);
      final img = tester.widget<Image>(find.byType(Image));
      expect((img.image as AssetImage).assetName, 'assets/update-badge/badge-update-critical-hc-24.png');
    });

    test('tài sản huy hiệu trùng byte bộ chung .standards/templates/update-badge', () {
      for (final level in ['warning', 'critical']) {
        for (final hc in ['', '-hc']) {
          for (final px in [24, 48]) {
            final name = 'badge-update-$level$hc-$px.png';
            final mine = File('assets/update-badge/$name');
            final chung = File('../../.standards/templates/update-badge/png/$name');
            expect(mine.readAsBytesSync(), chung.readAsBytesSync(), reason: name);
          }
        }
      }
    });

    testWidgets('khung chính: huy hiệu ở mục Cài đặt (dùng chung lượt kiểm)', (tester) async {
      // Huy hiệu không khoá (giả lập để thấy khung chính): thực tế k ≥ 1 luôn đi cùng modal khoá.
      await _pump(tester, cached: _gate(locked: false));
      expect(find.byKey(const ValueKey('update-badge-warning')), findsOneWidget);
    });
  });

  group('bản không chính thức (mục 2.3)', () {
    testWidgets('chứng thư khác vân tay ghim ⇒ modal không đóng được, đúng hai nút', (tester) async {
      final r = await _pump(tester, guard: FakeGuard(false), backup: FakeBackup());
      final modal = find.byKey(const ValueKey('unofficial-lock'));
      expect(modal, findsOneWidget);
      expect(find.text('Phiên bản không chính thức'), findsOneWidget);
      expect(
        find.descendant(of: modal, matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)),
        findsNWidgets(2),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(modal, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('unofficial-download')));
      await tester.pumpAndSettle();
      expect(r.platform.urls.opened, [officialDownloadUrl]);
    });

    testWidgets('không kiểm được (null) hoặc chính thức ⇒ không khoá', (tester) async {
      await _pump(tester, guard: FakeGuard(null));
      expect(find.byKey(const ValueKey('unofficial-lock')), findsNothing);
      await _pump(tester, guard: FakeGuard(true));
      expect(find.byKey(const ValueKey('unofficial-lock')), findsNothing);
    });
  });

  group('danh sách trắng URL (PRODUCT_POLICY 3.9 điểm 2)', () {
    String? ok(String u) => allowedExternalUri(u)?.toString();

    test('cho phép: tsumind.com, *.tsumind.com, github.com/tsumind-org, trang cửa hàng của chính app', () {
      expect(ok('https://tsumind.com/ung-ho?app=tsuscan'), 'https://tsumind.com/ung-ho?app=tsuscan');
      expect(ok('https://scan.tsumind.com/'), 'https://scan.tsumind.com/');
      expect(ok('https://SCAN.TSUMIND.COM/tai-ve'), 'https://scan.tsumind.com/tai-ve');
      expect(ok(_releaseUrl), _releaseUrl);
      expect(
        ok('https://play.google.com/store/apps/details?id=com.tsumind.tsuscan'),
        'https://play.google.com/store/apps/details?id=com.tsumind.tsuscan',
      );
      expect(ok('market://details?id=com.tsumind.tsuscan'), 'market://details?id=com.tsumind.tsuscan');
      expect(officialDownloadUrl, predicate<String>((u) => ok(u) != null));
    });

    test('từ chối: http, máy lạ, đuôi giả, nhãn rỗng, thông tin đăng nhập, cổng, org khác, app khác, scheme lạ', () {
      for (final u in [
        'http://scan.tsumind.com/',
        'https://tsumind.com.evil.example/',
        'https://eviltsumind.com/',
        'https://tsumind.co/',
        'https://scan..tsumind.com/',
        'https://user:pw@scan.tsumind.com/',
        'https://user@tsumind.com/',
        'https://scan.tsumind.com:8443/',
        'https://github.com/ke-gian/tsuscan',
        'https://github.com/tsumind-org/%2E%2E/ke-gian/tsuscan',
        'https://github.com/tsumind-org',
        'https://github.com/',
        'https://raw.githubusercontent.com/tsumind-org/tsuscan/main/x',
        'https://play.google.com/store/apps/details?id=com.khac',
        'https://play.google.com/store/apps/details?id=com.tsumind.tsuscan&id=com.khac',
        'https://play.google.com/store/search?q=x',
        'market://details?id=com.khac',
        'market://search?q=tsuscan',
        'ms-windows-store://pdp/?productid=x',
        'javascript:alert(1)',
        'intent://scan/#Intent;scheme=zxing;end',
        'file:///sdcard/a.apk',
        'https://scan.tsumind.com/#frag',
        '',
        'không phải url',
      ]) {
        expect(ok(u), isNull, reason: u);
      }
    });

    test('mở đúng chuỗi tuần tự hoá lại (không mở chuỗi gốc)', () {
      final u = allowedExternalUri('  https://scan.tsumind.com/tai-ve?x=1  ');
      expect(u.toString(), 'https://scan.tsumind.com/tai-ve?x=1');
    });
  });
}
