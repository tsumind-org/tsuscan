import 'dart:async';

import 'package:camera_platform_interface/camera_platform_interface.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/app.dart';
import 'package:tsuscan/src/data/memory_library.dart';
import 'package:tsuscan/src/data/scan_engine.dart';
import 'package:tsuscan/src/features/scan/camera_scan_page.dart';
import 'package:tsuscan/src/features/scan/scan_session.dart';
import 'package:tsuscan/src/services/update_gate.dart';

import 'support.dart';

/// Khoá chờ cập nhật phải nhả camera, không chỉ phủ lên (`APP_INTEGRITY.md` mục 2.2.1).

final class _FakeCamera extends CameraPlatform {
  final open = <int>{};
  int created = 0;

  /// Đặt trước để giữ lượt khởi tạo dở dang.
  Completer<void>? holdInit;

  /// Giữ lượt nhả dở dang.
  Completer<void>? holdDispose;
  bool denied = false;

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(name: 'sau', lensDirection: CameraLensDirection.back, sensorOrientation: 90),
  ];

  @override
  Future<int> createCameraWithSettings(CameraDescription description, MediaSettings mediaSettings) async {
    open.add(++created);
    return created;
  }

  @override
  Future<void> initializeCamera(int cameraId, {ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown}) async =>
      denied ? throw CameraException('CameraAccessDenied', 'từ chối') : holdInit?.future;

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(CameraInitializedEvent(cameraId, 1280, 720, ExposureMode.auto, true, FocusMode.auto, true));

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => StreamController<Never>().stream;

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) => StreamController<Never>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() => StreamController<Never>().stream;

  @override
  Future<void> lockCaptureOrientation(int cameraId, DeviceOrientation orientation) async {}

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async {}

  @override
  Widget buildPreview(int cameraId) => const SizedBox.expand();

  @override
  Future<void> dispose(int cameraId) async {
    open.remove(cameraId);
    await holdDispose?.future;
  }
}

final class _Checker implements UpdateChecker {
  UpdateGateDto value = unknownUpdateGate;
  @override
  UpdateGateDto cached() => value;
  @override
  Future<UpdateGateDto> check() async => value;
}

const _locked = UpdateGateDto(
  locked: true,
  latest: '26.12.3001',
  updateUrl: 'https://scan.tsumind.com/',
  behind: 1,
  badge: UpdateBadge.warning,
  fresh: false,
);

void main() {
  late _FakeCamera camera;
  late CameraPlatform old;
  late _Checker checker;
  late DateTime now;

  setUp(() {
    old = CameraPlatform.instance;
    CameraPlatform.instance = camera = _FakeCamera();
    checker = _Checker();
    now = DateTime(2026, 12, 25, 8);
  });
  tearDown(() => CameraPlatform.instance = old);

  // Quay lại sau hơn 30 phút ở nền: cổng kiểm lại bản kê, camera mở lại theo vòng đời.
  Future<void> recheck(WidgetTester tester, UpdateGateDto next) async {
    checker.value = next;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    now = now.add(const Duration(minutes: 31));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> openCamera(WidgetTester tester) async {
    final platform = FakePlatform(repo: MemoryLibraryRepository(persistent: true))..updates = checker;
    await tester.pumpWidget(TsuScanApp(platform: platform, settings: await freshSettings(), clock: () => now));
    await tester.pumpAndSettle();
    final session = ScanSession(const MemoryScanEngine(), ScanMode.values.first);
    addTearDown(session.dispose);
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(MaterialPageRoute<void>(builder: (_) => CameraScanPage(session: session))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('có bản mới lúc đang quét: camera nhả ngay và không mở lại; hết khóa thì mở lại', (tester) async {
    await openCamera(tester);
    expect(camera.open, hasLength(1), reason: 'đang quét');

    await recheck(tester, _locked);
    expect(find.byKey(const ValueKey('update-lock')), findsOneWidget);
    expect(camera.open, isEmpty, reason: 'khóa rồi thì không được giữ camera');

    // Xuống nền rồi quay lại: vẫn khóa, vẫn không mở.
    final created = camera.created;
    await recheck(tester, _locked);
    expect(camera.open, isEmpty);
    expect(camera.created, created, reason: 'không mở thử lần nào khi đang khóa');

    await recheck(tester, unknownUpdateGate);
    expect(camera.open, hasLength(1), reason: 'hết khóa thì quét tiếp');
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('bị khóa trong lúc camera đang mở dở: mở xong là nhả', (tester) async {
    camera.holdInit = Completer<void>();
    await openCamera(tester);
    expect(camera.open, hasLength(1));
    await recheck(tester, _locked);
    camera.holdInit!.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(camera.open, isEmpty);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('hết khóa đúng lúc đang nhả: camera vẫn mở lại', (tester) async {
    camera.holdInit = Completer<void>();
    await openCamera(tester);
    await recheck(tester, _locked);
    camera.holdDispose = Completer<void>();
    camera.holdInit!.complete();
    await tester.pump(const Duration(milliseconds: 100));
    await recheck(tester, unknownUpdateGate);
    expect(camera.open, isEmpty, reason: 'lượt nhả chưa xong');
    camera.holdDispose!.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(camera.open, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('đã từ chối quyền: cổng chỉ đổi huy hiệu thì không tự xin lại', (tester) async {
    camera.denied = true;
    await openCamera(tester);
    final created = camera.created;
    expect(created, greaterThan(0));
    await recheck(
      tester,
      const UpdateGateDto(locked: false, updateUrl: '', behind: 0, badge: UpdateBadge.none, fresh: true),
    );
    expect(camera.created, created);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
