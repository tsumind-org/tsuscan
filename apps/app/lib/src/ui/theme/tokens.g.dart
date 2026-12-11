// TỆP SINH TỰ ĐỘNG bởi tool/gen_tokens.dart - KHÔNG SỬA TAY.
// Nguồn: .standards/tokens/design-tokens.json v4.1.0 + products/scan.json (shape mem)

import 'dart:ui' show Color;

/// Bảng màu một chế độ (Sáng/Tối). Chế độ Ấm đã ngừng dùng (DESIGN_SYSTEM.md mục 1).
final class TsPalette {
  const TsPalette({
    required this.bgBase,
    required this.bgSurface,
    required this.bgSubtle,
    required this.bgHover,
    required this.border,
    required this.borderStrong,
    required this.borderControl,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textLink,
    required this.primary,
    required this.primaryHover,
    required this.primaryActive,
    required this.onPrimary,
    required this.focusRing,
    required this.accent,
    required this.glow,
    required this.iconInfo,
    required this.iconNav,
    required this.primaryFrom,
    required this.primaryTo,
    required this.primaryShadow,
    required this.highlight,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.onStatus,
    required this.overlay,
  });
  final Color bgBase;
  final Color bgSurface;
  final Color bgSubtle;
  final Color bgHover;
  final Color border;
  final Color borderStrong;
  final Color borderControl;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textLink;
  final Color primary;
  final Color primaryHover;
  final Color primaryActive;
  final Color onPrimary;
  final Color focusRing;
  final Color accent;
  final Color glow;
  final Color iconInfo;
  final Color iconNav;
  final Color primaryFrom;
  final Color primaryTo;
  final Color primaryShadow;
  final Color highlight;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color onStatus;
  final Color overlay;
  static const light = TsPalette(
    bgBase: Color(0xFFEEF1F5),
    bgSurface: Color(0xFFF8FAFC),
    bgSubtle: Color(0xFFE9EDF2),
    bgHover: Color(0xFFE6EAF0),
    border: Color(0xFFD5DBE3),
    borderStrong: Color(0xFFC3CBD6),
    borderControl: Color(0xFF64748B),
    textPrimary: Color(0xFF0A0A0A),
    textSecondary: Color(0xFF334155),
    textMuted: Color(0xFF475569),
    textLink: Color(0xFF3F5B69),
    primary: Color(0xFF506C7A),
    primaryHover: Color(0xFF3F5B69),
    primaryActive: Color(0xFF2F4B58),
    onPrimary: Color(0xFFFFFFFF),
    focusRing: Color(0xFF506C7A),
    accent: Color(0xFF34505D),
    glow: Color(0x1A506C7A),
    iconInfo: Color(0xFF506C7A),
    iconNav: Color(0xFF3F5B69),
    primaryFrom: Color(0xFF506C7A),
    primaryTo: Color(0xFF2F4B58),
    primaryShadow: Color(0x42506C7A),
    highlight: Color(0xFF34505D),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    danger: Color(0xFFDC2626),
    info: Color(0xFF0369A1),
    onStatus: Color(0xFFFFFFFF),
    overlay: Color(0x730A0A0A),
  );
  static const dark = TsPalette(
    bgBase: Color(0xFF0A0A0A),
    bgSurface: Color(0xFF0F1114),
    bgSubtle: Color(0xFF15181D),
    bgHover: Color(0xFF1C2027),
    border: Color(0xFF22272F),
    borderStrong: Color(0xFF2C323C),
    borderControl: Color(0xFF6E6E6E),
    textPrimary: Color(0xFFEDEDED),
    textSecondary: Color(0xFFB4B4B4),
    textMuted: Color(0xFF8F8F8F),
    textLink: Color(0xFF9FB9C6),
    primary: Color(0xFF8CAAB9),
    primaryHover: Color(0xFFA2BCC9),
    primaryActive: Color(0xFF7794A3),
    onPrimary: Color(0xFF0A0A0A),
    focusRing: Color(0xFF8CAAB9),
    accent: Color(0xFFB9CEDA),
    glow: Color(0x248CAAB9),
    iconInfo: Color(0xFF8CAAB9),
    iconNav: Color(0xFF9FB9C6),
    primaryFrom: Color(0xFFA2BCC9),
    primaryTo: Color(0xFF8CAAB9),
    primaryShadow: Color(0x428CAAB9),
    highlight: Color(0xFFB9CEDA),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    info: Color(0xFF38BDF8),
    onStatus: Color(0xFF0A0A0A),
    overlay: Color(0x99000000),
  );
}

/// Phông theo lớp bản sắc: tiêu đề h1-h3 (`fontDisplay`); thân bài giữ Inter của lớp nền.
abstract final class TsFont {
  static const String display = 'Lexend';
}

/// Bo góc (px), theo bộ `shape` của lớp bản sắc.
abstract final class TsRadius {
  static const double none = 0.0;
  static const double sm = 6.0;
  static const double md = 10.0;
  static const double lg = 14.0;
  static const double control = 10.0;
}

/// Khoảng cách bội số 4px.
abstract final class TsSpace {
  static const double s1 = 4.0;
  static const double s2 = 8.0;
  static const double s3 = 12.0;
  static const double s4 = 16.0;
  static const double s5 = 20.0;
  static const double s6 = 24.0;
  static const double s8 = 32.0;
  static const double s10 = 40.0;
  static const double s12 = 48.0;
}

/// Cỡ chữ (px).
abstract final class TsFontSize {
  static const double xs = 12.0;
  static const double sm = 13.0;
  static const double bodyDesktop = 14.0;
  static const double bodyDesktopLg = 15.0;
  static const double bodyWeb = 15.0;
  static const double bodyWebLg = 16.0;
  static const double h4 = 18.0;
  static const double h3 = 20.0;
  static const double h2 = 24.0;
  static const double h1 = 30.0;
}

/// Thời lượng chuyển động (ms).
abstract final class TsMotion {
  static const double fast = 120.0;
  static const double base = 180.0;
  static const double slow = 260.0;
}

/// Chiều cao dòng (hệ số).
abstract final class TsLineHeight {
  static const double heading = 1.3;
  static const double body = 1.55;
  static const double long = 1.6;
}
