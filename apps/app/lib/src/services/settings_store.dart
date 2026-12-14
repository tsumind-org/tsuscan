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
  static const _kResumeDoc = 'resume_document';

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
  Future<void> saveResumeTab() async {
    await _prefs.setInt(_kResumeTab, currentTab);
    // Chỉ lưu tài liệu mở trong CHÍNH mục đang hiện (mỗi mục có Navigator riêng): tài liệu ở mục khác không mở nhầm mục.
    final doc = _documentTab == currentTab ? currentDocumentId : null;
    if (doc == null) {
      await _prefs.remove(_kResumeDoc);
    } else {
      await _prefs.setString(_kResumeDoc, doc);
    }
  }

  /// Tài liệu đang mở trên cùng (trang tài liệu đặt khi mở, xoá khi đóng; chỉ trong bộ nhớ) - lưu kèm `resume_route`.
  String? get currentDocumentId => _documentId;
  String? _documentId;
  int? _documentTab;

  /// Trang tài liệu báo đang mở [id] (trong mục [currentTab]) hoặc đã đóng (`null`, chỉ khi vẫn là tài liệu đó).
  void documentOpened(String id) {
    _documentId = id;
    _documentTab = currentTab;
  }

  void documentClosed(String id) {
    if (_documentId != id) return;
    _documentId = null;
    _documentTab = null;
  }

  /// Đọc rồi xoá tài liệu cần mở lại sau cập nhật (chỉ dùng một lần); không có ⇒ `null`.
  String? takeResumeDocument() {
    final v = _prefs.getString(_kResumeDoc);
    if (v != null) _prefs.remove(_kResumeDoc);
    return v == null || v.isEmpty ? null : v;
  }

  /// Đọc rồi xoá `resume_route` (chỉ dùng một lần); không có/sai ⇒ `null`.
  int? takeResumeTab(int tabs) {
    final v = _prefs.getInt(_kResumeTab);
    if (v != null) _prefs.remove(_kResumeTab);
    return v != null && v >= 0 && v < tabs ? v : null;
  }

  /// Mốc bộ chọn số bản ghi (`DATA_TABLE.md` mục 2).
  static const pageSizes = [10, 20, 50, 100, 200];

  /// Số bản ghi mỗi trang đã nhớ cho đúng bảng [tableId] (khoá theo `DATA_TABLE.md` mục 5); sai mốc ⇒ 10.
  // TMNC-EXCEPTION: tên khoá theo hợp đồng chung `DATA_TABLE.md` mục 5 (bộ quy ước còn ghi `tsudev.pagesize`); đổi khi bộ quy ước đổi.
  int pageSize(String tableId) {
    final v = _prefs.getInt('tsudev.pagesize.$tableId'); // TMNC-EXCEPTION: như trên
    return pageSizes.contains(v) ? v! : 10;
  }

  Future<void> setPageSize(String tableId, int v) async {
    if (!pageSizes.contains(v)) return;
    await _prefs.setInt('tsudev.pagesize.$tableId', v); // TMNC-EXCEPTION: như trên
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
