# PHIẾU RÀ SOÁT BẢO MẬT - P7b Chú thích + chữ ký + che thông tin

- **PR / nhánh**: `feat/p7b-annotate`
- **Người thực hiện**: agent-scan (phiên P7b) - **Người rà soát**: chủ dự án (khi duyệt PR)
- **Ngày**: 02/12/2026

## 1. Thay đổi này đụng vào đâu

- [ ] Xác thực hoặc quản lý phiên
- [x] Phân quyền hoặc kiểm tra quyền sở hữu đối tượng - *lớp chú thích buộc vào DK của tài liệu chứa trang; chữ ký buộc MK*
- [x] Tải tệp lên hoặc phục vụ tệp - *ảnh chữ ký (vẽ tay/ảnh chụp) và lớp làm phẳng đi qua `tsuscan_imaging::decode` có giới hạn*
- [x] Truy vấn cơ sở dữ liệu có dữ liệu do người dùng nhập - *tên chữ ký, lớp chú thích; mọi câu SQL tham số hóa*
- [ ] Hiển thị nội dung do người dùng tạo ra HTML - *văn bản chú thích vẽ bằng `TextPainter`, không HTML*
- [ ] Gọi ra dịch vụ ngoài
- [x] Xử lý dữ liệu cá nhân (D2) hoặc bí mật (D3) - *ảnh giấy tờ, chữ ký tay (D3 - dùng giả mạo được)*
- [x] Mật mã - *niêm phong lớp chú thích bằng DK, tệp chữ ký mã hóa luồng FK bọc MK, che xóa hẳn = xóa FK cũ*

## 2. Phân loại dữ liệu

| Dữ liệu | Mức | Ở đâu |
| --- | --- | --- |
| Ảnh chữ ký lưu sẵn | D3 | Tệp `.tsf` mã hóa luồng; FK bọc bằng MK ngữ cảnh `sk|<id>`; bảng `signatures` (CSDL SQLite3MC) |
| Lớp chú thích (nét, chữ, chữ ký nhúng PNG) | D3 | Cột `pages.annotations` = phong bì v1 `Record` niêm phong bằng DK, ngữ cảnh `an|<id trang>` |
| Ảnh trang sau che/làm phẳng | D3 | Như P4: tệp mới, FK mới; tệp cũ + dòng `files` cũ bị xóa |

## 3. Đối chiếu OWASP MASVS

- **MASVS-STORAGE-1/2**: lược đồ v3 chỉ THÊM (`ALTER TABLE pages ADD COLUMN annotations`, bảng `signatures`); v1/v2 bất
  biến; test nâng v1→v3 và v2→v3 giữ dữ liệu (`schema::tests`). Xóa trang/tài liệu xóa luôn lớp chú thích; xóa chữ ký để
  bia mộ (tên rỗng, FK = NULL) + xóa hẳn tệp.
- **MASVS-CRYPTO-1/2**: lớp chú thích không nằm "trần" trong CSDL mà niêm phong bằng DK (ngữ cảnh gắn id trang ⇒ không
  đem lớp trang A gắn sang trang B được). Chuyển trang giữa tài liệu (P7a) mở bằng DK nguồn rồi niêm phong lại bằng DK đích
  (cùng nguyên tắc với ảnh). Chữ ký không thuộc tài liệu nào ⇒ FK bọc bằng MK với ngữ cảnh riêng `sk|` (tách miền với
  `fk|` của tệp trang). Không thêm thuật toán/thư viện mật mã mới.
- **MASVS-CODE-4 (dữ liệu không tin cậy)**: lớp chú thích từ Dart (và sau này từ đồng bộ) được Rust đọc bằng serde
  `deny_unknown_fields`, kiểm phiên bản, số đối tượng ≤ 2 000, tổng điểm ≤ 200 000, tọa độ hữu hạn trong [-0,5; 1,5], độ
  dày/cỡ chữ dương có trần, chữ ≤ 2 000 ký tự, PNG nhúng ≤ 1 MiB và đúng chữ ký tệp PNG, cả lớp ≤ 4 MiB; ghi lại dạng
  chuẩn (bỏ trường lạ). Dart đọc lớp hỏng ⇒ lớp rỗng, không sập.
- **MASVS-PRIVACY**: không thêm quyền, không gọi mạng; chọn ảnh chữ ký qua `file_selector` sẵn có.

## 4. Ca tấn công / sai sót đã cân nhắc

| Ca | Xử lý |
| --- | --- |
| Che "giả" (chỉ phủ hình, dữ liệu cũ còn bên dưới) | Rust tô đặc điểm ảnh NGAY trên ảnh đã giải mã (nới 1 px chống sót viền), mã hóa lại JPEG, ghi tệp mới bằng FK mới; dòng `files` cũ (giữ FK cũ đã bọc) bị xóa trong cùng giao dịch, `secure_delete=ON`, tệp cũ bị xóa ⇒ bản mã cũ nếu còn trên đĩa (khôi phục tệp đã xóa, ổ SSD) cũng không giải mã được (crypto-shredding). Test `redact_blackens_pixels_and_drops_ocr` |
| Chữ OCR vẫn chứa nội dung vùng đã che (lộ qua tìm kiếm/xuất PDF lớp chữ) | Che xóa toàn bộ `ocr_text` + `ocr_blob` của trang và lập lại chỉ mục FTS; P7c chạy lại OCR trên ảnh đã che (chữ vùng che không thể còn). Chọn che thừa thay vì cắt chữ theo ước lượng vị trí |
| Ảnh thu nhỏ/bộ nhớ đệm hiển thị ảnh trước khi che | Ảnh thu nhỏ luôn giải mã lại từ kho (không đệm ra đĩa); khóa widget gồm `pageRevision` ⇒ tải lại sau che/làm phẳng |
| Người dùng che nhầm | Hộp xác nhận đỏ nói rõ không hoàn tác được; vùng chỉ áp dụng khi bấm "Che N vùng" |
| Lớp chú thích độc (JSON khổng lồ, số NaN, trường lạ, kiểu đối tượng lạ) làm treo/sập app | Kiểm tại biên Rust (mục 3); test `rejects_hostile_layers` |
| PNG chữ ký/lớp làm phẳng là bom giải nén | `tsuscan_imaging::decode` giới hạn điểm ảnh (P1); chữ ký co ≤ 1600 px, mã hóa lại PNG (bỏ siêu dữ liệu, cắt viền trong suốt) trước khi lưu |
| Lớp làm phẳng sai tỉ lệ làm méo trang | Từ chối khi lệch tỉ lệ > 2% (`flatten_page`) |
| Xóa chữ ký lưu sẵn làm đổi tài liệu đã ký | Chữ ký chèn vào trang được NHÚNG trong lớp chú thích (không tham chiếu id) |
| Kho bị làm đầy bởi chữ ký | Tối đa 50 chữ ký, mỗi PNG ≤ 8 MiB |
| Hiểu nhầm chữ ký hình là chữ ký số | Màn "Chữ ký của tôi" ghi rõ "chữ ký hình, không phải chữ ký số" |

## 5. Kiểm tra bắt buộc

- [x] Đầu vào được kiểm tra tại biên (lớp chú thích, vùng che: bội 4, ≤ 512 vùng, số hữu hạn; tên chữ ký qua `clean_name`).
- [x] Đầu ra được mã hóa đúng ngữ cảnh (không HTML).
- [ ] Quyền phía máy chủ - *không áp dụng*.
- [ ] Giới hạn tần suất - *không áp dụng*.
- [x] Giới hạn kích thước (mục 3, 4).
- [x] Không secret trong mã, log, thông báo lỗi.
- [x] Thông báo lỗi không lộ chi tiết nội bộ.
- [x] `gitleaks` chạy trong CI.
- [x] Phụ thuộc mới: chỉ `serde` (derive) cho `tsuscan-ffi` - đã có trong workspace (`tsuscan-ml`), cùng bản ghim; base64
  tự viết (~30 dòng, có test) thay vì thêm crate.

## 6. Rủi ro còn lại

- Che/làm phẳng mã hóa lại JPEG (q90) ⇒ mất chất lượng nhẹ mỗi lần; chấp nhận được.
- Ước lượng khung ô văn bản (chọn/tẩy) theo cỡ chữ trung bình, không đo chính xác - chỉ ảnh hưởng thao tác chọn.
- Bản web xem trước (kho bộ nhớ) không giải mã ảnh: che chỉ bỏ chữ OCR, chưa tô điểm ảnh - web chưa lưu dữ liệu tới P11
  (ADR-0010); P11 dùng lõi WASM nên che thật.
- Chữ ký lưu sẵn chưa đồng bộ (P9 định nghĩa bản ghi `signatures` theo HLC, bia mộ đã có sẵn).

## 7. Kết luận của người rà soát

- [ ] Đạt - được merge
- [ ] Đạt có điều kiện
- [ ] Không đạt - lý do:
