# KẾ HOẠCH TỔNG - TsuScan

> Mỗi phase = **một phiên làm việc**. Cuối phase: cập nhật `logs/STATE.md`, viết phiếu `logs/handover/`,
> nhả khóa `logs/LOCKS.md`, dừng mọi Monitor/tiến trình nền, cây làm việc sạch, rồi đóng phiên.
> Phiên mới mở bằng khối lệnh ở `.standards/docs/AGENT_PROTOCOL.md` mục 2, sau đó đọc `logs/STATE.md` và phiếu mới
> nhất trong `logs/handover/`. KHÔNG đọc lại toàn bộ tài liệu nếu phiếu đã chỉ rõ file cần đọc (tiết kiệm ngữ cảnh).

## Mục tiêu

Bộ phần mềm **quét tài liệu chuyên nghiệp, xử lý hoàn toàn trên thiết bị, dữ liệu chỉ ở thiết bị (mã hóa khi lưu)**
chạy trên **Android** (chỉ Android - chủ dự án 14/12/2026, ADR-0017; Windows, Linux, macOS, iOS dừng), đồng bộ trực
tiếp giữa các thiết bị qua mạng nội bộ (TsuLink) và sao lưu bằng tệp `.tsubak` - không tài khoản, không máy chủ
(ADR-0013). Chất lượng dò mép, làm phẳng trang, lọc ảnh và OCR tiếng Việt ngang hoặc hơn các app tham chiếu
(`docs/FEATURES.md`). Chi phí vận hành 0 đồng.

## Ràng buộc đã chốt với chủ dự án (18/11/2026)

| Mục | Quyết định |
| --- | --- |
| Tên sản phẩm / thư mục / repo | "TsuScan" / `~/projects/tsuscan` (đổi từ `tsu-scan` ngày 18/11/2026 cho khớp tên repo) / `tsumind-org/tsuscan` (Public) |
| Bảo vệ dữ liệu | Dữ liệu chỉ ở thiết bị, mã hóa khi lưu; OCR/AI trên thiết bị; mạng chỉ E1-E5 (`network-egress.json`); đồng bộ TsuLink nội bộ + `.tsubak` (ADR-0002, ADR-0013 thay ADR-0003 từ 04/12/2026) |
| Máy tính | ⏸ DỪNG (ADR-0017, 14/12/2026). Trước đó: nhập tệp, webcam, máy scan thật eSCL/SANE/WIA/TWAIN/ICA (ADR-0005) |
| Phát hành di động | Android miễn phí (GitHub Releases + F-Droid); iOS viết sẵn mã, chờ tài khoản Apple; iPhone tạm dùng PWA |
| Ngôn ngữ | Tiếng Việt (mặc định) + tiếng Anh, i18n từ ngày đầu (ADR-0006) |
| Thứ tự nền tảng | **Chỉ Android** (ADR-0017, chủ dự án 14/12/2026 - ngoại lệ ADR-0009 bộ quy ước, phiếu XD-0064). Trước đó: GĐ1 Android + Windows → GĐ2 Linux + Web/PWA → GĐ3 iOS + macOS |
| Giấy phép | AGPL-3.0-only (ADR-0004) |
| Tên miền / mã app | `scan.tsumind.com` / `com.tsumind.tsuscan`; gói `tsuscan`, winget `tsumind.TsuScan` (`NAMING_CONVENTION.md` mục 3.4, phiếu HD-0007) |
| Phân loại dữ liệu | **D3** (CCCD, hợp đồng, giấy tờ nhà đất, hồ sơ y tế) ⇒ rà soát bảo mật bắt buộc mỗi phase đụng dữ liệu |
| Chi phí | 0 đồng: GitHub Public (Actions, CodeQL, Releases), Cloudflare Pages cho website tĩnh; không máy chủ dữ liệu (ADR-0013) |

## Các phase

| # | Phase | Kết quả nghiệm thu |
| --- | --- | --- |
| P0 | Nền móng | Bộ quy ước, PLAN, ARCHITECTURE, FEATURES, ADR 0001-0006, repo GitHub + ruleset + CI khung (quy ước, gitleaks) |
| P1 | Lõi ảnh `crates/tsuscan-imaging` (Rust) | Dò mép cổ điển + chấm điểm tứ giác, nắn phối cảnh, tự xoay, bộ lọc (Tự động, Màu, Xám, Đen trắng Sauvola, Khử bóng, Bảng trắng), bộ ảnh mẫu có nhãn, IoU tứ giác trung bình ≥ 0,90, benchmark < 40 ms/khung 720p trên x86; CLI dev `tsuscan`; fuzz bộ giải mã ảnh |
| P2 | AI trên máy + OCR `crates/tsuscan-ml` | Suy luận ONNX bằng `tract` (Rust thuần, hợp F-Droid): phân đoạn tài liệu, làm phẳng trang cong, tách 2 trang sách, xóa ngón tay; OCR vi+en chọn bằng đo CER trên bộ mẫu tiếng Việt (ứng viên: PaddleOCR PP-OCR, VietOCR, Tesseract 5); bố cục (đoạn, bảng), hướng chữ; mô hình tải về có checksum + chữ ký |
| P3 | Tài liệu + xuất `crates/tsuscan-doc` | PDF có lớp chữ ẩn tìm được, PDF/A-2b, nén thông minh (JPEG thuần Rust thay MozJPEG, đen trắng CCITT G4, không JBIG2 - ADR-0008), PDF mật khẩu AES-256, DOCX/XLSX/TXT/Markdown/JPEG/PNG/WebP; nhập PDF/ảnh/HEIC; che thông tin xóa hẳn dữ liệu; chữ ký; đọc QR/mã vạch; fuzz bộ đọc PDF |
| P4 | Kho dữ liệu + mật mã `crates/tsuscan-vault` | SQLite mã hóa (SQLite3MultipleCiphers), lược đồ tài liệu/trang/thư mục/nhãn, FTS5 không dấu trên chữ OCR, tệp trang mã hóa luồng XChaCha20-Poly1305, phân cấp khóa + 24 từ khôi phục, HLC, vector đối chiếu `conformance/`, `docs/THREAT_MODEL.md` |
| P5 | Khung app Flutter `apps/app` | Cầu `flutter_rust_bridge`, build 5 đích + web, i18n vi/en, token thiết kế TsuMIND Sáng/Tối, điều hướng (Tài liệu · Quét · Tìm kiếm · Cài đặt), khóa app PIN/sinh trắc, thư viện tài liệu, thư mục/nhãn, tìm không dấu |
| P6 | Quét bằng camera (Android trước) | Xem trước dò mép thời gian thực, tự chụp khi ổn định, chụp loạt, chế độ Tài liệu/Sách/CCCD 2 mặt/Danh thiếp/Bảng trắng/Ảnh/QR, đèn, nhập từ thư viện; quyền tối thiểu; chạy thật trên máy Android qua adb |
| P7a | Tổ chức trang + thùng rác | Kho v2: thùng rác 30 ngày (khôi phục, tự dọn), xoay trang, chèn/sắp xếp/xóa trang, chuyển trang giữa tài liệu (mã hóa lại bằng DK đích), ghép/tách tài liệu; kính lúp khi kéo góc |
| P7b | Chú thích + chữ ký + che | Bút/đánh dấu/văn bản, chữ ký tay lưu sẵn (mã hóa trong kho), che xóa hẳn điểm ảnh + chữ OCR trong app |
| P7c | OCR trong app + thông minh | Đưa `tsuscan-ml` vào cầu (tải mô hình theo manifest, kiểm sha256/minisign), xem/sửa/chép chữ OCR, đặt tên thông minh, nhận diện loại giấy tờ (CCCD, hóa đơn), danh thiếp → vCard |
| S1 | Gia cố ngôn ngữ mạnh 5.2 (phiếu NN1) | Khoảng trống đối chiếu `LANGUAGE_SELECTION.md` 5.2 ngày 02/12/2026: (1) workflow fuzz định kỳ (lịch tuần + trước phát hành) chạy 5 đích `fuzz/` có sẵn, lưu kho ngữ liệu; (2) thêm đích fuzz `Layer::parse` (lớp chú thích P7b) và bộ đọc mới của P7c (kết quả QR/vCard, mô hình tải về); (3) bảng "phiên bản → tên thuật toán" cho phong bì v1, tệp luồng v1, khóa, lớp chú thích v1 trong ADR mới + `THREAT_MODEL.md` (crypto-agility, 5.2 điểm 6) và ghi theo dõi ML-KEM/ML-DSA cho bọc khóa đồng bộ P9; (4) Kotlin `allWarningsAsErrors` cho `apps/app/android` ở **PR riêng** sau khi 0 cảnh báo. Đã đạt (không cần làm): `forbid(unsafe_code)` workspace (ngoại lệ `tsuscan-ffi` mã FRB sinh, `api/` `deny`), `clippy -D warnings`, `cargo deny`, `flutter analyze --fatal-infos` + `strict-casts/inference/raw-types`, `THREAT_MODEL.md`, phong bì/luồng có số phiên bản |
| SYN1 | Dữ liệu chỉ ở thiết bị (phiếu SYN1 + NB1R) | Checklist ở mục "Phase SYN1" dưới bảng: ADR-0013 thay ADR-0003, `network-egress.json` + cổng 5f đạt, PLAN/ARCHITECTURE/THREAT_MODEL/FEATURES/README/SECURITY/AGENTS bỏ máy chủ + tài khoản |
| P8 | Sao lưu `.tsubak` (ADR-0013 mục 2.3, thay "máy chủ sync-api") | Crate `tsubak` (repo tsulink, ghim thẻ + commit, `cargo deny` cho phép nguồn) vào `tsuscan-ffi`; xuất toàn kho ra `.tsubak` định dạng mở (JSON + ảnh trang), mã hóa mặc định BẬT (tắt phải xác nhận); nhập = gộp theo id + HLC trong một giao dịch, sai mật khẩu/tệp hỏng ⇒ kho không đổi; tiến độ + hủy; nút "Xuất dữ liệu" ở Cài đặt; bộ đọc có giới hạn + đích fuzz; test `LOCAL_SYNC.md` mục 10 (xuất ⇒ nhập máy khác khớp từng byte, sai mật khẩu); quyết gỡ/giữ `KeyBackup`/24 từ (gỡ ⇒ cùng PR với `conformance/`); phiếu rà soát bảo mật |
| P9 | Đồng bộ TsuLink trong app (ADR-0013 mục 2.4, thay "đồng bộ qua máy chủ") | `tsulink` vào `tsuscan-ffi`, `RowStore` trên kho SQLite3MC + `FileProvider` tệp trang mã hóa; ghép đôi QR/so 6 số, mTLS ghim, chỉ địa chỉ nội bộ, chỉ nghe khi mở màn (10 phút), đòi mở khóa app; LWW theo HLC + bia mộ thắng; hội tụ MK giữa máy đã ghép đôi (giao thức + vector chốt trong phiếu rà soát); màn chung `tsumind_ui` (phiếu TL3); danh sách thiết bị xem/xóa, tự gỡ sau 180 ngày; Android `CHANGE_WIFI_MULTICAST_STATE` + `MulticastLock`, `local_network: true`; đủ test `LOCAL_SYNC.md` mục 10; 👤 thử thật Android ⇄ Android qua Wi-Fi (ADR-0017) |
| P10 | ⏸ DỪNG (ADR-0017, 14/12/2026) - Bản máy tính Windows. Máy scan thật thu về eSCL qua mạng trên Android, làm sau nếu chủ dự án cần | Bố cục desktop (kéo thả, phím tắt, nhiều cột), webcam, thư mục theo dõi, máy scan thật `crates/tsuscan-scanner` (eSCL mọi OS + Android, WIA 2.0, TWAIN 2.x 64-bit), CLI `tsuscan ocr/pdf`, menu chuột phải "OCR bằng TsuScan". SANE (Linux) sang GĐ2, ICA (macOS) sang GĐ3 - mã backend để sẵn sau `cfg`, không thêm job CI mới (5.3 điểm 3) |
| P11 | Website sản phẩm `scan.tsumind.com` (GĐ1) | `apps/site` Astro tĩnh trên Cloudflare Pages (token ADR-0003 bộ quy ước), bố cục đúng `docs/ARCHITECTURE.md` mục 8 (hero chạy thử trước/sau); đủ khối bắt buộc `PRODUCT_POLICY.md` 5.1 điểm 4 (hero có hình, tính năng, nền tảng + tải về ghi giai đoạn, bảo mật/riêng tư, FAQ, nhật ký phiên bản, `/privacy`, `/terms`, hệ sinh thái); điểm 5: LCP ≤ 2,5 s, JS ≤ 170 KB, CSP/HSTS/nosniff/`frame-ancestors 'none'`/Permissions-Policy, canonical, OG, sitemap, chỉ tiếng Việt (ADR-0021 bộ quy ước - không `hreflang`), JSON-LD `SoftwareApplication`; TypeScript `strict` + `noUncheckedIndexedAccess`, `astro check` cảnh báo = lỗi; thẻ ở `tsumind.com/apps`; xong trước P12. **Web/PWA `/app` (lõi Rust WASM, IndexedDB chỉ giữ bản mã) chuyển sang GĐ2** |
| DP-0003 | Cổng phiên bản + cập nhật một chạm (phiếu DP-0003, trước P12) | `APP_INTEGRITY.md` mục 2 + 2.6 + 2.7: kiểm bản kê có chữ ký, modal khoá bản cũ, huy hiệu vàng/đỏ, "Cập nhật ngay" tự tải + kiểm chữ ký + cài ngầm theo người dùng + mở lại (Android: kênh `github` PackageInstaller, kênh `play` mở Google Play - xong ở A2) + test năm ca (a)-(e); `app-integrity.json` (`install_scope: "per-user"`, `silent_update`, `update_gate`); dữ liệu đúng `docs/ARCHITECTURE.md` mục 7.1 (`INSTALL_LOCATIONS.md`), test đường dẫn ra `TsuMIND\TsuScan` |
| P12 | Phát hành + kênh cài | Release ký, SBOM, chứng thực nguồn gốc; APK (reproducible, metadata F-Droid); bộ cài Windows/Scoop/winget ⏸ (ADR-0017); dmg/brew/deb/rpm/AppImage ⏸ (ADR-0009 bộ quy ước, ADR-0012); trình cập nhật kiểm chữ ký; Release NHÁP + job VirusTotal dùng chung (`tsumind-org/.github` `virustotal.yml`), sạch mới công bố (phiếu AV1); khoá ký tự quản đầu tiên (updater, minisign mô hình) ghi vân tay vào `app-integrity.json`, đổi khoá/đổi tên sau này ⇒ tuyên bố liên tục khoá `docs/key-continuity/` (`DISTRIBUTION_TRUST.md` 2.1, phiếu DP-0005) (cần 👤 khóa ký Android). Giấy phép OFL của phông app (Inter, Lexend: `assets/fonts/*-LICENSE.txt`) đóng vào gói + đăng ký `LicenseRegistry` (rà PR #40). Job dựng bản ký phát hành KHÔNG bật `cache: gradle`/`actions/cache` (phụ thuộc tải sạch), cân nhắc `gradle/verification-metadata.xml` (rà PR cache Gradle) |
| P13 | Kiểm định bảo mật + 1.0 | Rà soát mô hình đe dọa, OWASP MASVS-L2, fuzz dài, ZAP cho API/web, đối chiếu Luật Bảo vệ dữ liệu cá nhân, Luật An ninh mạng và chính sách Google Play/Microsoft Store/App Store hiện hành; phát hành 1.0.0 |
| P14 | Kiểm thử thật đầu-cuối (phiên mới) | Agent điều khiển điện thoại qua adb + trình duyệt Edge/Playwright, chạy từng tính năng theo kịch bản `docs/E2E_SCENARIOS.md` (lập ở P13), ghi lỗi, sửa triệt để, lặp tới khi sạch |

Thứ tự phụ thuộc: P0 → P1 → P2 → P3 → P4 → P5 → P6 → P7 → SYN1 → S1 → P8 → **P11** → **A1 → A2 → A3 → A4** (bản thử nghiệm Android,
ADR-0016) → **AND1** (chỉ Android, ADR-0017) → P9 → P12 (bản ổn định Android đầu tiên, không còn chờ Windows) → P13 → P14. P10 ⏸.

> 05/12/2026 - chủ dự án duyệt: website (P11) làm NGAY sau P8, trước P9/P10, cho đúng thứ tự tuyệt đối Website → Windows →
> Android (bộ quy ước ADR-0009, `PRODUCT_POLICY.md` 5.1). Dựng + kiểm đủ trong repo không cần token; chỉ bước đưa lên mạng chờ
> 👤 token Cloudflare Pages (mục "Việc cần chủ dự án"). Ngày iOS/macOS trên trang KHÔNG tự ghi - hỏi chủ dự án (ADR-0009 mục 4).
Song song được (theo ranh giới `AGENTS.md` B.3): P2 ∥ P3 sau P1; S1 ∥ P8 sau SYN1.

Lý do thứ tự: toàn bộ thuật toán (P1-P4) nằm trong lõi Rust dùng chung, có test và bộ ảnh mẫu đo được, nên khi mở
rộng sang nền tảng mới chỉ thêm lớp giao diện/phần cứng, không viết lại logic ⇒ dữ liệu giữa các máy luôn khớp.
Android đi trước vì camera là luồng cốt lõi và phát hành miễn phí.

## Phase SYN1 - Dữ liệu chỉ ở thiết bị (phiếu `20261125-SYN1` + `20261202-NB1R`)

- [x] ADR-0013 (thay ADR-0003): bỏ máy chủ/tài khoản, đường mạng E1-E5, `.tsubak`, TsuLink, quy tắc xung đột, MK chung
- [x] `network-egress.json` khai đúng (E2 mô hình còn lệch `huggingface.co` - ghi ADR-0013 2.2 + AGENTS B.4); cổng 5f đạt
- [x] PLAN: mục tiêu, ràng buộc, P8 = `.tsubak`, P9 = TsuLink, việc chủ dự án
- [x] ARCHITECTURE, THREAT_MODEL, FEATURES, README, SECURITY, AGENTS (B.1, B.3, B.4, B.5) bỏ máy chủ + tài khoản
- [x] Phiếu trao đổi tới tsumind-ui-flutter (TL3: màn chung nhận giao diện trừu tượng cho app có lõi Rust riêng)
- [x] Kết quả phiếu SYN1 (hàng tsuscan) + NB1R; STATE

Tiêu chí: `./scripts/check-standards.sh` đạt (gồm 5f), không còn chữ "đồng bộ đám mây/máy chủ giữ bản mã/đăng nhập
tsudev" trong tài liệu công khai của repo (trừ ADR lịch sử), PR gộp. <!-- TMNC-EXCEPTION: trích nguyên văn tiêu chí đã đạt -->

## Phase S1 - Gia cố ngôn ngữ mạnh 5.2

- [x] Đích fuzz mới: `annotation_layer`, `ocr_blob`, `model_manifest` (tổng 9 đích), ngữ liệu mồi `fuzz/seeds/`
- [x] `scripts/fuzz.sh` + workflow `.github/workflows/fuzz.yml` (hằng tuần, chạy tay trước phát hành, PR đụng `fuzz/`)
- [x] ADR-0014: bảng phiên bản → thuật toán, theo dõi ML-KEM/ML-DSA cho P9; THREAT_MODEL mục 3.1
- [x] Sửa lỗi fuzz tìm ra: chữ ký lấn mép trang làm lớp chú thích không đọc lại được sau khi xoay; tràn số nguyên khi
  nắn tứ giác gần suy biến (`tsuscan-imaging`)
- [x] Kotlin `allWarningsAsErrors` cho `apps/app/android` (PR #24, 0 cảnh báo)

Tiêu chí: 9 đích fuzz chạy 0 lỗi, CI xanh, PR gộp (PR thêm workflow ⇒ chủ dự án duyệt).

## Phase P8 - Sao lưu `.tsubak` (ADR-0013 mục 2.3)

- [x] Mốc 1 - Lõi: `tsuscan-vault/src/backup` - mô hình JSON mở `data/tsuscan.json` (thư mục, tài liệu kèm thùng rác,
  trang, nhãn, gán nhãn, chữ ký - đủ bia mộ + HLC, xếp theo id ⇒ tất định) + `files/pages/<id>`, `files/signatures/<id>.png`
  (bản rõ); xuất qua `tsubak::write_file_with` (tiến độ + huỷ); nhập = kiểm toàn vẹn tham chiếu + giới hạn, gộp LWW-HLC
  trong MỘT giao dịch (bia mộ cục bộ không hồi sinh; bên thắng là bia mộ ⇒ xoá tệp sau commit), tệp mới ghi trước commit
  và xoá nếu lỗi; đồng hồ HLC quan sát HLC lớn nhất; kiểm chu trình thư mục sau gộp
- [x] Mốc 1 - Test `LOCAL_SYNC.md` mục 10: xuất A ⇒ nhập B rỗng ⇒ xuất B khớp từng byte; gộp LWW hai chiều; bia mộ;
  sai mật khẩu/tệp hỏng/tham chiếu hỏng ⇒ kho không đổi; huỷ giữa chừng; tệp ảnh đúng byte
- [x] Mốc 1 - Ghim `tsubak` (git `tsumind-org/tsulink` thẻ `v0.12.0` = `808c630`), `deny.toml` `allow-git` đúng nguồn
- [x] Mốc 2 - Cầu `tsuscan-ffi`: `backup_inspect`, `backup_export`, `backup_import` (luồng tiến độ, thẻ huỷ, lỗi có mã)
- [x] Mốc 2 - Đích fuzz `backup_json` (bộ đọc mô hình + kiểm hợp lệ) + ngữ liệu mồi
- [x] Mốc 3 - App: Cài đặt ⇒ "Xuất dữ liệu" / "Nhập dữ liệu": bộ chọn tệp HĐH, mật khẩu ≥ 10 ký tự (nhập 2 lần), tắt mã
  hoá phải qua hộp xác nhận "ai có tệp sẽ đọc được giấy tờ", tiến độ + huỷ, thông báo lỗi tiếng Việt; test widget
- [x] Mốc 4 - Quyết `KeyBackup`/24 từ: GỠ (`.tsubak` có KDF riêng, không máy chủ ⇒ không dùng lại được) cùng vector
  `conformance/` + `verify_libsodium.py` liên quan trong CÙNG PR; ADR-0015; ADR-0014 bảng thuật toán
- [x] Mốc 4 - Phiếu rà soát bảo mật P8 (`docs/security-reviews/20261205-p8-tsubak.md`), THREAT_MODEL, FEATURES, STATE
- [x] Nguồn/đích luồng: khi `tsubak` có nguồn đọc theo hàm + đích nhận theo hàm (phiếu XD gửi tsulink) ⇒ bỏ trần bộ nhớ
  tạm `MAX_BACKUP_PLAIN_BYTES` (bản đầu nạp ảnh vào RAM, không ghi bản rõ tạm ra đĩa)
  - 06/12/2026: tsulink PHÁT HÀNH `v0.13.0` (thẻ ⇒ commit `af85e4c`, XD-0014 đã đóng) - HẾT CHẶN, làm ở PR riêng `feat/p8-tsubak-luong`. PR riêng: ghim thẻ, nhập qua
    `read_file_into` + `Sink` cộng dồn `EntryInfo.size` trong `begin` ⇒ chặn bom nén trước byte đầu; xuất qua `write_file_from` + `Input`
  - 08/12/2026 (PR #34): ghim `af85e4c`; xuất = nguồn `VaultInput` giải mã đúng một tệp mỗi lần mở; nhập = đích `Staging` (trần theo loại
    ở `begin`, tệp tạm mã hoá khoá RAM `st|`); bỏ `MAX_BACKUP_PLAIN_BYTES`. Phiếu `docs/security-reviews/20261208-p8-tsubak-luong.md`
- [x] Theo rà độc lập PR #29: trần xuất tính cả JSON mô hình + khung `.tsubak` (khớp trần nhập, kho sát 512 MiB phải nhập lại được)
- [x] Theo rà độc lập PR #29: dọn tệp mã hoá mồ côi (xoá lỗi sau commit) khi mở kho; báo số thư mục bị phá vòng trong `MergeReport`
  - 08/12/2026 (PR #34): xuất gọi `Model::validate` + chừa lề bản kê, kho áp trần tên/OCR khi ghi; `Vault::sweep_orphans` lúc mở kho (không bản
    ghi + cũ hơn 24 giờ); `MergeReport.cycles_broken` hiện trong thông báo nhập. Gốc `tsubak` lệch trần ⇒ phiếu `LO-0025` ở tsulink

Tiêu chí: `cargo test --workspace`, `clippy -D warnings`, `cargo deny`, `flutter analyze --fatal-infos`, `flutter test`,
fuzz `backup_json` 0 lỗi, cổng quy ước đạt, phiếu rà soát bảo mật, PR gộp.

## Phase P11 - Website sản phẩm `scan.tsumind.com`

Bố cục: `docs/ARCHITECTURE.md` mục 8. Mã: `apps/site` (Astro 7 tĩnh, lớp nền chung với các website sản phẩm TsuMIND).

- [x] Khung Astro + lớp nền chung (token `.standards/tokens`, `theme.js`, đầu/chân trang, khối hệ sinh thái, phông tự lưu trữ) - 08/12/2026
- [x] Trang chủ 9 khối; hero chạy thử trước/sau (ảnh mẫu giả, "sau" do `tsuscan-cli scan` tạo, lớp chữ chọn được), ô tìm thử không dấu,
  thẻ tình huống, sơ đồ "Ảnh không rời máy", nền tảng theo ADR-0009 (chưa phát hành) - 08/12/2026
- [x] `/privacy/` (URL chính sách của hồ sơ Play), `/terms/`, `/bao-mat/`, `/nhat-ky/`, 404, `sitemap.xml`, `robots.txt`, `security.txt`,
  JSON-LD `SoftwareApplication`, `_headers` (CSP không `unsafe-inline`, HSTS, nosniff, `frame-ancestors 'none'`, Permissions-Policy) - 08/12/2026
- [x] Cổng CI `website.yml`: build + check-dist, npm audit, thương hiệu khớp `assets/brand/dist`, a11y (axe WCAG 2.2 AA), giao diện, bản chạy
  thử, ngân sách tốc độ, bố cục 320-3840 px - 08/12/2026
- [x] 👤 Environment `production` (chỉ nhánh `main`) + secret `CLOUDFLARE_API_TOKEN` (Pages · Edit) và `CLOUDFLARE_ACCOUNT_ID`, biến repo
  `WEBSITE_DEPLOY=1`; dự án Pages `tsuscan` do CI tạo ở lượt deploy đầu (PR #38) - 08/12/2026
- [x] Deploy production trả 200 ở `tsuscan.pages.dev` (header CSP/HSTS đúng); phiếu WEB-0011 gửi website chính (thẻ "Sắp có") - 08/12/2026
- [x] CI tự gắn `scan.tsumind.com` vào dự án Pages (bước deploy, token Pages sẵn có, chạy lại an toàn) - 08/12/2026
- [x] Job deploy kiểm hạn khoá deploy qua API xác minh Cloudflare (chỉ siêu dữ liệu): hết hạn ⇒ dừng, <= 14 ngày/không hạn ⇒ cảnh báo;
  ghi sổ hạn máy (`so-han.py`) - 09/12/2026
- [x] `scan.tsumind.com` trả 200 (chủ dự án tạo CNAME `scan` → `tsuscan.pages.dev` proxied; Pages `active`, run 48149159520; đủ CSP/HSTS)
  ⇒ phiếu WEB-0013 "ra mắt" gửi website chính; XD-0031 đề nghị đóng - 09/12/2026
- [x] Lớp bản sắc `tokens/products/scan.json` (HD-0060, bộ quy ước v13.59.0) ⇒ sync ⇒ website (màu + tiêu đề Lexend tự lưu trữ) và
  app (`tool/gen_tokens.dart` gộp màu nhấn + bo góc `mem` + `TsFont.display`, test `theme_identity_test.dart`) - 08/12/2026

Tiêu chí: mọi cổng `website.yml` xanh; trang production trả 200; `/privacy/` khớp `docs/store/IDENTITY.md` mục 3.

## Phase A1 - Khoá ký + Environment `release` (ADR-0016)

Ngoại lệ thứ tự nền tảng chủ dự án duyệt 09/12/2026: bản thử nghiệm Android trước Windows. Chủ dự án ủy quyền agent tạo hai khoá.

- [x] ADR-0016 + PLAN (A1-A4) + AGENTS B.4 + phiếu `XD` báo bộ quy ước - 09/12/2026
- [x] Phiếu HD-0018 chỉ tiếng Việt (PR #51) - 09/12/2026
- [x] `scripts/tao-khoa-updater.sh` + `scripts/tao-keystore-android.sh` (mẫu tsutmylink, chế độ `--uy-quyen` giữ bản rõ tạm 700/600 ở
  `~/.config/tsumind/tsuscan-ky/`) + `scripts/sao-luu-khoa-ky.sh` (👤 `age -p` ra ổ ngoài rồi xoá bản rõ) - 09/12/2026
- [x] 👤 Chạy cả hai (agent chạy `--uy-quyen` bị bộ phân loại quyền chặn ⇒ chủ dự án tự chạy chế độ thường có `age -p`, 09/12/2026;
  sao lưu `/mnt/e/tsudev-sao-luu/khoa-ky/tsuscan-{apk,updater}-2026.age` + bản chép ổ G:): Environment `release` (chỉ thẻ `v*`, người duyệt), secret `TSUSCAN_UPDATER_KEY`, `TSUSCAN_APK_*`; <!-- TMNC-EXCEPTION: tên thư mục sao lưu thật trên ổ E: -->
  ghim `data/updater/jwks.json` (`tsuscan-updater-2026`) + `data/android/apk-signing-cert.sha256` (`49dbe734…45b0`); khoá không hạn ⇒
  không ghi sổ hạn. Ghim vào mã app (`keys.rs`) ở A2
- [x] Phiếu `WEB-0016` tới website chính (09/12/2026): đăng ký `tsuscan` trong bản kê `versions.json` + token nâng `latest` (Environment `versions`)

Tiêu chí: hai secret có trong Environment `release` (chỉ kiểm tên), vân tay ghim trong repo, không giá trị nào lọt ra log/tệp git.

## Phase A2 - Cổng phiên bản + cập nhật một chạm Android (DP-0003 phần Android)

Chép + đổi tên từ tsutmylink (`crates/tmylink-core/src/integrity/*`, `api/integrity.rs`, `services/update_gate.dart`,
`features/update/*`, Kotlin `PackageInstaller`) - giữ nguyên mọi bước kiểm, không rút gọn.

- [x] Crate `tsuscan-integrity`: bản kê + `.sig` (JWS tách, Ed25519 `verify_strict`, khoá ghim
  `tsu-versions-2026` + `2026b`), giới hạn cỡ, cửa sổ 7 ngày, chống phát lại, đệm; mô tả gói + `.sig` khoá updater; tải có giới hạn,
  chuyển hướng chỉ tới `github.com`/`objects.githubusercontent.com`; test (a)-(f) mục 2.7 + `integrity.rs`
  (09/12/2026; TLS `aws-lc-rs` + X25519MLKEM768 như tsulink ADR-0009, không `ring`)
- [x] Đích fuzz cho bộ đọc bản kê và mô tả gói (`verify`, `verify_descriptor`, `Version::parse`) trong `fuzz/`: `version_manifest`
  (40 319 lượt/120 s), `update_descriptor` (25 051 lượt/120 s), 0 lỗi (10/12/2026)
- [x] Cầu FRB + Dart (kèm dựng chéo Android của `aws-lc-sys` khi `tsuscan-ffi` nối crate, đo cỡ `.so`): modal khoá bản cũ, huy hiệu vàng/đỏ (mục 2.6, biểu tượng `templates/update-badge/`), modal bản không chính thức,
  nút "Cập nhật ngay" (KHÔNG modal xác nhận - luồng cập nhật một chạm, `PRODUCT_POLICY` 3.9 điểm 3; URL mở trình duyệt/cửa hàng vẫn qua danh sách trắng ghim trong mã - HD-0102), `resume_route`; `test/update_gate_test.dart` (bản cũ thấy modal)
  (10/12/2026: `flutter test` 107/107, `cargo test` + clippy sạch; `.so` arm64 đã strip 24 165 528 → 28 305 304 byte, +4,1 MB, NDK 28
  không cần cmake/NASM; huy hiệu ở mục Cài đặt của khung chính; kênh Kotlin `com.tsumind.tsuscan/update` + `/guard` làm ở mục kế)
- [x] Android: flavor `github`/`play`, `REQUEST_INSTALL_PACKAGES` chỉ `src/github`, Kotlin chọn `arch` + so chứng thư + `PackageInstaller`
  (test JVM); cổng quyền CI tách theo flavor; R8 (`isMinifyEnabled`; lõi gọi qua `dart:ffi` nên không cần quy tắc FRB) - APK release dựng được, có `libtsuscan_ffi.so`
  (10/12/2026: APK `githubRelease` arm64 52 139 068 byte, có lõi Rust; test JVM 6/6; quyền manifest gộp đúng theo flavor)
- [x] `app-integrity.json` (`platforms: ["android"]`, `install_scope: "sandbox"`, `silent_update: true`, `update_gate`), `network-egress.json`
  thêm E1 bản kê + E2 Release; phiếu rà soát `docs/security-reviews/<ngày>-a2-cong-phien-ban.md`

Tiêu chí: `cargo test`, `flutter test`, cổng 5e/5f ĐẠT; "Bản cũ mở lên có thấy yêu cầu cập nhật không?" - có, kèm test.

## Phase A3 - Workflow phát hành Android + mô hình OCR lên Release

- [x] `release.yml` (viết 11/12/2026, PR `feat/a3-release-android`; chạy thật khi đẩy thẻ - 👤 duyệt Environment `release`): thẻ `v*` ⇒ kiểm thẻ/`versionCode` ⇒ test cổng ⇒ dựng 2 APK không bí mật ⇒ job ký (Environment `release`, `apksigner`
  v2+v3, đối chiếu vân tay ghim, ký mô tả gói) ⇒ SBOM + `attest-build-provenance` ⇒ Release NHÁP (Pre-release khi `-beta`) + VirusTotal
  dùng chung ⇒ sạch mới công bố; không `cache: gradle` ở job phát hành
- [ ] (12/12/2026) Kênh `play` trong bản kê: `nang-ban-ke.py` BỎ QUA kênh cửa hàng ⇒ chưa có cơ chế nâng `latest`; chờ pipeline Play (Phase ⏰ Play Console) tự xác nhận bản đã phát 100% rồi gọi API nâng
- [x] `app-integrity.json`: `update_gate.since` = `26.12.1101` (app đã nâng `26.12.1101+26121101`; đổi ngày thẻ ⇒ đổi cả hai)
- [x] `kenh-phat-hanh.yml` + `version_raise` trong `app-integrity.json` (12/12/2026; không cần job `nang-latest` trong `release.yml` vì bản ổn định luôn nháp, chủ dự án công bố ⇒ kích hoạt `release: published`). CÒN 👤/phiên điều phối: Environment `versions` + secret `TSU_VERSIONS_TOKEN` (`dat-versions-env.sh`) trước khi công bố bản ổn định đầu
- [x] Mô hình OCR (Release `models-v1` đã tạo 11/12/2026, sha256 khớp manifest): Release `models-v1` (tải từ HF một lần, kiểm sha256 manifest), đổi `url`, bỏ `huggingface.co` khỏi `update_hosts`;
  `model_download.dart` chỉ chuyển hướng trong danh sách máy đã khai + test
- [x] Giấy phép OFL phông (Inter, Lexend) đăng ký `LicenseRegistry`

Tiêu chí: Release thử `v26.12.DDNN-beta.1` công bố, 2 APK ký đúng vân tay, VirusTotal sạch, chứng thực nguồn gốc kiểm được bằng `gh attestation verify`.

## Phase A4 - Tải về trên website + cài thật trên điện thoại

- [x] `apps/site`: khối Tải về - nút APK arm64 (+ universal), dung lượng, SHA-256, vân tay chứng thư, hướng dẫn "cho phép cài từ nguồn này",
  nhãn "Bản thử nghiệm"; nhật ký phiên bản; `/privacy/` thêm E1/E2 (kiểm bản kê, tải bản cập nhật)
- [x] Phiếu `WEB` tới website chính (WEB-0028 đóng 11/12; WEB-0031 logo đổi lề 12/12)
- [ ] Chạy thử APK release có R8: mở kho, khoá sinh trắc, quét, xuất `.tsubak`; "Cập nhật ngay" trên máy Android 8/9 (máy ảo) và
  khi rời màn xác nhận cài. 13/12/2026 trên máy ảo `a9` (Android 9 x86_64), APK universal `v26.12.1101-beta.1` đã ký, sha256 khớp
  `SHA256SUMS.txt`: ĐẠT mở kho, tạo tài liệu, thêm trang từ ảnh (ảnh tổng hợp `testdata/edges/0001.jpg`), xuất `.tsubak` có mật khẩu
  (`encrypted: true`, Argon2id 64 MiB/3, payload `TS01` không lộ ảnh/chữ), khoá PIN (sai ⇒ báo lỗi, đúng ⇒ vào, dữ liệu còn sau khi tắt
  hẳn app), mục sinh trắc tự xám khi máy chưa cài sinh trắc. Sinh trắc (13/12, chiều): máy ảo đã đăng ký vân tay vẫn báo "chưa cài" -
  `androidx.core` >= 1.18 làm rỗng `FingerprintManagerCompat` mà `androidx.biometric 1.1.0` dùng trên API <= 28 (AKB ISS-20261213-1340-db0c) ⇒
  ép `androidx.biometric 1.4.0` + chữ tiếng Việt cho hộp sinh trắc (PR `fix/a4-sinh-trac-android9`, phiếu
  `docs/security-reviews/20261213-a4-sinh-trac-android9.md`); bản debug x86_64: vân tay đúng vào, vân tay lạ bị từ chối, huỷ ⇒ về PIN.
  OCR + camera (13/12, beta.1 release): tải mô hình từ Release `models-v1` (48 MB, qua SHA-256) ĐẠT; nhận dạng trang mẫu tổng hợp
  (`synth-ocr`, Be Vietnam Pro) chỉ lệch 2 chỗ ở đoạn đầu ("quý III" → "quý II", mất dấu chấm), gợi ý tên + "Đổi tên" chạy, tìm không dấu
  "nghi phep" ra đúng tài liệu; camera giả lập: xin quyền, xem trước + dò mép trực tiếp, chụp tay → duyệt trang → lưu ĐẠT (tự chụp không bắt
  vì cảnh giả lập luôn động - đúng thiết kế). Sinh trắc trên release R8 (x86_64 kênh `play`, máy ảo API 28) ĐẠT.
  **13/12/2026 tối - `v26.12.1301-beta.2`** (PR #73 nâng phiên bản; chủ dự án duyệt Environment `release`; ký + VirusTotal sạch ⇒ tự công bố
  Pre-release): Galaxy M32 Android 13 qua USB (adb Windows `C:\Users\tsumind\tools\platform-tools`, có chữ ký Google): APK arm64 SHA-256 + vân tay
  chứng thư khớp; cài đè beta.1 → beta.2 GIỮ dữ liệu; khoá PIN + sinh trắc bản ký thật ĐẠT (hộp tiếng Việt, vân tay đúng vào, "Dùng mã PIN", PIN sai
  báo + vẫn khoá, PIN đúng vào; logcat 0 FATAL); khoá app đã tắt lại. CÒN: "Cập nhật ngay" - bản kê phiên bản (`MANIFEST_URL`, `crates/tsuscan-integrity/src/lib.rs`)
  chưa có mục `tsuscan` (phiếu XD-0056 MỞ, cần phiên điều phối bộ quy ước), app không thấy bản mới.
- [ ] 👤 cắm điện thoại: cài từ website, chạy P7a/P7b/P7c (phiếu `20261124-08`), thử "Cập nhật ngay" khi có `-beta.2` - 13/12: M32 cắm USB, beta.2 cài đè + khoá sinh trắc ĐẠT; "Cập nhật ngay" chờ XD-0056

Tiêu chí: tải APK từ `scan.tsumind.com` cài được trên Galaxy M32, mở kho, chụp + OCR chạy.

## Phase P12 - Bản chính thức Android đầu tiên `26.12.1402`

Chủ dự án 14/12/2026: "phát hành bản Android hoàn chỉnh" ⇒ làm P12 trước P9 (TsuLink sang bản sau, app dùng được trọn vẹn khi chưa có đồng bộ).

- [x] PR nâng `26.12.1401+26121401` + ghi chú phát hành phân biệt bản chính thức/thử nghiệm (`release.yml`) + CHANGELOG - PR #83 ĐÃ GỘP (làn C, rà độc lập opus ĐẠT CÓ ĐIỀU KIỆN, đã đáp ứng)
- [x] Thử P7a trên Galaxy M32 bằng beta.2 (14/12): đạt hết; lộ lỗi SnackBar "Hoàn tác" không tự ẩn (Flutter 3.47 `persist` mặc định) ⇒ huỷ run
  49290970430 của thẻ `v26.12.1401` (chưa ký, chưa có Release; thẻ giữ nguyên - không xoá thẻ), sửa + test hồi quy, phát hành `26.12.1402`
- [x] Thẻ `v26.12.1402` ⇒ `release.yml` (run 49321300071; job dựng APK chạy lại 1 lần vì tải NDK đứt) ⇒ Release NHÁP: 2 APK ký v2+v3 đúng vân tay
  `49dbe734…45b0`, versionCode 26121402, SHA256SUMS khớp, `gh attestation verify` đạt, VirusTotal 0/73
- [x] Công bố bản nháp 14/12/2026 23:51 (chủ dự án uỷ quyền agent chọn phương án, 15/12) ⇒ `kenh-phat-hanh.yml` (run 49340172991) nâng
  `tsuscan.github.latest = 26.12.1402`; kênh `play` bỏ qua đúng thiết kế
- [x] Website "Bản chính thức" + SHA-256 thật: PR #85 ĐÃ GỘP, deploy xong (link tải 200); phiếu WEB-0039 → website chính; KN-0060 → bộ quy ước
- [x] Thử "Cập nhật ngay" trên Galaxy M32 (15/12/2026 00:46): beta.2 mở ⇒ modal khoá "Cần cập nhật ứng dụng" (26.12.1402) ⇒ "Cập nhật ngay" ⇒ tải +
  kiểm ⇒ hộp xác nhận của Android ⇒ cài đè; mở lại: 26.12.1402, giữ nguyên dữ liệu, hết modal, logcat 0 crash
- [ ] **Tự mở lại sau cập nhật** (APP_INTEGRITY 2.7.2 `MUST`, phiếu HD-0214, chủ dự án 15/12/2026): bản 1402 cài xong đóng về màn hình
  chính. Sửa (nhánh `feat/p12-tu-mo-lai-sau-cap-nhat`):
  - [x] Kết quả phiên `PackageInstaller` gửi tới `InstallResultActivity` (trong suốt, không export) qua `PendingIntent.getActivity` ⇒ hệ
    thống mở được activity trong tiến trình bản mới ⇒ `Relaunch.openIfSelfUpdated`; dự phòng `PackageReplacedReceiver`
    (`MY_PACKAGE_REPLACED`). `UpdateRules.shouldRelaunch`: chỉ khi bên cài là chính app, vừa cập nhật <= 5 phút, đúng một lần
    (`MainActivity.onCreate` đánh dấu); receiver cũ giữ cho phiên do bản <= 1402 mở.
  - [x] Mở đúng chỗ: `resume_route` lưu thêm tài liệu đang mở (chỉ khi thuộc mục đang hiện); `HomeShell` mở lại nếu tài liệu còn.
  - [x] Test JVM `tuMoLaiChiKhiChinhAppVuaTuCapNhat` + 2 widget test `resume_route` (đã thử phá mã ⇒ đỏ).
  - [ ] Thử thật trên M32: APK thử A ⇒ cập nhật một chạm lên B ⇒ tự mở lại đúng tài liệu; khai `update_gate.relaunch` (`device_check`)
  - [ ] Thử thật đường từ bản cũ: APK thử dựng từ mã 1402 ⇒ cập nhật lên B. Phiên cài do bản cũ mở gửi kết quả tới `InstallResultReceiver`
    (broadcast) ⇒ Android 10+ có thể chặn mở từ nền ⇒ ghi kết quả (đạt / giới hạn chỉ ở lần nâng đầu tiên từ 1402)
  - [ ] Phát hành bản vá chứa sửa này
- [ ] Ghi nhận thêm: trước hộp xác nhận, app mở trang "Cài đặt ứng dụng không xác định" dạng DANH SÁCH dù quyền đã bật (kiểm lại
  `canRequestPackageInstalls()` lúc chạy trên Samsung)

Tiêu chí: Release `v26.12.1402` công bố (không Pre-release), bản kê có `tsuscan` = `26.12.1402`, website cho tải bản chính thức.

## Phase AND1 - Chỉ Android, dừng Windows (ADR-0017)

Chủ dự án 14/12/2026: "TsuScan không cần phiên bản Windows - tập trung hoàn thiện app Android".

- [x] ADR-0017 (ngoại lệ thứ tự ADR-0009 bộ quy ước; thay ADR-0016 mục 2 điểm 1 + phần Windows của ADR-0012)
- [x] Gỡ `.github/workflows/app-platforms.yml` (job `windows`); giữ mã `apps/app/windows/`
- [x] AGENTS B.1/B.4, ARCHITECTURE mục 7 + 8, PLAN (P10 ⏸, thứ tự, huy hiệu C4-C7), README, FEATURES, ghi chú phát hành `release.yml`
- [x] Website: bỏ nền tảng Windows "Sắp có", khối "Máy scan trên Windows", câu hỏi + `operatingSystem`; quyền riêng tư/bảo mật bỏ đoạn Windows
- [x] Phiếu XD-0064 → bộ quy ước (ngoại lệ ADR-0009); phiếu WEB → website chính (thẻ TsuScan: chỉ Android)

Tiêu chí: `check-standards.sh` + website build + 5 cổng website + CI xanh; không còn hứa hẹn bản Windows ở tài liệu công khai/website.

## Phase ⏰ Play Console (sau 25/12/2026) - phiếu `DP-0010.tsuscan`

Lần nộp đầu `com.tsumind.tsuscan` (chưa có app trên Play). KHÔNG gửi/tạo/sửa gì trên Play Console trước 26/12/2026; bản Android sẵn sàng
sớm ⇒ GitHub Releases. Mở Phase khi P11 + P12 xong và chủ dự án cho ngày (`STORE_SUBMISSION.md` 4.1.1).

- [x] Hồ sơ `docs/store/IDENTITY.md` + `docs/store/google-play.md` theo hành vi thật (không tài khoản, không thu thập dữ liệu) - 08/12/2026
- [ ] Báo trước 👤 (app, thẻ, danh sách thay đổi, thời lượng) và chờ xác nhận
- [ ] Đối chiếu lại hồ sơ với manifest gộp của AAB release + trang trợ giúp Google (ghi ngày đối chiếu từng mục)
- [ ] Điền theo bảng; trước "Gửi để xem xét" tóm tắt cho 👤 và chờ đồng ý; ghi `logs/store/google-play.md` + STATE

Tiêu chí: hồ sơ khớp bản gửi, thử nghiệm kín đủ người/ngày theo quy định hiện hành, bản được duyệt.

## Kế hoạch huy hiệu

Theo `CERTIFICATION.md` mục 3 (phiếu HH1). App Android + website ⇒ C1-C3, C8, C9; C4-C7 (Windows) ⏸ theo ADR-0017; C10/C11 không áp dụng.

| Mã | Huy hiệu | Trạng thái | Hồ sơ | Hạn | Người làm |
| --- | --- | --- | --- | --- | --- |
| C1 | OpenSSF Best Practices | chưa - soạn hồ sơ, đạt mọi MUST rồi mới nộp | `docs/certification/openssf-best-practices.md` | trước P12 | agent, 👤 đăng nhập |
| C2 | OpenSSF Scorecard | đang chạy (`scorecard.yml`); 2 cảnh báo ruleset thật chờ phiên điều phối | `.github/workflows/scorecard.yml` | liên tục | agent |
| C3 | Chữ ký + chứng thực bản phát hành | chưa (chưa có Release) | `docs/PLAN.md` P12 | P12 | agent (CI) |
| C4 | Microsoft Store | ⏸ dừng cùng Windows (ADR-0017) | `docs/certification/microsoft-store.md` | sau P12 | 👤 + agent |
| C5 | winget / Scoop | ⏸ dừng cùng Windows (ADR-0017) | P12 | P12 | agent (CI) |
| C6 | Ký mã Windows (SignPath Foundation) | ⏸ dừng cùng Windows (ADR-0017) | - | sau 1.0 | 👤 |
| C7 | Microsoft WDSI báo nhầm | ⏸ dừng cùng Windows (ADR-0017) | - | - | agent, 👤 đăng nhập |
| C8 | Google Play Console | chưa - Phase ⏰ Play Console | `docs/store/google-play.md` | sau 25/12/2026 | 👤 + agent |
| C9 | Search Console + Bing (Domain `tsumind.com`) | chưa - website P11 có sitemap/robots/JSON-LD | `apps/site` | khi ra mắt website | phiên điều phối + agent |
| C10 | Nhãn hiệu | không áp dụng: có phí (nguyên tắc chi phí 0) | - | - | - |
| C11 | Quyền tác giả | không áp dụng: có phí (nguyên tắc chi phí 0) | - | - | - |

## Chỉ tiêu chất lượng (đo bằng CI, không ước lượng)

| Chỉ tiêu | Ngưỡng |
| --- | --- |
| IoU tứ giác dò mép (bộ mẫu `testdata/edges`) | ≥ 0,90 trung bình, ≥ 0,80 ở 95% ảnh |
| CER OCR tiếng Việt in (bộ mẫu `testdata/ocr-vi`) | ≤ 3% |
| Độ phủ test lõi Rust | ≥ 85% dòng |
| Thời gian dò mép xem trước trên Android tầm trung | ≤ 33 ms/khung (30 fps) |
| Kích thước APK (mỗi ABI, chưa gồm mô hình tải thêm) | ≤ 40 MB |
| Cảnh báo `cargo clippy -D warnings`, `flutter analyze --fatal-infos` | 0 |

## Việc cần chủ dự án (không tự làm được)

- Token Cloudflare Pages cho website (P11) theo ADR-0003 bộ quy ước (tầng 1 `cloudflare-tsumind-pages.env` hoặc CI tầng 0).
  Không còn token Workers/D1/R2 hay client OIDC: ADR-0013 bỏ máy chủ đồng bộ và tài khoản.
- Thử thật đồng bộ TsuLink Android ⇄ Android cùng Wi-Fi (P9) - cần 2 điện thoại.
- Khóa ký Android giữ ngoại tuyến → secret Environment `release` (P12). Duyệt Environment `packages` khi phát hành APT.
- Duyệt logo riêng (`BRAND_ASSETS.md` mục 15) - đã có logo riêng từ 04/12/2026.
- Điện thoại Android bật gỡ lỗi USB/không dây cho P6 và P14.
- Tùy chọn: tài khoản Apple Developer (99 USD/năm) nếu muốn lên App Store.
