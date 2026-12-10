import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Tự kiểm chứng thư ký của chính gói đang chạy (`APP_INTEGRITY.md` 2.3, modal "Phiên bản không chính thức") - chỉ Android.
abstract interface class DeviceGuard {
  /// `true` chính thức, `false` gói bị ký lại/không đọc được chứng thư, `null` không kiểm (debug, kênh chưa ghim, nền tảng
  /// khác, lỗi kênh) - `null` KHÔNG BAO GIỜ khoá app.
  Future<bool?> official();
}

final class NoDeviceGuard implements DeviceGuard {
  const NoDeviceGuard();
  @override
  Future<bool?> official() async => null;
}

/// Kênh `com.tsumind.tsuscan/guard`, phương thức `official` (Kotlin so vân tay chứng thư với `apk-signing-cert.sha256` ghim
/// lúc dựng).
final class ChannelDeviceGuard implements DeviceGuard {
  ChannelDeviceGuard([this._channel = const MethodChannel('com.tsumind.tsuscan/guard')]);
  final MethodChannel _channel;

  static DeviceGuard forPlatform() => Platform.isAndroid ? ChannelDeviceGuard() : const NoDeviceGuard();

  @override
  Future<bool?> official() async {
    try {
      return await _channel.invokeMethod<bool>('official');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
