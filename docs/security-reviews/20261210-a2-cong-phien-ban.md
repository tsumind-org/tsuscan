# PHIẾU RÀ SOÁT BẢO MẬT - A2 cổng phiên bản + cập nhật một chạm Android

- **PR / nhánh**: Phase A2 (`feat/a2-cau-frb` và các PR A2 trước)
- **Người thực hiện**: agent-scan - **Người rà soát**: agent-scan (tự rà theo mẫu); rà độc lập khi gộp PR (làn C)
- **Ngày**: 10/12/2026
- **Quyết định liên quan**: ADR-0016, ADR-0008 bộ quy ước (E1 bản kê, E2 tải gói đã ký), `APP_INTEGRITY.md`

## 1. Thay đổi này đụng vào đâu

- [ ] Xác thực hoặc quản lý phiên
- [x] Phân quyền: quyền Android `REQUEST_INSTALL_PACKAGES` (chỉ flavor `github`)
- [x] Tải tệp: APK cập nhật về `cache/update`
- [ ] Truy vấn cơ sở dữ liệu có dữ liệu do người dùng nhập
- [ ] Hiển thị nội dung do người dùng tạo ra HTML
- [x] Gọi ra dịch vụ ngoài: bản kê ở tsumind.com, Release ở GitHub, In-App Updates (flavor `play`)
- [x] Dữ liệu D3: không đọc/gửi; nhưng gói cài vào sẽ truy cập được kho ⇒ toàn vẹn gói là biên chính

## 2. Phân loại dữ liệu

| Dữ liệu chạm tới | Mức | Đã mã hóa khi truyền | Đã mã hóa khi lưu | Thời hạn lưu |
| --- | --- | --- | --- | --- |
| Header `X-Tsu-App` (sản phẩm/phiên bản/kênh/nền tảng) | D0 | HTTPS | Không lưu ở máy | - |
| Bản kê phiên bản đã đệm, mô tả gói, APK | D0 (toàn vẹn cao) | HTTPS + chữ ký | Không cần | Dọn sau khi cài/hủy/lỗi |

## 3. Đối chiếu OWASP

| Rủi ro | Có liên quan | Biện pháp đã áp dụng |
| --- | --- | --- |
| A01 Kiểm soát truy cập | Có | `InstallResultReceiver` `exported=false`, chỉ nhận đúng phiên đang mở |
| A02 Mật mã | Có | Ed25519 `verify_strict`, khoá ghim; SHA-256; TLS `aws-lc-rs` + X25519MLKEM768 |
| A03 Tiêm mã | Có | Không dựng lệnh/truy vấn từ bản kê; đường dẫn gói do lõi sinh, Kotlin kiểm thư mục cha |
| A05 Cấu hình sai | Có | CI so quyền manifest gộp của từng flavor; `allowBackup=false` |
| A07 Định danh | Không | Không tài khoản, không định danh máy |
| A10 SSRF | Có | URL tải là hằng số; chuyển hướng chỉ tới danh sách máy GitHub |

## 4. Ca tấn công đã cân nhắc

1. **Bản kê giả hoặc sửa**: chặn ở kiểm chữ ký - `chu_ky_sai_thi_bo`, `header_chu_ky_phai_dung_khuon`.
2. **Phát lại bản kê cũ**: chặn ở bản đệm + hạn - `ban_ke_cu_hon_dem_bi_bo`.
3. **APK bị tráo**: `b_sha256_sai_thi_dung_va_xoa_tep_tam`, `c_chu_ky_sai_thi_dung_truoc_khi_tai_goi`; Kotlin
   `chiNhanGoiCungTenMoiHonCungKhoa`.
4. **Hạ cấp**: `d_phien_ban_khong_moi_hon_thi_dung`, `f_mo_ta_goi_ban_cu_phat_lai_thi_dung`, `versionCode` ở Kotlin.
5. **App bị ký lại**: `banChinhThucVaBanKyLai`; modal ở `update_gate_test.dart`.
6. **URL lạ trong bản kê có chữ ký**: `url_cap_nhat_la_thi_dung_mac_dinh`, danh sách trắng ở `update_gate_test.dart`.
7. **Chuyển hướng intent qua kết quả cài**: chỉ mở `CONFIRM_INSTALL`, gỡ cờ cấp quyền URI - chưa có test tự động.

## 5. Kiểm tra bắt buộc

- [x] Đầu vào được kiểm tra bằng lược đồ tại biên hệ thống (bản kê, mô tả gói; fuzz).
- [x] Giới hạn kích thước (bản kê, chữ ký, mô tả, gói).
- [x] Không secret nào trong mã, log, thông báo lỗi (chỉ khoá công khai và vân tay).
- [x] Thông báo lỗi là mã ổn định `update.*`, không lộ chi tiết nội bộ.
- [ ] `gitleaks detect --redact` sạch (CI của PR).
- [x] Phụ thuộc mới: `com.google.android.play:app-update` (chỉ flavor `play`, mã đóng của Google), `junit` (chỉ test).
- Phần quyền/đầu ra HTML/giới hạn tần suất phía máy chủ: không áp dụng (không máy chủ).

## 6. Rủi ro còn lại

- `UpdateBridge`/`InstallResultReceiver` chưa chạy trên thiết bị thật ⇒ A4 (cài thật, thử "Cập nhật ngay" với `-beta.2`).
- Tự kiểm chứng thư không chống được kẻ sửa mã gói; chỉ cảnh báo bản phát tán lại.
- Flavor `play` chưa ghim vân tay (chưa có khoá Play App Signing) ⇒ không tự kiểm tới Phase Play Console.
- Phải khớp `--flavor play` với `--dart-define=TSUSCAN_CHANNEL=play`; `release.yml` (A3) đặt cả hai.

- Bản release bật R8 + thu gọn tài nguyên chưa chạy trên thiết bị (plugin giữ khoá CSDL, sinh trắc) ⇒ A4.
- Màn xác nhận cài và đường Android 8-9 chưa thử trên máy thật ⇒ A4.
- Tệp APK được đọc lại giữa lần băm và lần chép vào phiên cài: chỉ tiến trình cùng uid tráo được, Android kiểm chữ ký lại.
- Rà độc lập (Opus, 10/12/2026): đạt có điều kiện, không lỗi chặn gộp; đã sửa kẹt "Đang cài", cổng quyền CI xanh giả,
  Android 8-9, lệch kênh, `%2E%2E`.

## 7. Kết luận của người rà soát

- [ ] Đạt - được merge
- [x] Đạt có điều kiện
- [ ] Không đạt

Điều kiện: các mục ở mục 6 kiểm ở A4 trước bản phát hành ổn định.
