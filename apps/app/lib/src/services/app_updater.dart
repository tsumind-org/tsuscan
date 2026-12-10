import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../bridge/generated/api/error.dart';
import '../bridge/generated/api/update.dart' as api;
import '../bridge/generated/api/update.dart' show UpdatePackage;

export '../bridge/generated/api/update.dart' show UpdatePackage, UpdateTarget;

/// Cách cập nhật của bản đang chạy (`APP_INTEGRITY.md` mục 2.7 bảng kênh).
enum UpdateRoute {
  /// Android kênh `github`: tải + kiểm APK bằng lõi Rust rồi `PackageInstaller`.
  apk,

  /// Android kênh `play`: In-App Updates `IMMEDIATE`.
  play,

  /// Không cập nhật tại chỗ được (Windows trước P10, Linux, web): **Tải thủ công**.
  manual,
}

/// Mã lỗi ổn định của luồng cập nhật (giao diện ánh xạ sang câu thông báo).
abstract final class UpdateCodes {
  static const cancelled = 'update.cancelled';
  static const network = 'update.network';
  static const io = 'update.io';
  static const notNewer = 'update.not_newer';
  static const verify = 'update.verify';
  static const permission = 'update.permission';
  static const busy = 'update.busy';
  static const storePending = 'update.store_pending';
}

/// Tiến trình tải gói (`APP_INTEGRITY.md` mục 2.7 bước 1).
final class UpdateProgressEvent {
  const UpdateProgressEvent(this.received, this.total, [this.package]);
  final int received;
  final int total;

  /// Có ở sự kiện cuối: gói đã tải + kiểm xong.
  final UpdatePackage? package;
}

/// Lỗi cập nhật một chạm - mã [UpdateCodes].
final class UpdateFailure implements Exception {
  const UpdateFailure(this.code);
  final String code;

  @override
  String toString() => 'UpdateFailure($code)';
}

/// Lỗi lõi Rust ⇒ mã ổn định. Mọi lỗi kiểm (chữ ký, khớp mô tả, SHA-256, quá cỡ) gộp chung `update.verify`.
String updateCodeOf(Object e) => switch (e) {
  UpdateFailure(:final code) => code,
  ApiError(:final kind) => switch (kind) {
    ApiErrorKind.cancelled => UpdateCodes.cancelled,
    ApiErrorKind.updateNetwork => UpdateCodes.network,
    ApiErrorKind.updateNotNewer => UpdateCodes.notNewer,
    ApiErrorKind.storage => UpdateCodes.io,
    ApiErrorKind.updateBadSignature ||
    ApiErrorKind.updateMismatch ||
    ApiErrorKind.updateHashMismatch ||
    ApiErrorKind.updateTooLarge => UpdateCodes.verify,
    _ => UpdateCodes.io,
  },
  _ => UpdateCodes.io,
};

/// Cập nhật một chạm (DP-0003); test thay bằng bản giả.
abstract interface class AppUpdater {
  /// Kênh cài thực tế của bản đang chạy.
  UpdateRoute get route;

  /// Tải + kiểm gói của `latest`. Lỗi/huỷ ⇒ luồng báo [UpdateFailure], không còn tệp tạm.
  Stream<UpdateProgressEvent> download(String latest);

  /// Huỷ lượt tải đang chạy (luồng kết thúc bằng `update.cancelled`).
  void cancel();

  /// Kiểm lại gói rồi giao cho trình cài của hệ điều hành (`apk`) hoặc In-App Updates (`play`).
  Future<void> install(UpdatePackage? package);

  /// Mở lại màn xác nhận cài đang chờ (người dùng rời màn đó, hoặc Android chặn mở khi app ở nền).
  Future<void> reconfirm();

  /// Dọn tệp tạm (sau huỷ/lỗi và lần mở đầu tiên sau cập nhật).
  void clean();
}

/// Nền tảng chưa cập nhật tại chỗ được ⇒ chỉ **Tải thủ công**.
final class ManualAppUpdater implements AppUpdater {
  const ManualAppUpdater();
  @override
  UpdateRoute get route => UpdateRoute.manual;
  @override
  Stream<UpdateProgressEvent> download(String latest) => Stream.error(const UpdateFailure(UpdateCodes.io));
  @override
  void cancel() {}
  @override
  Future<void> install(UpdatePackage? package) async => throw const UpdateFailure(UpdateCodes.io);
  @override
  Future<void> reconfirm() async {}
  @override
  void clean() {}
}

/// Cầu Kotlin `UpdateBridge` (mỗi flavor một bản); test thay bằng bản giả.
abstract interface class AndroidUpdateChannel {
  /// `arm64` / `universal` (kênh `github`).
  Future<String> arch();

  /// Giao APK đã kiểm cho `PackageInstaller`. Chỉ trả về khi KHÔNG cài (ném [PlatformException] mã `update.*`).
  Future<void> install(String path);

  /// In-App Updates `IMMEDIATE` (kênh `play`).
  Future<void> play();

  /// Mở lại màn xác nhận của phiên cài đang chờ; không có phiên ⇒ không làm gì.
  Future<void> confirm();
}

final class MethodAndroidUpdateChannel implements AndroidUpdateChannel {
  const MethodAndroidUpdateChannel([this._c = const MethodChannel('com.tsumind.tsuscan/update')]);
  final MethodChannel _c;

  @override
  Future<String> arch() async => await _c.invokeMethod<String>('arch') ?? 'universal';

  @override
  Future<void> install(String path) => _c.invokeMethod<void>('install', {'path': path});

  @override
  Future<void> play() => _c.invokeMethod<void>('play');

  @override
  Future<void> confirm() => _c.invokeMethod<void>('confirm');
}

/// Phần lõi Rust (test thay bằng bản giả).
abstract interface class UpdateCore {
  /// Tải + kiểm gói `target`; lỗi/huỷ ⇒ [UpdateFailure].
  Stream<UpdateProgressEvent> download(String dir, String latest, String current, api.UpdateTarget target);

  /// Huỷ lượt tải đang chạy.
  void cancel();

  /// Kiểm lại gói ngay trước khi cài; trả đường dẫn được phép giao cho trình cài.
  String checkedPath(String dir, api.UpdateTarget target, UpdatePackage package);
  void clean(String dir);
}

final class RustUpdateCore implements UpdateCore {
  api.UpdateCancel? _cancel;

  @override
  void cancel() => _cancel?.cancel();

  @override
  Stream<UpdateProgressEvent> download(String dir, String latest, String current, api.UpdateTarget target) => api
      .updateDownload(
        tempDir: dir,
        latest: latest,
        current: current,
        target: target,
        cancel: _cancel = api.UpdateCancel(),
      )
      .map((e) => UpdateProgressEvent(e.received.toInt(), e.total.toInt(), e.package))
      .handleError((Object e) => throw UpdateFailure(updateCodeOf(e)));

  @override
  String checkedPath(String dir, api.UpdateTarget target, UpdatePackage package) {
    try {
      return api.updateCheckedPath(tempDir: dir, target: target, package: package);
    } on ApiError catch (e) {
      throw UpdateFailure(updateCodeOf(e));
    }
  }

  @override
  void clean(String dir) => api.updateClean(tempDir: dir);
}

/// Cập nhật một chạm Android (ADR-0016): kênh `github` tải + kiểm APK bằng lõi Rust rồi `PackageInstaller`; kênh `play` giao
/// hẳn cho In-App Updates. Tệp tạm ở `<cacheDir>/update` (thư mục riêng của app, trùng thư mục Kotlin chấp nhận).
final class AndroidAppUpdater implements AppUpdater {
  AndroidAppUpdater({
    required this.current,
    required this.channel,
    required this.tempDir,
    this.bridge = const MethodAndroidUpdateChannel(),
    UpdateCore? core,
  }) : _core = core ?? RustUpdateCore();

  /// `<cacheDir>/update` - phải trùng `File(cacheDir, "update")` phía Kotlin.
  static String tempDirFor(String cacheDir) => '$cacheDir${Platform.pathSeparator}update';

  final String current;
  final String channel;
  final String tempDir;
  final AndroidUpdateChannel bridge;
  final UpdateCore _core;
  api.UpdateTarget? _target;

  @override
  UpdateRoute get route => channel == 'play' ? UpdateRoute.play : UpdateRoute.apk;

  @override
  Stream<UpdateProgressEvent> download(String latest) async* {
    final api.UpdateTarget target;
    try {
      // Cầu của flavor `play` trả `play`: dựng lệch `TSUSCAN_CHANNEL` ⇒ dừng TRƯỚC khi tải.
      target = _target = switch (await bridge.arch()) {
        'arm64' => api.UpdateTarget.androidArm64,
        'universal' => api.UpdateTarget.androidUniversal,
        _ => throw const UpdateFailure(UpdateCodes.io),
      };
    } on Object {
      throw const UpdateFailure(UpdateCodes.io);
    }
    yield* _core.download(tempDir, latest, current, target);
  }

  @override
  void cancel() => _core.cancel();

  @override
  Future<void> install(UpdatePackage? package) async {
    try {
      if (route == UpdateRoute.play) {
        await bridge.play();
        return;
      }
      final target = _target;
      if (package == null || target == null) throw const UpdateFailure(UpdateCodes.io);
      final path = _core.checkedPath(tempDir, target, package);
      await bridge.install(path);
    } on PlatformException catch (e) {
      throw UpdateFailure(e.code.startsWith('update.') ? e.code : UpdateCodes.io);
    } on MissingPluginException {
      // Flavor và `TSUSCAN_CHANNEL` lệch nhau lúc dựng ⇒ cầu không có phương thức.
      throw const UpdateFailure(UpdateCodes.io);
    }
  }

  @override
  Future<void> reconfirm() async {
    try {
      await bridge.confirm();
    } on PlatformException {
      // Không mở lại được: người dùng còn "Tải thủ công".
    } on MissingPluginException {
      // Như trên.
    }
  }

  @override
  void clean() => _core.clean(tempDir);
}
