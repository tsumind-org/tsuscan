# PHIẾU BÀN GIAO - Chuẩn hoá màu biểu tượng thanh điều hướng + màu chủ đạo xanh dương cho TsuScan

- **Mã phiếu**: BG-0008
- **Từ**: phiên agent-scan 13/12/2026 (theo yêu cầu chủ dự án) - **Đến**: phiên agent-scan kế tiếp
- **Thời điểm**: 22:50 13/12/2026
- **Trạng thái**: HOÀN THÀNH
- **Liên quan**: XD-0061 (bộ quy ước: cấp lại màu + cổng tương phản biểu tượng + thứ tự chế độ giao diện)

## 1. Yêu cầu của chủ dự án (13/12/2026)

1. Ở chế độ **Sáng** trên điện thoại, thanh điều hướng dưới "Tài liệu / Quét / Tìm kiếm / Cài đặt" vẽ biểu tượng tab đang chọn màu **trắng**
   trên viên chỉ báo nhạt ⇒ người dùng khó nhận ra tab đang chọn. Biểu tượng phải có màu tương phản với nền chứa nó ở mọi trạng thái.
2. Đổi màu chủ đạo TsuScan thành **xanh dương trẻ trung, hiện đại, năng động** (hiện là xanh thép `#506C7A` / tối `#8CAAB9`).

## 2. Nguyên nhân đã khoanh (đọc mã 13/12/2026)

- `apps/app/lib/src/ui/theme/app_theme.dart` ~dòng 189: `NavigationBarThemeData` chỉ đặt `backgroundColor: p.bgSurface`,
  `indicatorColor: p.bgHover`, KHÔNG đặt `iconTheme`/`labelTextStyle` ⇒ Material 3 lấy mặc định `onSecondaryContainer` của `ColorScheme`
  tự dựng (ra trắng) cho biểu tượng đang chọn, đặt trên viên `bgHover` `#E6EAF0` ⇒ gần như mất hình.
- Đây là vi phạm quy tắc đã có: `.standards/docs/DESIGN_SYSTEM.md` mục "Biểu tượng trên nền trạng thái (từ v4.1.0)" - ngưỡng 3:1 của
  `icon-nav` đo trên nền thật ở MỌI trạng thái; biểu tượng đang chọn dùng `on-primary` trên viên `primary`, HOẶC `primary` trên viên
  `bg-subtle`/`primary` 12-16% độ phủ; Flutter `NavigationBar` đặt **cả** `indicatorColor` và `iconTheme` theo `WidgetState.selected`.
- Màu chủ đạo KHÔNG nằm trong repo: `tokens.g.dart` sinh từ `.standards/tokens/products/scan.json` (bộ quy ước, chỉ đọc). Màu xanh thép
  là kết quả phân vùng màu toàn hệ (ADR-0016 bộ quy ước, bổ sung 08/12/2026: vùng xanh đậm đã có TsuMIND 249, TsuDEV 233, TsuCwico 212;
  chủ dự án chọn mẫu A). Đổi sang xanh dương tươi ⇒ **phiên điều phối cấp lại** trong `products/scan.json` (phiếu XD-0061).

## 3. Việc cần làm

- [ ] **Làm ngay (không chờ ai)**: `navigationBarTheme` + `navigationRailTheme` đặt `iconTheme` và `labelTextStyle` theo
  `WidgetState.selected` (đang chọn: `primary` trên viên `bg-subtle`/`primary` 12-16% - HOẶC `on-primary` trên viên `primary`; chưa chọn:
  `icon-nav`), cả Sáng/Tối. Rà mọi chỗ khác có trạng thái chọn: `TabBar`, `ChoiceChip`/`FilterChip`, `SegmentedButton` (Sáng/Tối/Hệ thống),
  `ListTile` chọn, menu ngữ cảnh.
- [ ] Test widget: đo tương phản biểu tượng đang chọn / chưa chọn với nền viên chỉ báo và nền thanh >= 3:1, cả `ThemeMode.light` và `dark`
  (dùng `computeLuminance()`), để lỗi không quay lại.
- [ ] Sau khi XD-0061 cấp màu mới và bộ quy ước phát hành: `scripts/sync-standards.sh` → sinh lại `tokens.g.dart` (`tool/gen_tokens.dart`)
  → kiểm `on-primary` trên `primary` >= 4.5:1, `icon-nav` >= 3:1, hiển thị lại ảnh chụp Sáng/Tối khổ 360/768/1280.
- [ ] Đồng bộ màu ra ngoài app: `apps/site` (website `scan.tsumind.com`, `tokens.css`/`products.css` từ bộ quy ước), `assets/brand/brand.json`
  nếu đổi seed, ảnh chụp màn hình trên website (nếu có). Đổi màu website ⇒ phiếu `WEB` cho website chính.
- [ ] Thử trên Galaxy M32 (Sáng + Tối): adb Windows `C:\Users\tsumind\tools\platform-tools\adb.exe` (xem LES-20261213-2213-eb16).

## 4. Tiêu chí nghiệm thu

- Ở chế độ Sáng và Tối, tab đang chọn của thanh điều hướng nhận ra ngay; tương phản biểu tượng với nền viên chỉ báo >= 3:1 (test tự động).
- Màu chủ đạo là xanh dương tươi do bộ quy ước cấp (không tự sửa `.standards/`, không ghi đè màu trong app để lách token).
- `flutter analyze` sạch, `flutter test` đạt, `check-standards.sh` đạt, CI xanh.

## 5. Bài học rút ra

- Quy tắc tương phản biểu tượng đã có từ v4.1.0 nhưng không có cổng tự động ⇒ app vẫn lọt lỗi đã được mô tả trong chính quy tắc. Đề xuất
  cổng ở XD-0061.

## 6. Kết quả (phiên nhận điền)

- **Đã làm**: `navigationBarTheme`/`navigationRailTheme`/`chipTheme` đặt màu theo trạng thái chọn; `test/nav_contrast_test.dart`
  (Sáng + Tối, đỏ khi bỏ bản sửa); đồng bộ bộ quy ước `v13.90.0` (XD-0061 cấp màu `xanh-tuoi`), sinh lại `tokens.g.dart`; cổng
  `check-giao-dien-app.py` vào CI. Bộ chọn Sáng / Tối / Hệ thống đã đúng sẵn.
- **Galaxy M32** (14/12): Sáng + Tối thanh điều hướng, chip, màn camera chế độ Sáng ĐẠT (APK thử từ `main`, đã gỡ). Phiếu WEB-0036 đã gửi.
- **PR**: #75, #76
- **Ngày**: 14/12/2026
