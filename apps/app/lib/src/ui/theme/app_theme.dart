// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'tokens.g.dart';

export 'tokens.g.dart';

/// Lựa chọn giao diện: chỉ Sáng/Tối/Hệ thống, mặc định Hệ thống (v3.8.0); giá trị cũ `warm` đọc thành `light`
/// (DESIGN_SYSTEM.md mục 1).
enum ThemeChoice {
  light,
  dark,
  system;

  static ThemeChoice parse(String? raw) => switch (raw) {
    'light' || 'warm' => ThemeChoice.light,
    'dark' => ThemeChoice.dark,
    _ => ThemeChoice.system,
  };

  ThemeMode get mode => switch (this) {
    ThemeChoice.light => ThemeMode.light,
    ThemeChoice.dark => ThemeMode.dark,
    ThemeChoice.system => ThemeMode.system,
  };
}

final class TsTheme extends ThemeExtension<TsTheme> {
  const TsTheme(this.palette);
  final TsPalette palette;

  @override
  TsTheme copyWith({TsPalette? palette}) => TsTheme(palette ?? this.palette);

  @override
  TsTheme lerp(TsTheme? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension TsThemeContext on BuildContext {
  TsPalette get palette => Theme.of(this).extension<TsTheme>()!.palette;
}

/// Viên chỉ báo tab đang chọn: `primary` phủ 14% (DESIGN_SYSTEM: 12-16%) lên nền thanh điều hướng.
Color navIndicator(TsPalette p) => p.primary.withValues(alpha: 0.14);

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? TsPalette.dark : TsPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.primary,
    onPrimary: p.onPrimary,
    secondary: p.textLink,
    onSecondary: p.onPrimary,
    error: p.danger,
    onError: p.onStatus,
    surface: p.bgSurface,
    onSurface: p.textPrimary,
    onSurfaceVariant: p.textSecondary,
    outline: p.borderControl,
    outlineVariant: p.border,
    surfaceContainerLowest: p.bgBase,
    surfaceContainerLow: p.bgSurface,
    surfaceContainer: p.bgSubtle,
    surfaceContainerHigh: p.bgHover,
    surfaceContainerHighest: p.bgHover,
    scrim: p.overlay,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Inter',
    fontFamilyFallback: const ['SF Pro Text', 'Segoe UI', 'Roboto'],
  );
  final text = base.textTheme
      .apply(bodyColor: p.textPrimary, displayColor: p.textPrimary, fontFamily: 'Inter')
      .copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontFamily: TsFont.display,
          fontSize: TsFontSize.h1,
          fontWeight: FontWeight.w700,
          height: TsLineHeight.heading,
          color: p.textPrimary,
        ),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontFamily: TsFont.display,
          fontSize: TsFontSize.h2,
          fontWeight: FontWeight.w600,
          height: TsLineHeight.heading,
          color: p.textPrimary,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontFamily: TsFont.display,
          fontSize: TsFontSize.h3,
          fontWeight: FontWeight.w600,
          height: TsLineHeight.heading,
          color: p.textPrimary,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontSize: TsFontSize.h4,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(
          fontSize: TsFontSize.bodyWebLg,
          height: TsLineHeight.body,
          color: p.textPrimary,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
          fontSize: TsFontSize.bodyWeb,
          height: TsLineHeight.body,
          color: p.textPrimary,
        ),
        bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: TsFontSize.sm, color: p.textSecondary),
        labelSmall: base.textTheme.labelSmall?.copyWith(fontSize: TsFontSize.xs, color: p.textSecondary),
      );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(TsRadius.md),
    borderSide: BorderSide(color: p.borderControl),
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(TsRadius.control));
  const minButton = Size(64, 48);
  // Kiểu phẳng (ADR-0074): lớp nổi tách khỏi trang bằng viền mảnh, không bóng.
  RoundedRectangleBorder flat(double radius) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: BorderSide(color: p.border),
  );
  const noElevation = WidgetStatePropertyAll<double>(0);
  return base.copyWith(
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: p.bgBase,
    canvasColor: p.bgBase,
    dividerColor: p.border,
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    focusColor: p.focusRing.withValues(alpha: 0.16),
    hoverColor: p.bgHover,
    extensions: [TsTheme(p)],
    appBarTheme: AppBarTheme(
      backgroundColor: p.bgBase,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(color: p.bgSurface, elevation: 0, margin: EdgeInsets.zero, shape: flat(TsRadius.lg)),
    dialogTheme: DialogThemeData(
      backgroundColor: p.bgSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: flat(TsRadius.lg),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.bgSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(TsRadius.lg)),
        side: BorderSide(color: p.border),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.bgSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: flat(TsRadius.md),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.bgSurface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: noElevation,
        shape: WidgetStatePropertyAll(flat(TsRadius.md)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: p.focusRing, width: 2)),
      errorBorder: border.copyWith(borderSide: BorderSide(color: p.danger)),
      focusedErrorBorder: border.copyWith(borderSide: BorderSide(color: p.danger, width: 2)),
      labelStyle: TextStyle(color: p.textSecondary),
      floatingLabelStyle: TextStyle(color: p.textPrimary),
      helperStyle: TextStyle(color: p.textSecondary),
      hintStyle: TextStyle(color: p.textMuted),
      errorStyle: TextStyle(color: p.danger),
      filled: true,
      fillColor: p.bgSurface,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        minimumSize: minButton,
        shape: buttonShape,
      ).copyWith(elevation: noElevation),
    ),
    elevatedButtonTheme: const ElevatedButtonThemeData(style: ButtonStyle(elevation: noElevation)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.textPrimary,
        side: BorderSide(color: p.borderControl),
        minimumSize: minButton,
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.textLink, minimumSize: minButton, shape: buttonShape),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.primary,
      foregroundColor: p.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      disabledElevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TsRadius.lg)),
    ),
    // BG-0008 + DESIGN_SYSTEM "Biểu tượng trên nền trạng thái": đặt CẢ viên chỉ báo và màu biểu tượng/nhãn theo
    // WidgetState.selected. Thiếu iconTheme thì M3 lấy onSecondaryContainer (trắng) trên viên nhạt ⇒ tab đang chọn mất hình.
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: p.bgSurface,
      indicatorColor: navIndicator(p),
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.primary : p.iconNav),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? TextStyle(fontSize: TsFontSize.xs, fontWeight: FontWeight.w600, color: p.textPrimary)
            : TextStyle(fontSize: TsFontSize.xs, fontWeight: FontWeight.w500, color: p.textSecondary),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      elevation: 0,
      backgroundColor: p.bgSurface,
      indicatorColor: navIndicator(p),
      selectedIconTheme: IconThemeData(color: p.primary),
      unselectedIconTheme: IconThemeData(color: p.iconNav),
      selectedLabelTextStyle: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary),
      unselectedLabelTextStyle: TextStyle(color: p.textSecondary),
    ),
    // Chip đang chọn dùng cùng nền nhạt như viên điều hướng: biểu tượng avatar/dấu chọn màu primary vẫn nhìn rõ.
    chipTheme: ChipThemeData(
      elevation: 0,
      pressElevation: 0,
      selectedColor: navIndicator(p),
      checkmarkColor: p.primary,
      // Chip bị vô hiệu giữ vẻ mờ 38% của M3.
      labelStyle: TextStyle(
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? p.textPrimary.withValues(alpha: 0.38) : p.textPrimary,
        ),
      ),
      iconTheme: IconThemeData(color: p.primary, size: 18),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: p.primary,
        selectedForegroundColor: p.onPrimary,
        foregroundColor: p.textPrimary,
        side: BorderSide(color: p.borderControl),
        minimumSize: const Size(48, 48),
      ),
    ),
    listTileTheme: ListTileThemeData(iconColor: p.textSecondary, textColor: p.textPrimary, minVerticalPadding: 8),
    switchTheme: SwitchThemeData(trackOutlineColor: WidgetStatePropertyAll(p.borderControl)),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TsRadius.md)),
    ),
  );
}
