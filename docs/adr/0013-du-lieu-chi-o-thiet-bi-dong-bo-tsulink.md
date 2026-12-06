# ADR-0013: Dữ liệu chỉ ở thiết bị - bỏ máy chủ đồng bộ và tài khoản, đồng bộ trực tiếp TsuLink, sao lưu `.tsubak`

- **Trạng thái**: ĐÃ CHẤP NHẬN - **thay thế ADR-0003** (đồng bộ E2EE qua máy chủ + đăng nhập tsudev)
- **Ngày**: 04/12/2026
- **Người quyết định**: agent-scan, theo quyết định chủ dự án đã chốt ở bộ quy ước: phiếu `20261125-SYN1` (25/11/2026, bỏ
  đồng bộ đám mây), bộ quy ước ADR-0008 (02/12/2026, "tuyệt đối - chỉ kiểm phiên bản", phiếu `20261202-NB1R`); điều phối
  `projects-20` xác nhận làm SYN1 trước P8 (02/12/2026)
- **Liên quan**: `.standards/docs/LOCAL_SYNC.md` v1.0.2, `.standards/docs/PRODUCT_POLICY.md` mục 7,
  `.standards/docs/adr/0008-du-lieu-tuyet-doi-o-thiet-bi.md`, ADR-0009 (kho + định dạng), ADR-0010 (khóa thiết bị),
  ADR-0011 (tải mô hình), `network-egress.json`, `docs/THREAT_MODEL.md`

## 1. Bối cảnh

ADR-0003 (18/11/2026) chọn: đăng nhập tsudev.com qua máy chủ `services/sync-api` (Workers + D1 + R2), máy chủ giữ bản
mã, MK bọc bằng mật khẩu Argon2id + 24 từ khôi phục để thiết bị mới lấy lại khóa từ máy chủ. Chưa có dòng mã máy chủ
nào (P8 chưa bắt đầu); lõi kho (P4) đã có sẵn phần dùng lại được: bản ghi có HLC + bia mộ, phong bì niêm phong theo ngữ
cảnh, tệp trang mã hóa luồng, `KeyBackup`.

Từ 25/11/2026 chủ dự án quyết: dữ liệu người dùng không bao giờ rời thiết bị để lên internet, máy chủ TsuMIND hay tài
khoản nền tảng thứ ba - kể cả khi đã mã hóa đầu-cuối. Từ 02/12/2026 (ADR-0008 bộ quy ước) sản phẩm còn KHÔNG có tài
khoản/đăng nhập; mạng chỉ được dùng theo danh sách đóng E1-E5.

## 2. Quyết định

### 2.1. Bỏ

- Máy chủ `services/sync-api` (Workers/D1/R2 giữ bản mã), client OIDC `tsuscan`, đăng nhập tsudev.com, token app,
  hạn mức đồng bộ 1 GB, liên kết chia sẻ E2EE có hạn qua máy chủ. Không dựng, không xin token Cloudflare cho việc này.
- Tài khoản/đăng nhập dưới mọi hình thức; mã cài đặt; telemetry; báo lỗi qua mạng (thay bằng "Xuất báo lỗi ra tệp"
  khi có báo lỗi); chứng thực app gửi máy chủ.
- 24 từ khôi phục và mật khẩu mã hóa *để lấy khóa từ máy chủ*: không còn máy chủ ⇒ không còn luồng này. Khôi phục khi
  mất máy = tệp `.tsubak` người dùng tự giữ (mục 2.3) hoặc thiết bị khác đã đồng bộ (mục 2.4). Mã `KeyBackup`/
  `RecoveryPhrase` của `tsuscan-vault` không gọi từ app; P8 quyết gỡ hay giữ (giữ chỉ khi `.tsubak` dùng lại được),
  gỡ thì gỡ cùng vector `conformance/` liên quan trong CÙNG PR (AGENTS B.3). **Đã gỡ - ADR-0015 (05/12/2026).**

### 2.2. Đường mạng của sản phẩm (khai ở `network-egress.json`, cổng `check-network-egress.sh`)

| Mã | Đường | Ở Tsu Scan |
| --- | --- | --- |
| E1 | Bản kê phiên bản có chữ ký | Phase DP-0003 (`tsumind.com`) |
| E2 | Tài nguyên cố định tải theo yêu cầu, SHA-256 ghim trong bản app | Mô hình OCR theo `models/manifest.toml` (ADR-0011). **Lệch đang có**: tải từ `huggingface.co` (URL ghim commit) - ADR-0008 E2 chỉ cho GitHub Releases/CDN TsuMIND/cửa hàng ⇒ trước bản phát hành đầu tiên chép nguyên tệp (giấy phép Apache-2.0/MIT cho phép, kèm NOTICE) lên GitHub Releases của repo, đổi `url`, giữ nguyên SHA-256, bỏ `huggingface.co` khỏi `update_hosts` |
| E3 | Cửa hàng | Play, Microsoft Store (P12) |
| E4 | Mạng nội bộ | Đồng bộ TsuLink (P9) - bật `local_network` khi thêm mã |
| E5 | Ngoại lệ | Không có |

Mọi chức năng chính chạy được ở chế độ máy bay (trừ kiểm cập nhật và tải mô hình lần đầu).

### 2.3. Sao lưu và mang dữ liệu đi: `.tsubak` (Phase P8 mới)

- Khuôn `.tsubak` bản 1 của bộ quy ước (`LOCAL_SYNC.md` mục 9), dùng **crate Rust `tsubak`** của repo `tsulink`
  (không mạng, tách ở v0.11.0) liên kết thẳng vào `tsuscan-ffi` - không viết lại mật mã/zip, không thêm thư viện gốc thứ
  hai vào app. Ghim theo thẻ + commit; `cargo deny` cho phép đúng nguồn git đó.
- Nội dung: định dạng mở - JSON (tài liệu, trang, thứ tự, thư mục, nhãn, chữ OCR, lớp chú thích, chữ ký lưu sẵn, thùng
  rác) + tệp ảnh trang đã giải mã (định dạng gốc trong kho). Không chứa khóa kho, khóa CSDL, MK/DK/FK.
- **Mã hóa mặc định BẬT** (D3): mật khẩu ≥ 10 ký tự sau NFKC, Argon2id ≥ 64 MiB/3 lượt, secretstream (khuôn `TS 01`).
  Tắt mã hóa phải qua hộp xác nhận nói rõ "ai có tệp sẽ đọc được giấy tờ". Tệp ghi ra chỗ người dùng chọn (bộ chọn
  tệp HĐH); app không tự ghi vào thư mục đồng bộ đám mây.
- Nhập = gộp theo id và HLC (cùng quy tắc mục 2.4): chưa có thì thêm, đã có thì giữ phiên bản HLC lớn hơn; sai mật
  khẩu/tệp hỏng ⇒ lỗi rõ, kho không đổi (giao dịch). Bộ đọc `.tsubak` là bộ đọc dữ liệu không tin cậy: giới hạn kích
  thước/số mục, fuzz.
- Nút "Xuất dữ liệu" luôn có trong Cài đặt (và modal khóa bản cũ ở DP-0003, `APP_INTEGRITY.md` I6).

### 2.4. Đồng bộ trực tiếp giữa thiết bị: TsuLink (Phase P9 mới)

- Thư viện `tsulink` (Rust, cùng repo) **liên kết thẳng vào `tsuscan-ffi`**: một thư viện gốc duy nhất trong app; kho
  bản ghi của TsuLink là kho SQLite3MC hiện có (cắm qua `RowStore`, `Node::open_with_store` từ v0.10.0), tệp trang phục
  vụ qua `FileProvider`. Không dùng `FileRowStore` JSON rõ.
- Ghép đôi QR 120 giây / so 6 chữ số, mTLS 1.3 ghim vân tay, chỉ địa chỉ nội bộ, chỉ nghe khi màn "Đồng bộ thiết bị"
  mở (tự đóng sau 10 phút), danh tính thiết bị trong kho khóa HĐH - toàn bộ theo `LOCAL_SYNC.md`, không tự cài mật mã.
  Màn đồng bộ đòi mở khóa app trước (khóa app P5).
- **Mô hình dữ liệu**: bảng LWW theo HLC + bia mộ (không cần Automerge - dữ liệu là bản ghi, không có văn bản cộng tác).
  Quy tắc xung đột: phiên bản HLC lớn hơn thắng theo từng bản ghi (tài liệu, trang, thư mục, nhãn, chữ OCR của trang,
  lớp chú thích của trang, chữ ký lưu sẵn); thứ tự trang là trường của tài liệu (LWW cả danh sách); thùng rác là trường
  `trashed_ms` (LWW). **Xóa hẳn (bia mộ) thắng mọi lần sửa có HLC nhỏ hơn**; sửa có HLC lớn hơn bia mộ không hồi sinh
  bản ghi có tệp đã xóa - với giấy tờ D3, ý định xóa của người dùng được ưu tiên. ADR này là ADR quy tắc xung đột mà
  `LOCAL_SYNC.md` mục 4 đòi.
- **Khóa giữa các thiết bị**: các thiết bị đã ghép đôi dùng CHUNG MK để bản ghi niêm phong và tệp trang mã hóa đi
  nguyên dạng (không giải mã ra đĩa để gửi; truyền tải thêm lớp mTLS). MK chỉ đi qua kênh mTLS đã ghép đôi, sau khi
  mở khóa app. Hai kho có MK khác nhau hội tụ theo quy tắc tất định (MK có mã nhỏ hơn thắng; bên thua bọc lại DK/AK
  bằng MK mới trong một giao dịch - không mã hóa lại tệp), nên nhóm nhiều máy ghép đôi bắc cầu vẫn về một MK. Giao
  thức chi tiết, ca lỗi giữa chừng và vector kiểm thử chốt trong phiếu rà soát bảo mật P9
  (`.standards/docs/templates/SECURITY_REVIEW.md`); lệch nguyên tắc ở mục này ⇒ ADR mới.
- Giao diện: màn "Đồng bộ thiết bị" chung của `tsumind_ui` (phiếu TL3 ở tsudev-ui-flutter). Màn chung cần nhận một
  giao diện trừu tượng (không buộc vào `LinkNode` của gói Dart `tsulink`) để app có lõi Rust riêng cắm vào; chưa có
  ⇒ phiếu trao đổi, không tự vẽ màn khác.

### 2.5. Hạng xác thực và quyền

- Hạng xác thực của sản phẩm: **không có tài khoản** (chỉ khóa app cục bộ PIN/sinh trắc, ADR-0010).
- Android: giữ `INTERNET` (E1/E2), thêm `CHANGE_WIFI_MULTICAST_STATE` (+ `ACCESS_WIFI_STATE` nếu cần) ở P9 cùng
  `local_network: true`; `allowBackup="false"` giữ nguyên.

## 3. Hệ quả

- (+) Không máy chủ giữ dữ liệu D3 ⇒ đe dọa "máy chủ bị chiếm" (T3 cũ) biến mất; chi phí vận hành 0; `/privacy` đơn
  giản và kiểm chứng được bằng cổng egress + đo proxy.
- (+) Dùng lại gần hết lõi P4 (HLC, bia mộ, phong bì, tệp luồng); không cần TypeScript/Workers/D1/R2 trong repo.
- (-) Hai thiết bị phải cùng mạng nội bộ và cùng mở app để đồng bộ; không có khôi phục "đăng nhập là có lại dữ liệu".
  Mất máy mà không có `.tsubak`/máy thứ hai ⇒ mất dữ liệu: app nhắc xuất `.tsubak` định kỳ (cục bộ, tắt được).
- (-) Không có liên kết chia sẻ qua mạng; chia sẻ vẫn bằng xuất PDF/ảnh qua bảng chia sẻ HĐH (người dùng tự gửi).
- (-) Trên web/PWA (GĐ2) chưa có đồng bộ - chỉ xuất/nhập `.tsubak` (`LOCAL_SYNC.md` mục 5).

## 4. Phương án đã loại

- **Giữ máy chủ E2EE (ADR-0003)**: trái quyết định chủ dự án (SYN1, ADR-0008 bộ quy ước).
- **Mỗi thiết bị một MK, giải mã rồi mã hóa lại khi gửi**: phải ghi bản rõ hoặc bản mã tạm ra đĩa cho `FileProvider`,
  gấp đôi CPU với ảnh lớn, nhiều mã mật mã tự viết hơn. Chung MK giữa máy đã ghép đôi không làm yếu thêm: máy đã ghép
  đôi vốn nhận toàn bộ dữ liệu.
- **Dùng gói Dart `tsulink` riêng (thư viện gốc thứ hai)**: kho bản ghi D3 phải đi qua cầu Dart hoặc chép sang kho JSON
  rõ của TsuLink; tăng cỡ APK (hai bản tokio/rustls). Giữ để dự phòng nếu màn chung chỉ nhận `LinkNode`.
- **Automerge cho toàn kho**: không có trường văn bản cộng tác; LWW theo bản ghi đủ và rẻ hơn.
