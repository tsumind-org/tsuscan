# IDENTITY - TsuScan trên cửa hàng (nguồn sự thật cho mọi kênh)

> Soạn 08/12/2026 (phiếu `DP-0010.tsuscan`, `STORE_SUBMISSION.md` mục 1.1) TỪ MÃ NGUỒN, không bịa. Mỗi dòng ghi nguồn.
> Đổi hành vi app (quyền, dữ liệu, mạng) ⇒ sửa tệp này + `google-play.md` CÙNG PR. Chưa phát hành bản nào trên cửa hàng.

## 1. Định danh

| Trường | Giá trị | Nguồn |
| --- | --- | --- |
| Tên sản phẩm | **TsuScan** (7 ký tự) | `AndroidManifest.xml` `android:label`; phiếu HD-0007 |
| Package / mã app | `com.tsumind.tsuscan` - không bao giờ đổi sau lần nộp đầu | `apps/app/android/app/build.gradle.kts` `applicationId` |
| Nhà phát triển | TsuMIND (tài khoản Play cá nhân dùng chung của hệ) | `STORE_SUBMISSION.md` 4.1 |
| Danh mục | Ứng dụng › **Năng suất** (Productivity) | bản chất app: quét và quản lý tài liệu |
| Website | `https://scan.tsumind.com` (dựng ở P11) | `docs/ARCHITECTURE.md` mục 8; `network-egress.json` `allow_open_in_browser` |
| Email liên hệ | `contact@tsumind.com` (hộp thư chung của hệ) | `STORE_SUBMISSION.md` 1.1 |
| Chính sách quyền riêng tư | `https://scan.tsumind.com/privacy/` (trang `/privacy` làm ở P11, trước lần nộp đầu) | phiếu NB1R; `docs/PLAN.md` P11 |
| Xoá tài khoản / dữ liệu | **Không có tài khoản** ⇒ không URL xoá tài khoản. Dữ liệu chỉ ở thiết bị, xoá bằng gỡ app (kho mã hoá nằm trong thư mục riêng của app) | ADR-0013; bộ quy ước ADR-0008 |
| Giấy phép | AGPL-3.0-only, mã nguồn `https://github.com/tsumind-org/tsuscan` | ADR-0004; `NOTICE` |
| Ngôn ngữ | App: tiếng Việt (EN gỡ ở lần phát hành kế - phiếu HD-0018). Trang cửa hàng: CHỈ tiếng Việt | `apps/app/lib/l10n/`; bộ quy ước ADR-0021 |
| Icon | `assets/brand/` (sinh bằng `tools/brand/build_brand.py`); ảnh cửa hàng 512/1024x500 sinh ở P12 vào `assets/store/` | `BRAND_ASSETS.md` |
| Thanh toán | Không bán gì (đã gỡ Pro, ADR-0030). Nút Ủng hộ chỉ ở bản GitHub, mở `tsumind.com/ung-ho` qua modal xác nhận; bản `play` KHÔNG có nút | mã `apps/app/lib` không có `in_app_purchase` |

## 2. Câu chữ

**Mô tả ngắn** (≤ 80 ký tự):

- vi: `Quét giấy tờ, nhận dạng chữ tiếng Việt ngay trên máy, dữ liệu được mã hóa.` (75/80)

**Mô tả đầy đủ** (≤ 4000 ký tự) - vi (bản nháp, rà lại theo tính năng thật của bản gửi):

```text
TsuScan biến điện thoại thành máy quét tài liệu. Mọi xử lý - nắn ảnh, lọc màu, nhận dạng chữ - chạy ngay trên thiết bị. Ảnh và chữ của bạn không bao giờ rời máy: không tài khoản, không máy chủ, không quảng cáo.

QUÉT GỌN TRONG VÀI GIÂY
• Dò mép giấy, nắn phối cảnh, chỉnh góc bằng tay có kính lúp.
• Bộ lọc Tự động, Màu, Xám, Đen trắng, Khử bóng; chế độ Bảng trắng.
• Chụp nhiều trang liên tục, nhập ảnh có sẵn.

NHẬN DẠNG CHỮ TIẾNG VIỆT TRÊN MÁY
• Đọc chữ tiếng Việt có dấu, chép và sửa chữ, tìm kiếm không dấu trên mọi tài liệu.
• Tự đặt tên theo ngày và loại giấy tờ; danh thiếp thành danh bạ (vCard).
• Mô hình nhận dạng tải một lần khi bạn bấm Tải; sau đó chạy hoàn toàn không cần mạng.

SỬA, KÝ, CHE THÔNG TIN
• Sắp xếp, xoay, xoá trang; chữ ký tay lưu sẵn đã mã hóa.
• Che thông tin xoá hẳn điểm ảnh và chữ nhận dạng bên dưới.
• Xuất PDF tìm kiếm được, PDF đặt mật khẩu.

GIẤY TỜ LÀ CHUYỆN RIÊNG
• Toàn bộ kho tài liệu được mã hóa trên máy; khóa ứng dụng bằng mã PIN hoặc sinh trắc.
• Sao lưu tệp .tsubak đã mã hóa do bạn tự giữ, nhập lại trên máy khác.
• Không thu thập dữ liệu, không công cụ phân tích hành vi.
• Mã nguồn mở AGPL-3.0: ai cũng kiểm được cách mã hóa.
```

## 3. Dữ liệu và quyền (nguồn cho tờ khai An toàn dữ liệu)

| Mục | Giá trị | Nguồn |
| --- | --- | --- |
| Dữ liệu người dùng rời thiết bị | **Không**. Mạng chỉ dùng để tải mô hình OCR khi người dùng bấm Tải (E2) - yêu cầu tải không chứa dữ liệu người dùng | `network-egress.json`; `models/manifest.toml`; ADR-0011, ADR-0013 |
| Quyền Android | `CAMERA` (hỏi khi mở màn Quét), `USE_BIOMETRIC`, `INTERNET` (chỉ tải mô hình); đã gỡ `RECORD_AUDIO`, đọc/ghi bộ nhớ ngoài, `ACCESS_NETWORK_STATE` | `apps/app/android/app/src/main/AndroidManifest.xml` |
| SDK bên thứ ba có mạng | Không (không quảng cáo, không phân tích, không báo lỗi qua mạng) | `pubspec.yaml`; `network-egress.json` `exceptions: []` |
| Mã nhận dạng quảng cáo | Không | manifest không có `AD_ID` |
| Nguồn tải mô hình | Hiện `huggingface.co`; trước lần nộp đầu chuyển lên GitHub Releases của repo (AGENTS.md B.4) | `models/manifest.toml` |
