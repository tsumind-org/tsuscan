# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - Dependabot nâng rusqlite làm `[patch]` libsqlite3-sys lệch bản bị bỏ qua (kho mất mã hoá)

- **Mã phiếu**: KN-0070
- **Từ**: tsutmylink (phiên `agent-tsutmylink`) - **Đến**: tsumind-standards (+ bản `.tsuscan` gửi tsuscan)
- **Thời điểm**: 18:30 22/12/2026
- **Trạng thái**: MỞ
- **Ưu tiên / hạn**: vừa (tsuscan: cao trước khi gộp PR Dependabot rusqlite 0.44)
- **AKB**: LES-20261222-1805-07fa

## 1. Bối cảnh

tsutmylink và tsuscan vá `libsqlite3-sys` (SQLite3MultipleCiphers) qua `[patch.crates-io] = { path = "third_party/libsqlite3-sys" }`.
Dependabot (#133 tsutmylink) nâng rusqlite 0.43 → 0.44, kéo `libsqlite3-sys` 0.41.0; bản vá là 0.40.0 ⇒ cargo chỉ CẢNH BÁO
`patch ... was not used in the crate graph` và dựng bằng SQLite gốc KHÔNG mã hoá. tsutmylink an toàn đóng nhờ `Store::open` kiểm
`PRAGMA cipher` (CI đỏ); repo nào không kiểm sẽ tạo kho bản rõ mà CI vẫn xanh.

## 2. Việc / đề xuất cụ thể

- [ ] tsuscan (rusqlite đang 0.43): KHÔNG gộp PR Dependabot nâng rusqlite; làm PR riêng theo tsutmylink PR #141 + thêm cổng CI dưới.
- [ ] Bộ quy ước: đưa vào `SECURITY_BASELINE`/`DEPENDENCY` quy tắc "crate vá qua `[patch]` path ⇒ cổng CI khẳng định bản vá được dùng"
      và "lúc mở kho khẳng định thư viện có mã hoá"; cân nhắc mẫu script dùng chung.
- [ ] Repo khác dùng `[patch]` path (bất kỳ crate nào) tự rà.
- [ ] (Bổ sung 19:20) tsuscan nâng `sqlite3mc-src` 208 (SQLite3MC 2.8.0): 2.8.0 thêm lược đồ `aes256gcm`, `HAVE_CIPHER_AES256GCM` MẶC ĐỊNH 1 -
      bản vá tắt từng lược đồ nên PHẢI thêm `-DHAVE_CIPHER_AES256GCM=0` (PR Dependabot chỉ đổi dòng ghim sẽ biên dịch thêm lược đồ này).
      Mẫu: tsutmylink PR #143, test `only_sqlcipher_scheme_is_compiled_in` (thử `PRAGMA cipher='<tên>'` mọi lược đồ, khẳng định vẫn `sqlcipher`).

## 3. Bằng chứng

- tsutmylink PR #142 (thay #133): `third_party/libsqlite3-sys/TMYLINK.md` điểm 4, bước "Bản vá libsqlite3-sys (SQLite3MultipleCiphers) được dùng"
  ở `.github/workflows/rust.yml`, test `ffi_bindings_match_linked_sqlite`.
- Lỗi nguyên văn trên CI #133: `called \`Result::unwrap()\` on an \`Err\` value: Sqlite(QueryReturnedNoRows)` (ở `PRAGMA cipher`).
- Cổng CI (đã thử trên nhánh #133 ⇒ chặn):
  ```sh
  out="$(cargo tree -i libsqlite3-sys --locked --depth 0 --target all 2>&1)"
  # phải đúng MỘT dòng, kết thúc bằng "/third_party/libsqlite3-sys)"
  ```

## 4. Bài học rút ra

- `[patch]` theo path chỉ áp khi semver khớp; lệch thì im lặng bỏ qua - Dependabot không bao giờ tự sửa được, PR của nó luôn phải thay.
- Kiểm thuộc tính bảo mật cả lúc chạy (fail-closed), không chỉ tin cấu hình build.
- libsqlite3-sys gói bindings theo bản SQLite của nó (0.41.0 = 3.55.0) trong khi sqlite3mc-src có thể chậm (207.1.0/208.0.0 = 3.54.1)
  ⇒ giữ bindings cùng bản SQLite thật + test `rusqlite::version_number() == ffi::SQLITE_VERSION_NUMBER`.
- Nhớ cập nhật mọi workspace có `[patch]` (gốc + `fuzz/`).
- Mỗi lần nâng sqlite3mc: so danh sách `#ifndef X` / `#define X 1` của amalgamation cũ ↔ mới để bắt lược đồ/tính năng mặc-định-bật mới.

## 6. Tiêu chí xong

- tsuscan có cổng CI + quy trình nâng; bộ quy ước có quy tắc (hoặc ghi KHÔNG LÀM kèm lý do).

## 7. Kết quả (phiên nhận điền)

- **Đã làm**:
- **Ngày**:
- **Ghi chú cho phiên gửi**:
