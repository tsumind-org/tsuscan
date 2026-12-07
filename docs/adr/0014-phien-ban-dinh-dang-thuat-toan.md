# ADR-0014: Bảng phiên bản định dạng → thuật toán, quy tắc thay thuật toán

- **Trạng thái**: ĐÃ CHẤP NHẬN (bổ sung ADR-0009, không thay thế)
- **Ngày**: 04/12/2026
- **Người quyết định**: agent-scan
- **Sửa đổi**: 05/12/2026 - bỏ hàng KEK mật khẩu/KEK khôi phục, thêm hàng `.tsubak` (ADR-0015)
- **Liên quan**: `.standards/docs/LANGUAGE_SELECTION.md` 5.2 điểm 6, ADR-0009, ADR-0010, ADR-0011, ADR-0013, `docs/THREAT_MODEL.md`

## 1. Bối cảnh

Bộ quy ước đòi định dạng tệp và giao thức mang số phiên bản + tên thuật toán để thay thuật toán mà không làm vỡ dữ liệu
cũ. Các định dạng của Tsu Scan đã có số phiên bản, nhưng không ghi tên thuật toán trong dữ liệu: số phiên bản ngầm xác
định thuật toán. Cần một nơi duy nhất ghi ánh xạ đó.

## 2. Quyết định

1. **Số phiên bản xác định trọn bộ thuật toán và tham số** theo bảng dưới. Không thêm trường "tên thuật toán" do dữ liệu
   tự khai vào định dạng v1: bên đọc tin trường đó là mở đường ép dùng thuật toán yếu.

| Định dạng | Dấu phiên bản | Thuật toán | Mã nguồn |
| --- | --- | --- | --- |
| CSDL kho | `PRAGMA cipher` = `chacha20`; lược đồ ở `user_version` | SQLite3MC ChaCha20-Poly1305, khóa 32 byte ngẫu nhiên | `tsuscan-vault/src/store` |
| Phong bì (bản ghi, khóa bọc) | `'T' 'S' 01`, loại `01`/`02` | XChaCha20-Poly1305, đệm ISO/IEC 7816-4 | `tsuscan-vault/src/envelope.rs` |
| Tệp trang (luồng) | `'T' 'S' 01`, loại `03` | XChaCha20-Poly1305 kiểu STREAM, khối 64 KiB, đệm Padmé | `tsuscan-vault/src/stream.rs` |
| Tệp sao lưu `.tsubak` (P8) | Khuôn `tsubak` v1 (tsulink `v0.12.0`); mô hình JSON `data/tsuscan.json` mang `"v":1` | Argon2id13 ≥ 3 lượt/64 MiB + `crypto_kdf` + XChaCha20-Poly1305 (khuôn chung, vector ở repo tsulink) | `tsuscan-vault/src/store/backup.rs` |
| Bộ kiểm PIN | `pin1$` | Argon2id 19 MiB, 2 lượt, muối 16 byte | `tsuscan-ffi/src/api/pin.rs` |
| Lớp chú thích | `"v":1` | JSON; niêm phong bằng phong bì v1 | `tsuscan-ffi/src/api/annotate.rs` |
| Blob OCR | `"v":1` + `engine` | JSON; niêm phong bằng phong bì v1 | `tsuscan-ffi/src/api/ocr.rs` |
| Manifest mô hình | `schema = 1` | SHA-256 từng tệp, manifest nhúng trong bản app | `tsuscan-ml/src/manifest.rs` |

2. **Đổi thuật toán hoặc tham số cố định** ⇒ số phiên bản mới, thêm hàng vào bảng, sinh lại `conformance/` cùng PR; bản
   cũ vẫn đọc được, ghi mới luôn dùng phiên bản mới nhất. Phiên bản lạ ⇒ từ chối, không đoán.
3. **Định dạng và giao thức MỚI** (từ P8) mang cả số phiên bản lẫn tên thuật toán. Bên đọc chỉ chấp nhận đúng cặp có
   trong bảng; tên thuật toán nằm trong phần được xác thực (AAD).
4. **Mật mã hậu lượng tử**: dữ liệu khi lưu chỉ dùng khóa đối xứng 256 bit, không cần đổi. Phần chịu ảnh hưởng là trao đổi
   khóa của kênh TsuLink (P9): MK đi qua kênh này, kẻ thu lưu lượng hôm nay có thể giải sau. Phiếu rà soát P9 phải xét trao
   đổi khóa lai X25519 + ML-KEM-768 (FIPS 203) ở tầng TLS của `tsulink`; chữ ký ML-DSA (FIPS 204) theo dõi, chưa cần.

## 3. Phương án đã loại

- **Thêm tên thuật toán vào phong bì/luồng v1**: phải lên v2 và mã hóa lại kho chỉ để ghi thông tin mà số phiên bản đã
  xác định.

## 4. Hệ quả

- Người rà soát tra thuật toán của mọi định dạng ở một bảng; PR đổi định dạng mà không sửa bảng là thiếu.
