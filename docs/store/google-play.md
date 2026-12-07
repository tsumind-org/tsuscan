# Google Play Console - hồ sơ TsuScan

> Nguồn giá trị: [`IDENTITY.md`](IDENTITY.md). Quy trình: `.standards/docs/STORE_SUBMISSION.md` mục 2 + 4.1 + **4.1.1**.
> **KHÔNG** gửi bản, tạo ứng dụng hay sửa bất kỳ trường nào trên Play Console **trước 26/12/2026** (phiếu `DP-0010.tsuscan`).
> Việc Play nằm ở Phase `⏰ Play Console` trong `docs/PLAN.md`; chỉ mở khi đã có AAB ký bằng khoá phát hành (P12).
> Cột "Ngày đối chiếu chính sách" để trống cho tới phiên nộp: phiên đó đọc trang trợ giúp chính thức của Google cho từng mục và ghi ngày.

## Lần nộp đầu - ứng dụng mới `com.tsumind.tsuscan`

App chưa từng có trên Play ⇒ không có hồ sơ cũ phải sửa. Tài khoản Play cá nhân ⇒ thử nghiệm kín (số người thử/số ngày theo quy định
hiện hành, đo lại trong phiên nộp) trước khi xin phát hành chính thức; danh sách người thử là việc 👤.

| Trang / modal | Tên trường (đúng chữ trên trang) | Giá trị | Nguồn (IDENTITY.md / tệp mã / URL) | Giới hạn | Ngày đối chiếu chính sách |
| --- | --- | --- | --- | --- | --- |
| Tạo ứng dụng | Tên ứng dụng | TsuScan | IDENTITY 1 | 30 | |
| Tạo ứng dụng | Ngôn ngữ mặc định | Tiếng Việt – vi | bộ quy ước ADR-0021 | | |
| Tạo ứng dụng | Ứng dụng hay trò chơi / Miễn phí hay có phí | Ứng dụng / Miễn phí | IDENTITY 1 | | |
| Tạo ứng dụng | Cam kết (chính sách nhà phát triển, luật xuất khẩu Hoa Kỳ) | ✓ - tuyên bố pháp lý ⇒ 👤 xác nhận (mục 2 bước 5) | | | |
| Bản phát hành đầu | Tên gói (từ AAB) | `com.tsumind.tsuscan` | `apps/app/android/app/build.gradle.kts` | không đổi được | |
| Nội dung ứng dụng | Chính sách quyền riêng tư | `https://scan.tsumind.com/privacy/` | IDENTITY 1 (trang làm ở P11) | | |
| Nội dung ứng dụng | Quyền truy cập ứng dụng | Mọi chức năng dùng được không cần quyền truy cập đặc biệt (không đăng nhập); khoá app PIN/sinh trắc do người dùng tự bật | IDENTITY 1 | | |
| Nội dung ứng dụng | Quảng cáo | Không chứa quảng cáo | IDENTITY 3 | | |
| Nội dung ứng dụng | Xếp hạng nội dung (IARC) | Tiện ích/Năng suất; không bạo lực, không nội dung người dùng chia sẻ, không mua hàng; email `contact@tsumind.com` | IDENTITY 1 | | |
| Nội dung ứng dụng | Đối tượng mục tiêu | 18 tuổi trở lên (app xử lý giấy tờ tuỳ thân, hợp đồng) | dữ liệu D3 (AGENTS.md B.1) | | |
| Nội dung ứng dụng | An toàn dữ liệu - thu thập hoặc chia sẻ loại dữ liệu bắt buộc nào không | **Không** (mọi loại): ảnh, chữ OCR, tài liệu không rời máy; mạng chỉ tải mô hình OCR, yêu cầu không mang dữ liệu người dùng | IDENTITY 3; `network-egress.json`; manifest gộp bản release (`processReleaseMainManifest`) | | |
| Nội dung ứng dụng | An toàn dữ liệu - tạo tài khoản / URL xoá tài khoản | Ứng dụng không cho tạo tài khoản ⇒ không URL | IDENTITY 1 "Xoá tài khoản / dữ liệu" | | |
| Nội dung ứng dụng | Mã nhận dạng quảng cáo | Không | IDENTITY 3 | | |
| Nội dung ứng dụng | Ứng dụng chính phủ / Tính năng tài chính / Sức khoẻ | Không / Không / Không | | | |
| Cài đặt cửa hàng | Danh mục | Ứng dụng › Năng suất | IDENTITY 1 | | |
| Cài đặt cửa hàng | Email / Trang web / Điện thoại | `contact@tsumind.com` / `https://scan.tsumind.com` / để trống | IDENTITY 1 | | |
| Trang thông tin chính | Tên / Mô tả ngắn / Mô tả đầy đủ (chỉ vi) | TsuScan / IDENTITY 2 (75/80) / IDENTITY 2 | IDENTITY 2; ADR-0021 | 30 / 80 / 4000 | |
| Trang thông tin chính | Biểu tượng / Ảnh đầu trang / Ảnh điện thoại | `assets/store/play-icon-512.png` / `play-feature-1024x500.png` / `play-phone-vi-*.png` (sinh ở P12, chụp máy Android thật) | `assets/store/` | 512 / 1024x500 / 1080x1920 | |
| Trang thông tin chính | Khai thành phần do AI tạo | Không gắn nhãn | STORE_SUBMISSION 0.1 | | |

## Việc phải xong trước phiên nộp

- [ ] Website `scan.tsumind.com` + trang `/privacy/` đã lên (P11).
- [ ] Mô hình OCR chuyển từ `huggingface.co` lên GitHub Releases của repo, `network-egress.json` bỏ `huggingface.co` (AGENTS.md B.4).
- [ ] App chỉ tiếng Việt (HD-0018).
- [ ] AAB ký khoá phát hành (P12), manifest gộp bản release đối chiếu lại bảng quyền ở IDENTITY 3.
- [ ] Ảnh cửa hàng trong `assets/store/`.
