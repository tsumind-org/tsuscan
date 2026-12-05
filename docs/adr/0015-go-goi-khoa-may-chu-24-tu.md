# ADR-0015: Gỡ gói khóa máy chủ (`KeyBackup`) và 24 từ khôi phục

- **Trạng thái**: ĐÃ CHẤP NHẬN - thay **một phần** ADR-0009 mục 3.4 (KEK mật khẩu, KEK khôi phục, ngữ cảnh `mk|pw`,
  `mk|rec`, `ak`) và câu "khôi phục thật = 24 từ + đồng bộ" ở ADR-0010 mục 3; phần còn lại của hai ADR giữ nguyên
- **Ngày**: 05/12/2026
- **Người quyết định**: agent-scan (P8 mốc 4, theo ADR-0013 mục 2.1 giao P8 quyết gỡ hay giữ)
- **Liên quan**: ADR-0009, ADR-0010, ADR-0013 mục 2.1 + 2.3, ADR-0014, `docs/THREAT_MODEL.md`,
  `docs/security-reviews/20261205-p8-tsubak.md`

## 1. Bối cảnh

P4 dựng sẵn cho đồng bộ qua máy chủ (ADR-0003): `keys::KeyBackup` (MK bọc bằng KEK mật khẩu Argon2id và bằng KEK
khôi phục HKDF-SHA256 của 24 từ BIP39), `RecoveryPhrase`, `password_kek`/`KdfParams`, ngữ cảnh `mk|pw`, `mk|rec`, `ak`,
`Vault::master_key()` và vector `argon2id`/`recovery`/`key-mk-pw` trong `conformance/vault-v1.json`. App chưa bao giờ gọi
các mã này; chưa có bản phát hành nào ⇒ không có dữ liệu người dùng nào dùng chúng.

ADR-0013 bỏ máy chủ + tài khoản. Khôi phục khi mất máy nay là tệp `.tsubak` người dùng tự giữ (P8) hoặc thiết bị khác
đã đồng bộ qua TsuLink (P9). Câu hỏi để lại cho P8: `.tsubak` có dùng lại được `KeyBackup`/24 từ không.

## 2. Quyết định

**Gỡ hẳn**, cùng một PR với vector đối chiếu liên quan (AGENTS B.3):

1. `.tsubak` có KDF + phong bì riêng của khuôn dùng chung toàn hệ (`tsubak` của repo tsulink: Argon2id13 ≥ 3 lượt/64 MiB
   + `crypto_kdf`, vector đối chiếu chéo 4 ngôn ngữ ở `LOCAL_SYNC.md` mục 9). Nhét MK hay KEK của Tsu Scan vào đó là đổi
   khuôn chung - không được, và không cần: tệp sao lưu chứa bản rõ mô hình JSON + ảnh, nhập vào kho đích thì kho đích
   tự bọc bằng MK của nó. MK KHÔNG BAO GIỜ rời thiết bị.
2. 24 từ chỉ có nghĩa khi có nơi giữ bản bọc `mk|rec` ngoài máy (máy chủ). Không còn nơi đó ⇒ 24 từ là thêm một bí mật
   người dùng phải giữ mà không mở được gì. Mật khẩu `.tsubak` đã đóng đúng vai trò "bí mật để lấy lại dữ liệu".
3. Mã mật mã không ai gọi là bề mặt rà soát + phụ thuộc thừa (`bip39`, `argon2`, `hkdf`, `sha2` trong `tsuscan-vault`)
   và là chỗ để ai đó sau này "nối lại" một luồng xuất MK ra ngoài. `Vault::master_key()` (trả tham chiếu MK ra ngoài
   crate) gỡ cùng lý do.

Cụ thể đã gỡ: `RecoveryPhrase`, `KeyBackup`, `KdfParams`, `password_kek`, `normalize_password`, `MIN_PASSWORD_CHARS`,
`SALT_LEN`, `RECOVERY_INFO`, `context::{MK_PASSWORD, MK_RECOVERY, ACCOUNT}`, `VaultError::{WeakPassword, KdfParams,
RecoveryPhrase}`, `Vault::master_key()`; vector `argon2id`, `recovery`, phong bì `key-mk-pw` (thay bằng `key-sk` - ngữ
cảnh chữ ký `sk|<id>` đang dùng thật, cùng loại phong bì `02`), phần kiểm tương ứng trong `verify_libsodium.py`; dòng
`RecoveryPhrase::parse` trong đích fuzz `vault_open` và test `robustness`.

Định dạng phong bì/luồng v1 KHÔNG đổi (các vector còn lại giữ nguyên từng byte) ⇒ không tăng phiên bản `vault-v1`.

## 3. Phương án đã loại

- **Giữ để "phòng khi cần"**: mã mật mã chết vẫn phải rà soát, nâng phụ thuộc, fuzz; lịch sử git giữ được nếu thật sự
  cần (mà theo ADR-0008 bộ quy ước sẽ không cần).
- **Dùng 24 từ làm mật khẩu `.tsubak`**: khuôn `.tsubak` nhận mật khẩu tùy ý ≥ 10 ký tự; ép 24 từ BIP39 tiếng Anh là bất
  tiện cho người dùng Việt và không tăng an toàn so với một mật khẩu đủ dài + Argon2id 64 MiB.
- **Đưa MK vào `.tsubak` để nhập nhanh không cần bọc lại**: lộ MK của kho nguồn cho ai có tệp + mật khẩu, ràng hai kho vào
  một khóa, và đổi khuôn dùng chung.

## 4. Hệ quả

- Mất thiết bị mà không có `.tsubak` lẫn thiết bị đồng bộ ⇒ mất dữ liệu: có chủ đích (không cửa hậu). Giao diện Cài đặt
  nhắc người dùng xuất `.tsubak` định kỳ (P8 mốc 3).
- ADR-0014: bỏ hai hàng "KEK mật khẩu", "KEK khôi phục"; thêm hàng `.tsubak` (trỏ vector ở repo tsulink).
- Bộ kiểm PIN (`tsuscan-ffi/src/api/pin.rs`) vẫn dùng `argon2` riêng của `tsuscan-ffi` - không bị ảnh hưởng.
