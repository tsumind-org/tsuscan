import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ui/theme/app_theme.dart';

/// Cài đặt không bí mật (giao diện, bật khóa app). Lưu bằng SharedPreferences.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs)
    : _theme = ThemeChoice.parse(_prefs.getString(_kTheme)),
      _lockEnabled = _prefs.getBool(_kLock) ?? false,
      _biometricEnabled = _prefs.getBool(_kBiometric) ?? false;

  static const _kTheme = 'theme';
  static const _kLock = 'app_lock';
  static const _kBiometric = 'app_lock_biometric';
  static const _kScanMode = 'scan_mode';
  static const _kAutoOcr = 'ocr_auto';
  static const _kResumeTab = 'resume_tab';

  final SharedPreferences _prefs;
  ThemeChoice _theme;
  bool _lockEnabled;
  bool _biometricEnabled;

  ThemeChoice get theme => _theme;

  bool get lockEnabled => _lockEnabled;
  bool get biometricEnabled => _biometricEnabled;

  /// Mã chế độ quét dùng lần trước (`ScanMode.name`; tầng quét tự kiểm hợp lệ).
  String? get scanMode => _prefs.getString(_kScanMode);

  Future<void> setScanMode(String v) => _prefs.setString(_kScanMode, v);

  /// Tự nhận dạng chữ sau khi lưu bản quét (chỉ khi đã có mô hình).
  bool get autoOcr => _prefs.getBool(_kAutoOcr) ?? false;

  Future<void> setAutoOcr(bool v) async {
    await _prefs.setBool(_kAutoOcr, v);
    notifyListeners();
  }

  /// Mục khung chính đang mở (khung chính báo mỗi lần đổi mục; chỉ trong bộ nhớ).
  int currentTab = 0;

  /// `resume_route` (`APP_INTEGRITY.md` mục 2.7 bước 4): ghi mục đang mở NGAY TRƯỚC khi giao gói cho trình cài, để lần mở
  /// đầu tiên sau cập nhật quay lại đúng chỗ.
  Future<void> saveResumeTab() => _prefs.setInt(_kResumeTab, currentTab);

  /// Đọc rồi xoá `resume_route` (chỉ dùng một lần); không có/sai ⇒ `null`.
  int? takeResumeTab(int tabs) {
    final v = _prefs.getInt(_kResumeTab);
    if (v != null) _prefs.remove(_kResumeTab);
    return v != null && v >= 0 && v < tabs ? v : null;
  }

  /// Mốc bộ chọn số bản ghi (`DATA_TABLE.md` mục 2).
  static const pageSizes = [10, 20, 50, 100, 200];

  /// Số bản ghi mỗi trang đã nhớ cho đúng bảng [tableId] (khoá theo `DATA_TABLE.md` mục 5); sai mốc ⇒ 10.
  /// Bản cũ lưu dưới khoá trước đổi tên: chuyển sang khoá mới một lần rồi xoá khoá cũ.
  int pageSize(String tableId) {
    final cu = 'tsudev.pagesize.$tableId'; // TMNC-EXCEPTION: đọc khoá cũ để chuyển
    final giaTriCu = _prefs.getInt(cu);
    var v = _prefs.getInt(_pageSizeKey(tableId));
    if (giaTriCu != null) {
      if (v == null) unawaited(_prefs.setInt(_pageSizeKey(tableId), v = giaTriCu));
      unawaited(_prefs.remove(cu));
    }
    return pageSizes.contains(v) ? v! : 10;
  }

  static String _pageSizeKey(String tableId) => 'tsumind.pagesize.$tableId';

  Future<void> setPageSize(String tableId, int v) async {
    if (!pageSizes.contains(v)) return;
    await _prefs.setInt(_pageSizeKey(tableId), v);
  }

  Future<void> setTheme(ThemeChoice v) async {
    _theme = v;
    notifyListeners();
    await _prefs.setString(_kTheme, v.name);
  }

  Future<void> setLockEnabled(bool v) async {
    _lockEnabled = v;
    if (!v) _biometricEnabled = false;
    notifyListeners();
    await _prefs.setBool(_kLock, v);
    await _prefs.setBool(_kBiometric, _biometricEnabled);
  }

  Future<void> setBiometricEnabled(bool v) async {
    _biometricEnabled = v;
    notifyListeners();
    await _prefs.setBool(_kBiometric, v);
  }
}
