# ADR-0011: OCR trong app - tract trong `tsuscan_ffi`, mô hình tải theo manifest, tầng thông minh chỉ trên chữ

- **Trạng thái**: ĐÃ CHẤP NHẬN
- **Ngày**: 02/12/2026
- **Người quyết định**: agent-scan (chủ dự án ủy quyền chọn giải pháp an toàn tối ưu, 19/11/2026)
- **Liên quan**: P7c `docs/PLAN.md`, ADR-0002, ADR-0007, ADR-0010, `crates/tsuscan-ffi/src/api/ocr.rs`,
  `crates/tsuscan-ml/src/smart`, `docs/THREAT_MODEL.md`, phiếu rà soát `docs/security-reviews/20261202-p7c-ocr.md`

## 1. Bối cảnh

P2 làm xong OCR trong `tsuscan-ml` (PP-OCRv5 det + AsterNet, CER 0,51%) nhưng app chưa dùng: `tsuscan_ffi` cố ý không
phụ thuộc tract để giữ `.so` nhỏ (3,9 MB arm64). P7c đưa OCR vào app + đặt tên thông minh, nhận diện giấy tờ, danh
thiếp → vCard. Cần chốt: đóng gói engine, cách có tệp mô hình (~47 MB cho det + rec), định dạng lưu vị trí dòng, và
chỗ đặt logic "thông minh".

## 2. Quyết định

1. **tract vào thẳng `tsuscan_ffi`** (`.so` arm64 ~18 MB, đo 19/11/2026). Phương án `.so` thứ hai nạp động chỉ để
   tách tract bị loại: hai cầu FRB, hai bản cargokit, rắc rối ký/đóng gói mỗi nền tảng, đổi lại ~14 MB trong khi APK
   vẫn dưới ngân sách 40 MB/ABI. Giữ `tsuscan-doc` ngoài cầu (P3 xuất PDF dùng ở bước sau).
2. **Mô hình không nằm trong gói cài; tải khi người dùng bật** (Cài đặt › Nhận dạng chữ, hoặc lần đầu bấm "Nhận dạng
   chữ"), hiện dung lượng trước khi tải. URL, sha256, kích thước lấy từ **manifest nhúng lúc build**
   (`models/manifest.toml` - mỏ neo tin cậy). Dart chỉ tải byte (HTTPS, chỉ theo chuyển hướng HTTPS, dừng khi vượt
   kích thước manifest) vào tệp tạm cùng thư mục; Rust `ModelStore::install_from` kiểm kích thước + sha256 (+ chữ ký
   minisign khi `[signing] public_key` có giá trị, P12) rồi mới đổi tên nguyên tử vào chỗ; tệp sai bị xóa. Mỗi lần nạp
   engine kiểm lại toàn bộ. Bản desktop/CLI dùng cùng cơ chế.
3. **Quyền `INTERNET` (Android)** thêm ở P7c - chỉ dùng tải mô hình ở bước này; mọi lần tải do người dùng chủ động.
   Không gửi ảnh, chữ, siêu dữ liệu tài liệu hay định danh thiết bị (ADR-0002; `PRODUCT_POLICY.md` mục 7 N2). Đồng bộ
   TsuLink (Phase SYN1) cũng cần quyền này.
4. **Vị trí dòng OCR** lưu trong cột `pages.ocr_blob` (CSDL SQLite3MC đã mã hóa) dạng JSON
   `{"v":1,"engine":"ppocrv5-mobile-det+asternet-vi","lines":[{"t","q":[8 số 0..1],"c"}]}` - có phiên bản + tên engine
   (`LANGUAGE_SELECTION.md` 5.2 điểm 6); tọa độ chuẩn hóa. Bộ đọc coi blob là dữ liệu không tin cậy (sẽ đến từ máy khác
   khi đồng bộ): ≤ 4 MiB, ≤ 5 000 dòng, `deny_unknown_fields`, mọi số hữu hạn trong 0..1; hỏng ⇒ coi như không có vị
   trí (chữ vẫn còn). Sửa chữ tay, xoay, che ⇒ bỏ blob (vị trí không còn khớp); che vẫn xóa cả chữ (P7b).
5. **Suy luận không giữ khóa kho**: đọc ảnh → nhả khóa → OCR (vài giây) → khóa lại, ảnh trang đã đổi ⇒ bỏ kết quả.
6. **Tầng thông minh chỉ trên chữ, luật có trọng số, không mô hình** (`tsuscan-ml::smart`): nhận diện CCCD/CMND, hộ
   chiếu, GPLX, hóa đơn, hợp đồng, danh thiếp trên chữ đã bỏ dấu (OCR hay sai dấu); ngưỡng bảo thủ (không chắc ⇒ Không
   rõ). Gợi ý tên trả về **chủ thể + ngày ISO**, app ghép với tên loại đã dịch (vi/en). Chế độ quét người dùng chọn
   (Danh thiếp, CCCD) thắng kết quả đoán. Danh thiếp → **vCard 3.0** (danh bạ Android/iOS/Outlook nhập tốt nhất),
   thoát `\ , ; xuống dòng`, bỏ ký tự điều khiển, gấp dòng 75 octet ⇒ chữ OCR không chèn được thuộc tính/thẻ mới.
   Đầu vào cắt ở 20 000 ký tự; đích fuzz `fuzz/fuzz_targets/smart_text.rs`.

## 3. Hệ quả

- App nặng thêm ~14 MB/ABI; người không dùng OCR không tốn thêm 47 MB mô hình.
- Lần đầu dùng OCR cần mạng một lần; sau đó ngoại tuyến hoàn toàn.
- Đổi mô hình OCR ⇒ đổi `OCR_ENGINE_NAME` + manifest; blob cũ vẫn đọc được (cùng `v`), app có thể chạy lại OCR.
- Hóa đơn điện tử có mã QR/XML chuẩn (Thông tư 78) ⇒ trích xuất trường chi tiết để sau; P7c chỉ nhận diện + đặt tên.
