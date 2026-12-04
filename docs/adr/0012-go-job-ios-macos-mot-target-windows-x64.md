# ADR-0012: Gỡ job CI iOS/macOS, bản Windows chỉ một target x64

- **Trạng thái**: ĐÃ CHẤP NHẬN
- **Ngày**: 04/12/2026
- **Người quyết định**: agent-scan, theo quyết định chủ dự án đã chốt ở bộ quy ước (ADR-0009 mục 2.2.1 + 2.4, phiếu
  `20261202-UT1`, `20261203-KN5R-tsuscan`)
- **Liên quan**: `.github/workflows/app-platforms.yml`, `docs/ARCHITECTURE.md` mục 7, `AGENTS.md` B.4

## 1. Bối cảnh

Quyết định NN1 (02/12/2026) giữ job dựng iOS + macOS không ký (`LANGUAGE_SELECTION.md` 5.3 điểm 4). Từ bộ quy ước
`v12.0.0` (ADR-0009 bộ quy ước, thứ tự nền tảng tuyệt đối) Linux/macOS/iOS DỪNG NGAY: không dựng, không job `macos-*`
(cổng 5g `check-standards.sh` TRƯỢT). Phiếu KN5R (`v13.10.0`): bản Windows chỉ phát hành `x64`, ARM64 chỉ khi ngoại lệ
(a) driver, (b) thành phần nạp vào tiến trình ARM64 gốc, (c) tải nặng có số đo.

## 2. Quyết định

1. Gỡ job `apple` (iOS + macOS không ký) khỏi `app-platforms.yml`; workflow còn job `windows` (x64). Mã `apps/app/ios`,
   `apps/app/macos` giữ nguyên (không dựng, không sửa) tới khi chủ dự án ấn định lịch GĐ3.
2. Bản Windows: một target `x64`. Tsu Scan không thuộc ngoại lệ ARM64 nào (không driver, không nạp vào tiến trình khác,
   OCR chạy được qua Prism trên Windows 11 ARM) ⇒ không có job ARM64, không cần dòng "Ngoại lệ ARM64".
3. Job Linux trong `ci.yml` (`App Flutter (Linux, Web, Android)`) là khung kiểm thử tích hợp trên runner Linux (chạy thật
   app, kiểm `vault.db` đã mã hoá), không đóng gói/phát hành bản Linux ⇒ giữ.

## 3. Khôi phục khi tới GĐ3

```bash
git show de7db78:.github/workflows/app-platforms.yml   # bản còn job apple (macos-15, flutter build ios/macos)
```

Chép lại khối `apple:` vào `app-platforms.yml`, ghim lại SHA action và phiên bản Xcode/runner hiện hành.

## 4. Hệ quả

- Tiết kiệm phút runner macOS (job hay chờ runner, P7b ghi "GitHub hết sức chứa").
- Lỗi biên dịch riêng iOS/macOS không còn bị bắt sớm; chấp nhận vì nền tảng đã dừng - phát hiện lại khi khôi phục job.
