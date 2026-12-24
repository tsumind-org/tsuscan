// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Dấu hiệu TsuScan (cú + tia quét) nền trong suốt, tự chọn bản theo độ sáng giao diện.
///
/// Ảnh SINH bởi `tools/brand/build_brand.py` từ `assets/brand/source/original/logo-tsuscan.png` (1x/2x/3x);
/// bản `-light` đổi lõi trắng của tia quét sang navy để đọc được trên nền Sáng (BRAND_ASSETS.md mục 15.4).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.semanticLabel});

  final double size;

  /// Nhãn cho trình đọc màn hình; `null` ⇒ ảnh trang trí (đã có chữ tên app bên cạnh).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      isDark ? 'assets/brand/tsuscan-mark.png' : 'assets/brand/tsuscan-mark-light.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
