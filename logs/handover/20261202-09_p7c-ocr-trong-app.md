# PHIẾU 09 - P7c OCR trong app: mốc 1 (lõi Rust + cầu) xong, còn mốc 2 (Dart) + mốc 3 (rà soát, PR)

- **Từ**: agent-scan (phiên 02/12/2026, dừng ở ngưỡng ngữ cảnh) - **Đến**: phiên agent-scan kế tiếp
- **Nhánh**: `feat/p7c-ocr` (từ `main` sau #17) - **Trạng thái**: ĐÓNG (04/12/2026)
- **Quyết định**: `docs/adr/0011-ocr-trong-app-tai-mo-hinh-theo-manifest.md` (đọc trước, đủ bối cảnh)

## 1. Đã xong (mốc 1 - Rust)

- `crates/tsuscan-ml/src/smart/` - `classify` (CCCD/CMND, hộ chiếu, GPLX, hóa đơn, hợp đồng, danh thiếp; chữ bỏ dấu),
  `suggest_title` → `TitleHint{subject, date ISO}`, `vcard` (danh thiếp → vCard 3.0, thoát + gấp 75 octet). 15 test.
- `ModelStore::install_from(id, tệp_tạm, minisig)` (kiểm trước, sai ⇒ xóa; đúng ⇒ đổi tên nguyên tử) + `remove`; test.
- `crates/tsuscan-ffi/src/api/ocr.rs`: `ocr_models`, `ocr_ready`, `ocr_install_model`, `ocr_remove_models`,
  `OcrEngineHandle::load` (opaque), `OcrBlob` v1 (đọc không tin cậy), `smart_info(text, hint)`, `business_card_vcard`;
  `ApiErrorKind::{ModelMissing, ModelIntegrity}`. `LibraryHandle::{ocr_page, page_ocr, set_page_text}` trong
  `library.rs` (không giữ khóa kho khi suy luận; ảnh đổi giữa chừng ⇒ `NotFound`). `tsuscan-ml` vào deps của ffi.
- Đích fuzz `fuzz/fuzz_targets/smart_text.rs`.

## 2. Còn lại - mốc 2 (Dart, `apps/app`)

1. `scripts/gen-bridge.sh` (sinh lại cầu), `dart format -l 120`. Đo `.so` arm64 (ghi vào PR; kỳ vọng ~18 MB, APK < 40 MB).
2. `library_repository.dart` + `memory_library.dart` (web: OCR chưa có - trả `ModelMissing`/ẩn nút) thêm 3 hàm OCR.
3. Dịch vụ tải mô hình (`services/model_download.dart`): `dart:io HttpClient`, `followRedirects=false` tự theo chuyển
   hướng CHỈ HTTPS (≤ 5), dừng khi vượt `size`, ghi `<models_dir>/.<id>.part`, hủy được, tiến độ; xong gọi
   `ocrInstallModel`. `models_dir` = `getApplicationSupportDirectory()/models`. Không gửi header định danh.
4. Android: thêm `<uses-permission android:name="android.permission.INTERNET"/>` vào `main/AndroidManifest.xml`; sửa
   bước CI "Quyền Android tối thiểu" (đang chỉ cho `CAMERA`) + ghi lý do.
5. Cài đặt › "Nhận dạng chữ (OCR)": trạng thái, dung lượng 47 MB, Tải / Hủy / Xóa mô hình, giấy phép + nguồn từng mô hình.
6. Trang tài liệu: nút "Nhận dạng chữ" (trang/cả tài liệu, hàng đợi nền, hủy được, ưu tiên trang đang xem); tab/ngăn
   "Chữ": xem, sửa (`setPageText`), chép, chia sẻ; chưa có mô hình ⇒ dẫn tới màn tải. Tùy chọn "Tự nhận dạng sau khi quét".
7. Sau OCR trang 1 của tài liệu tên mặc định: `smartInfo(text, hint: chế độ quét)` ⇒ gợi ý tên (SnackBar "Đổi tên thành
   …" - KHÔNG tự đổi im lặng), chip loại giấy tờ. Tên loại dịch vi/en trong `.arb`.
8. Danh thiếp: nút "Lưu vào danh bạ" ⇒ `businessCardVcard` ⇒ tệp `.vcf` tạm + chia sẻ hệ thống (không xin quyền danh bạ).
9. i18n vi/en cho mọi chuỗi + `ApiErrorKind.modelMissing/modelIntegrity`. Test widget: màn mô hình, tab Chữ sửa/lưu,
   gợi ý tên, vCard (repo giả).

## 3. Mốc 3 - đóng Phase

- Phiếu rà soát `docs/security-reviews/20261202-p7c-ocr.md` (mẫu `.standards/docs/templates/SECURITY_REVIEW.md`): tải mô
  hình (chuỗi tin cậy manifest → sha256 → đổi tên nguyên tử), quyền INTERNET, blob OCR không tin cậy, vCard chèn thuộc
  tính, gợi ý tên lộ dữ liệu (chỉ trên máy). Cập nhật `docs/THREAT_MODEL.md` (tài sản: mô hình; mối đe dọa: mô hình bị
  thay/độc, tải qua mạng).
- `cargo test --workspace`, clippy `-D warnings`, `flutter analyze --fatal-infos`, `flutter test`, CI xanh ⇒ PR, merge.
- Chạy thật trên máy Android (nếu adb thấy máy): tải mô hình, OCR trang, sửa chữ, gợi ý tên CCCD giả, danh thiếp → danh bạ.
- PLAN P7c `[x]`, STATE, AKB.

## 4. Kết quả (04/12/2026, agent-scan)

Mốc 2 + 3 xong trên cùng nhánh: mục 2.1-2.9 đã làm (xem `logs/STATE.md` dòng 04/12/2026). Khác phiếu: tải mô hình nằm trong
`RustOcrBackend.downloadRequired()` (luồng, hủy = hủy đăng ký) thay vì gọi riêng; hàng đợi `OcrQueue` gắn ở `AppScope`
nên rời màn tài liệu vẫn chạy. Chạy thật trên máy: chưa (adb trống) - gộp vào việc 👤 P7a/P7b/P7c trong STATE.
