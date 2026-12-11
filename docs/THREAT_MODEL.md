# Mô hình đe dọa - TsuScan

> Cập nhật: 05/12/2026 (P8: sao lưu `.tsubak`, gỡ gói khóa máy chủ/24 từ - ADR-0015; phiếu
> `security-reviews/20261205-p8-tsubak.md`). 04/12/2026 SYN1: bỏ máy chủ + tài khoản, ADR-0013 thay ADR-0003. Đồng bộ
> TsuLink (P9) bổ sung biện pháp + kiểm chứng khi làm. Quyết định liên quan: ADR-0002 (xử lý trên máy), ADR-0009 (kho
> + định dạng), ADR-0013 (dữ liệu chỉ ở thiết bị). Dữ liệu cao nhất: **D3**. Không có máy chủ giữ dữ liệu người dùng.

## 1. Tài sản

| Tài sản | Mức | Nằm ở đâu |
| --- | --- | --- |
| Ảnh trang (CCCD, hộ chiếu, hợp đồng, hồ sơ y tế) | D3 | Tệp `files/**/*.tsf` mã hóa luồng; RAM khi hiển thị |
| Chữ OCR, tiêu đề, chỉ mục tìm kiếm | D3 | CSDL SQLite3MC (mã hóa toàn trang, gồm WAL); RAM |
| MK, DK, FK, SK | D3 | MK trong CSDL đã mã hóa, không bao giờ rời thiết bị (kể cả trong `.tsubak`, ADR-0015); DK/FK/SK bọc; bản rõ chỉ trong RAM (tự xóa khi hủy) |
| Khóa CSDL | D3 | Keystore/Keychain/DPAPI/libsecret (app, P5) |
| Mật khẩu tệp `.tsubak` (P8) | D3 | Chỉ trong đầu người dùng; RAM khi nhập |
| Tệp `.tsubak` người dùng xuất (P8) | D3 (bản mã khi bật mã hóa - mặc định) | Nơi người dùng chọn |
| Danh tính thiết bị TsuLink + danh sách vân tay đã ghép đôi (P9) | D3 (khóa riêng), D2 (vân tay) | Kho khóa HĐH; kho đồng bộ |
| Mô hình OCR (ONNX, công khai) - toàn vẹn quyết định chữ đúng/sai và an toàn bộ dịch (P7c) | D0 (toàn vẹn cao) | `<application support>/models`, tải theo manifest nhúng |
| Siêu dữ liệu (số tài liệu, cỡ tệp, thời điểm sửa) | D2 | Lộ một phần qua cỡ/tên tệp trên đĩa (xem mục 4) |

## 2. Kẻ tấn công và khả năng

| Mã | Kẻ tấn công | Khả năng | Mục tiêu |
| --- | --- | --- | --- |
| T1 | Trộm/nhặt được máy đã khóa màn hình | Đọc toàn bộ bộ nhớ trong (root/JTAG/sao lưu) | Đọc giấy tờ |
| T2 | App/phần mềm độc khác trên máy (không root) | Đọc thư mục dùng chung, ảnh chụp màn hình, bộ nhớ tạm | Đọc giấy tờ |
| T3 | Kẻ cùng mạng nội bộ / thiết bị lạ / máy đã ghép đôi bị chiếm (P9) | Nghe lén, đứng giữa, giả máy đã ghép đôi, gửi bản ghi/tệp/tham số độc qua kênh đồng bộ | Đọc, sửa, tráo dữ liệu |
| T4 | Người lấy được tệp `.tsubak` (P8) | Dò mật khẩu ngoại tuyến; sửa/cắt tệp để làm hỏng kho khi nhập | Đọc giấy tờ, phá kho |
| T6 | Kẻ đứng giữa / máy chủ tệp mô hình bị chiếm (P7c) | Tráo, cắt, phóng to tệp mô hình; hạ cấp HTTP qua chuyển hướng | Mô hình độc, cạn đĩa |
| T5 | Tệp độc (PDF/ảnh/phản hồi máy scan) | Dữ liệu không tin cậy vào bộ đọc | Chạy mã, treo app |
| T7 | Kẻ đứng giữa / máy chủ bản kê hoặc Release bị chiếm, gói bị ký lại và phát tán lại (A2) | Giả/phát lại bản kê, tráo APK, hạ cấp, đưa URL lạ | Cài mã độc đọc được kho |

## 3. Biện pháp (P4)

| Đe dọa | Biện pháp | Kiểm chứng |
| --- | --- | --- |
| T1 đọc tệp CSDL/WAL/tệp tạm | SQLite3MC ChaCha20-Poly1305 toàn trang; `SQLITE_TEMP_STORE=3` (bảng tạm chỉ RAM); `secure_delete` | `tests/store.rs::pages_roundtrip_encrypted_on_disk` quét mọi tệp tìm bản rõ; `tests/sqlite3mc_probe.rs` |
| T1 đọc tệp trang | XChaCha20-Poly1305 luồng, mỗi tệp một FK, FK bọc DK, DK bọc MK | Như trên + vector `conformance/` |
| T1 lấy khóa CSDL | Khóa trong kho bí mật phần cứng của thiết bị (P5); không có khóa ⇒ CSDL vô dụng | P5/P13 |
| T1/T3 sửa, tráo, cắt, đảo khối tệp | AEAD + AAD buộc ngữ cảnh (`fk|<id>`), nonce chứa chỉ số khối + cờ cuối, kiểm độ dài khai báo | `stream::tests`, `tests/store.rs::tampered_or_swapped...`, `tests/robustness.rs` |
| T3 tráo khóa bọc giữa tài liệu/vai trò | Ngữ cảnh `dk|<id>`, `fk|<id>`, `sk|<id>` trong AAD | `keys::tests::*context*` |
| T3 lệch đồng hồ để thắng mọi xung đột | HLC từ chối dấu tương lai > 5 phút, không kéo đồng hồ | `hlc::tests` |
| T4 dò mật khẩu `.tsubak` | Argon2id13 ≥ 64 MiB/3 lượt (khuôn `TS 01` của `tsubak`, tham số trong tệp kiểm sàn/trần trước khi dẫn xuất); mật khẩu ≥ 10 ký tự nhập 2 lần; mã hóa mặc định bật, tắt phải qua hộp xác nhận | Vector chéo của `tsubak` (repo tsulink); `test/backup_test.dart` |
| T4 tệp `.tsubak` độc khi nhập | AEAD secretstream; trần sao chép 3 GiB (Android); trần từng mục theo loại kiểm ở `begin` trước byte đầu (chặn bom nén), tổng 2 GiB + 100 000 mục của `tsubak`, JSON ≤ 256 MiB, 1 000 000 dòng/bảng; bộ nhớ ≈ JSON + một tệp, tệp tạm khi nhập mã hóa bằng khóa chỉ trong RAM; `deny_unknown_fields` + kiểm tham chiếu/HLC/chu trình; gộp trong MỘT giao dịch, tệp mới xóa nếu lỗi; bia mộ cục bộ không hồi sinh; app khác ⇒ từ chối | `tests/backup.rs` (12 test), fuzz `backup_json` |
| T4 lấy MK qua tệp sao lưu | Tệp không chứa khóa CSDL/MK/DK/FK; kho đích tự bọc lại; không API nào trả MK ra ngoài crate | ADR-0015; `store/backup.rs` |
| T3 nghe lén/đứng giữa/máy lạ | mTLS 1.3 ghim vân tay đã ghép đôi, ghép đôi QR 120 s/so 6 số có cam kết nonce, chỉ địa chỉ nội bộ, chỉ nghe khi mở màn (`LOCAL_SYNC.md`) | P9 (test mục 10 `LOCAL_SYNC.md`) |
| T2 | Kho nằm trong thư mục riêng của app (P5); không ghi tệp rõ ra ngoài; xóa tài liệu xóa hẳn tệp ảnh + chữ OCR + chỉ mục | `tests/store.rs::delete_removes_files_text_and_index` |
| T5 | Bộ đọc Rust an toàn bộ nhớ, giới hạn kích thước, fuzz | P1-P3; 9 đích `fuzz/`, chạy hằng tuần bằng `.github/workflows/fuzz.yml` |
| T6 tráo/hỏng mô hình | Manifest nhúng lúc build (URL ghim commit, kích thước, SHA-256) là mỏ neo; Rust kiểm trước khi đổi tên nguyên tử và kiểm lại mỗi lần nạp engine; sai ⇒ xóa + `ModelIntegrity` | `tsuscan-ml` `ModelStore::install_from` tests |
| T6 hạ cấp HTTP, tệp khổng lồ | Chỉ HTTPS mọi bước chuyển hướng (≤ 5), dừng khi vượt kích thước manifest, hủy ⇒ xóa `.part`; không định danh trong yêu cầu | `test/ocr_test.dart` (từ chối http); phiếu `docs/security-reviews/20261202-p7c-ocr.md` |
| T7 giả/phát lại bản kê | JWS tách Ed25519 `verify_strict`, khoá ghim, trần cỡ, hết hạn 7 ngày, bỏ bản cũ hơn bản đệm; không chắc ⇒ không khoá | `tsuscan-integrity` `tests/integrity.rs`, `fetch::tests`, fuzz `version_manifest` |
| T7 tráo/hạ cấp APK | Mô tả gói ký khoá updater + SHA-256, kiểm lại ngay trước khi cài; Kotlin so tên gói, `versionCode`, chứng thư ký với app đang chạy; chỉ nhận tệp trong `cache/update` | `update::tests`, fuzz `update_descriptor`, `UpdateRulesTest` |
| T7 gói bị ký lại | Tự kiểm vân tay chứng thư ghim lúc dựng ⇒ modal không đóng được (chỉ cản người dùng thường, mã bị sửa thì gỡ được) | `GuardRulesTest`, `update_gate_test.dart` |
| T7 URL lạ, chuyển hướng intent | URL mở ngoài qua danh sách trắng ghim trong mã; tải chỉ chuyển hướng tới 3 máy GitHub; chỉ mở màn `CONFIRM_INSTALL`, gỡ cờ cấp quyền URI | `update_gate_test.dart`, `fetch::tests`; phần receiver chỉ rà mã |
| URL ngoài danh sách trắng (nút Ủng hộ, liên kết tải/phát hành; ADR-0030) | Mọi lối ra qua `confirmAndOpenExternal`: kiểm chuỗi gốc (ký tự điều khiển, `\`, `%` ở authority, `xn--`, dấu chấm cuối) + danh sách trắng ghim trong mã + modal xác nhận (focus "Huỷ"); mở đúng chuỗi đã tuần tự hoá lại; bản `play` không có nút Ủng hộ | `apps/app/lib/src/services/url_opener.dart`, `ui/widgets/external_link.dart`, test `external_link_test.dart` |
| T2 qua chia sẻ | Chữ/vCard chỉ rời app khi người dùng bấm Chia sẻ (bảng chia sẻ HĐH); không xin quyền danh bạ | P7c |

### 3.1. Thay thuật toán (crypto-agility)

Bảng "phiên bản định dạng → thuật toán" và quy tắc thay thuật toán: [ADR-0014](adr/0014-phien-ban-dinh-dang-thuat-toan.md).
Phiên bản lạ bị từ chối. Trao đổi khóa lai hậu lượng tử (ML-KEM) xét ở phiếu rà soát P9.

## 4. Rủi ro còn lại / chấp nhận

0. **Máy đã ghép đôi nhận toàn bộ kho** (ADR-0013 mục 2.4, MK chung): ghép đôi nhầm/máy kia bị chiếm ⇒ lộ hết. Giảm
   thiểu: ghép đôi chỉ khi người dùng chủ động trên cả hai máy, màn đồng bộ đòi mở khóa app, danh sách thiết bị xóa được
   (xóa ⇒ ngừng đồng bộ; dữ liệu đã nhận không thu hồi được - nói rõ trên màn). Chấp nhận.

1. **Siêu dữ liệu trên đĩa**: số tệp trang và cỡ (đã đệm Padmé, rò ≤ O(log log n) bit) nhìn thấy được. Tên tệp là
   id ngẫu nhiên. Chấp nhận.
2. **RAM**: bản rõ ảnh/chữ trong RAM khi app mở; `zeroize` chỉ xóa khóa và bộ đệm của crate, không xóa bản sao do
   Flutter/hệ điều hành giữ. Giảm thiểu ở P5 (khóa app khi ở nền, `FLAG_SECURE`).
3. **Xóa trên bộ nhớ flash**: `secure_delete` + xóa tệp không đảm bảo xóa vật lý trên SSD/eMMC (wear leveling); vì dữ
   liệu đã mã hóa nên chỉ khôi phục được khi kẻ tấn công có cả khóa. Chấp nhận.
4. **Khóa CSDL và MK cùng trên một máy**: ai có khóa CSDL (máy mở khóa + root) đọc được MK. Đúng thiết kế dùng ngoại
   tuyến không cần mật khẩu; người dùng muốn thêm lớp có thể bật khóa app bằng PIN/sinh trắc (P5, mẫu ADR-0008
   qulythuchi).
5. **Bản vá `libsqlite3-sys`** do repo tự giữ: nâng rusqlite phải áp lại (có test chặn: `PRAGMA cipher` phải là
   `chacha20`).
6. **Fuzz dài**: workflow `Fuzz` chạy hằng tuần 10 phút mỗi đích (S1); bản chạy dài trước phát hành ở P13.
7. **Cảnh báo quy trình của OpenSSF Scorecard** (phiếu RQ1, 04/12/2026) - không sửa được ở mức mã của repo, ghi nhận
   rồi mới đóng "won't fix" kèm trích dẫn mục này:
   - `Vulnerabilities` (RUSTSEC-2026-0543 `chrono` qua `rxing`, RUSTSEC-2026-0192 `ttf-parser` qua `ab_glyph`): cả hai là
     thông báo "không còn bảo trì", không phải lỗ hổng; `cargo audit` = 0 lỗ hổng. Lý do giữ đã có trong `deny.toml`
     (`ttf-parser` chỉ ở feature `synth` sinh dữ liệu test, không vào app; `rxing` chỉ dùng `chrono` gắn mốc thời gian,
     phần phân tích ngày giờ từ dữ liệu mã đã tắt - `docs/security-reviews/20261119-p3-doc.md`). Xem lại ở P13 hoặc khi
     `rxing` bỏ `chrono`.
   - `Maintained`: repo tạo dưới 90 ngày - tự hết khi repo đủ tuổi.
   - `CIIBestPractices`: huy hiệu bestpractices.dev cần chủ dự án tự đăng ký hồ sơ (việc 👤, không phải mã).
   - `SAST` (13/16 commit có CodeQL): commit đầu repo có trước khi bật CodeQL; mọi commit mới đều qua CodeQL - tự tăng điểm.
   - `Code-Review`, `Branch-Protection`: KHÔNG đóng - ADR-0011 bộ quy ước (1 người duyệt, 0 bypass) do phiên điều phối áp.
8. **Dương tính giả của máy quét bí mật** (gitleaks, tsuguard): khoá/nonce cố định công khai của `conformance/vault-v1.json`,
   mã nguồn SQLite chép nguyên bản trong `third_party/libsqlite3-sys/`, mật khẩu mẫu của `crates/tsuscan-doc/examples/
   doc_probe.rs`. Ngoại lệ hẹp theo luật + đường dẫn trong `.gitleaks.toml` và `.tsuguard.toml`; lịch sử đã rà 04/12/2026.
