# KẾ HOẠCH TỔNG - Tsu Scan

> Mỗi phase = **một phiên làm việc**. Cuối phase: cập nhật `logs/STATE.md`, viết phiếu `logs/handover/`,
> nhả khóa `logs/LOCKS.md`, dừng mọi Monitor/tiến trình nền, cây làm việc sạch, rồi đóng phiên.
> Phiên mới mở bằng khối lệnh ở `.standards/docs/AGENT_PROTOCOL.md` mục 2, sau đó đọc `logs/STATE.md` và phiếu mới
> nhất trong `logs/handover/`. KHÔNG đọc lại toàn bộ tài liệu nếu phiếu đã chỉ rõ file cần đọc (tiết kiệm ngữ cảnh).

## Mục tiêu

Bộ phần mềm **quét tài liệu chuyên nghiệp, xử lý hoàn toàn trên thiết bị, mã hóa đầu-cuối (E2EE)** chạy trên Android,
iOS, Windows, macOS, Linux và web (PWA tại `https://tsuscan.tsudev.com/app`), đồng bộ giữa các thiết bị cùng tài khoản
TsuDEV. Chất lượng dò mép, làm phẳng trang, lọc ảnh và OCR tiếng Việt ngang hoặc hơn các app tham chiếu
(`docs/FEATURES.md`). Chi phí vận hành 0 đồng.

## Ràng buộc đã chốt với chủ dự án (18/11/2026)

| Mục | Quyết định |
| --- | --- |
| Tên sản phẩm / thư mục / repo | "Tsu Scan" / `~/projects/tsuscan` (đổi từ `tsu-scan` ngày 18/11/2026 cho khớp tên repo) / `tsumind-org/tsuscan` (Public) |
| Bảo vệ dữ liệu | E2EE, máy chủ chỉ giữ bản mã; OCR/AI chạy trên thiết bị, không gửi ảnh ra ngoài (ADR-0002, 0003) |
| Máy tính | Đầy đủ: nhập tệp, webcam, **điều khiển máy scan thật** eSCL/SANE/WIA/TWAIN/ICA (ADR-0005, agent tự chọn theo ủy quyền) |
| Phát hành di động | Android miễn phí (GitHub Releases + F-Droid); iOS viết sẵn mã, chờ tài khoản Apple; iPhone tạm dùng PWA |
| Ngôn ngữ | Tiếng Việt (mặc định) + tiếng Anh, i18n từ ngày đầu (ADR-0006) |
| Thứ tự nền tảng | Theo giai đoạn (`LANGUAGE_SELECTION.md` 5.3, thay thứ tự ADR-0001 mục 5 từ 02/12/2026): GĐ1 Android + Windows → GĐ2 Linux + Web/PWA → GĐ3 iOS + macOS; cổng chuyển ở `docs/ARCHITECTURE.md` mục 7 |
| Giấy phép | AGPL-3.0-only (ADR-0004) |
| Tên miền / mã app | `tsuscan.tsudev.com` / `com.tsudev.tsuscan`; gói `tsudev-tsuscan`, winget `tsudev.TsuScan` |
| Phân loại dữ liệu | **D3** (CCCD, hợp đồng, giấy tờ nhà đất, hồ sơ y tế) ⇒ rà soát bảo mật bắt buộc mỗi phase đụng dữ liệu |
| Chi phí | 0 đồng: GitHub Public (Actions, CodeQL), Cloudflare Workers/D1/R2 gói miễn phí, hạn mức đồng bộ 1 GB/tài khoản |

## Các phase

| # | Phase | Kết quả nghiệm thu |
| --- | --- | --- |
| P0 | Nền móng | Bộ quy ước, PLAN, ARCHITECTURE, FEATURES, ADR 0001-0006, repo GitHub + ruleset + CI khung (quy ước, gitleaks) |
| P1 | Lõi ảnh `crates/tsuscan-imaging` (Rust) | Dò mép cổ điển + chấm điểm tứ giác, nắn phối cảnh, tự xoay, bộ lọc (Tự động, Màu, Xám, Đen trắng Sauvola, Khử bóng, Bảng trắng), bộ ảnh mẫu có nhãn, IoU tứ giác trung bình ≥ 0,90, benchmark < 40 ms/khung 720p trên x86; CLI dev `tsuscan`; fuzz bộ giải mã ảnh |
| P2 | AI trên máy + OCR `crates/tsuscan-ml` | Suy luận ONNX bằng `tract` (Rust thuần, hợp F-Droid): phân đoạn tài liệu, làm phẳng trang cong, tách 2 trang sách, xóa ngón tay; OCR vi+en chọn bằng đo CER trên bộ mẫu tiếng Việt (ứng viên: PaddleOCR PP-OCR, VietOCR, Tesseract 5); bố cục (đoạn, bảng), hướng chữ; mô hình tải về có checksum + chữ ký |
| P3 | Tài liệu + xuất `crates/tsuscan-doc` | PDF có lớp chữ ẩn tìm được, PDF/A-2b, nén thông minh (JPEG thuần Rust thay MozJPEG, đen trắng CCITT G4, không JBIG2 - ADR-0008), PDF mật khẩu AES-256, DOCX/XLSX/TXT/Markdown/JPEG/PNG/WebP; nhập PDF/ảnh/HEIC; che thông tin xóa hẳn dữ liệu; chữ ký; đọc QR/mã vạch; fuzz bộ đọc PDF |
| P4 | Kho dữ liệu + mật mã `crates/tsuscan-vault` | SQLite mã hóa (SQLite3MultipleCiphers), lược đồ tài liệu/trang/thư mục/nhãn, FTS5 không dấu trên chữ OCR, tệp trang mã hóa luồng XChaCha20-Poly1305, phân cấp khóa + 24 từ khôi phục, HLC, vector đối chiếu `conformance/`, `docs/THREAT_MODEL.md` |
| P5 | Khung app Flutter `apps/app` | Cầu `flutter_rust_bridge`, build 5 đích + web, i18n vi/en, token thiết kế TsuDEV Sáng/Tối, điều hướng (Tài liệu · Quét · Tìm kiếm · Cài đặt), khóa app PIN/sinh trắc, thư viện tài liệu, thư mục/nhãn, tìm không dấu |
| P6 | Quét bằng camera (Android trước) | Xem trước dò mép thời gian thực, tự chụp khi ổn định, chụp loạt, chế độ Tài liệu/Sách/CCCD 2 mặt/Danh thiếp/Bảng trắng/Ảnh/QR, đèn, nhập từ thư viện; quyền tối thiểu; chạy thật trên máy Android qua adb |
| P7a | Tổ chức trang + thùng rác | Kho v2: thùng rác 30 ngày (khôi phục, tự dọn), xoay trang, chèn/sắp xếp/xóa trang, chuyển trang giữa tài liệu (mã hóa lại bằng DK đích), ghép/tách tài liệu; kính lúp khi kéo góc |
| P7b | Chú thích + chữ ký + che | Bút/đánh dấu/văn bản, chữ ký tay lưu sẵn (mã hóa trong kho), che xóa hẳn điểm ảnh + chữ OCR trong app |
| P7c | OCR trong app + thông minh | Đưa `tsuscan-ml` vào cầu (tải mô hình theo manifest, kiểm sha256/minisign), xem/sửa/chép chữ OCR, đặt tên thông minh, nhận diện loại giấy tờ (CCCD, hóa đơn), danh thiếp → vCard |
| S1 | Gia cố ngôn ngữ mạnh 5.2 (phiếu NN1) | Khoảng trống đối chiếu `LANGUAGE_SELECTION.md` 5.2 ngày 02/12/2026: (1) workflow fuzz định kỳ (lịch tuần + trước phát hành) chạy 5 đích `fuzz/` có sẵn, lưu kho ngữ liệu; (2) thêm đích fuzz `Layer::parse` (lớp chú thích P7b) và bộ đọc mới của P7c (kết quả QR/vCard, mô hình tải về); (3) bảng "phiên bản → tên thuật toán" cho phong bì v1, tệp luồng v1, khóa, lớp chú thích v1 trong ADR mới + `THREAT_MODEL.md` (crypto-agility, 5.2 điểm 6) và ghi theo dõi ML-KEM/ML-DSA cho bọc khóa đồng bộ P9; (4) Kotlin `allWarningsAsErrors` cho `apps/app/android` ở **PR riêng** sau khi 0 cảnh báo. Đã đạt (không cần làm): `forbid(unsafe_code)` workspace (ngoại lệ `tsuscan-ffi` mã FRB sinh, `api/` `deny`), `clippy -D warnings`, `cargo deny`, `flutter analyze --fatal-infos` + `strict-casts/inference/raw-types`, `THREAT_MODEL.md`, phong bì/luồng có số phiên bản |
| P8 | Máy chủ `services/sync-api` | Workers + Hono + D1 + R2: RP OIDC tsudev.com, token app, thiết bị, đồng bộ bản mã theo `rev`, tệp chia khối mã hóa, hạn mức, giới hạn tần suất, xóa tài khoản; triển khai production (cần 👤 token Cloudflare, client OIDC); TypeScript `strict` + `noUncheckedIndexedAccess`, `tsc --noEmit` trong CI (`LANGUAGE_SELECTION.md` 5.2); giao thức đồng bộ mang phiên bản + tên thuật toán |
| P9 | Đồng bộ trong app | Đăng nhập, mật khẩu mã hóa + 24 từ, đồng bộ nền, tải trang theo nhu cầu, quản lý/thu hồi thiết bị, ghim chứng chỉ, liên kết chia sẻ E2EE có hạn (khóa nằm trong `#fragment`) |
| P10 | Bản máy tính - Windows (GĐ1) | Bố cục desktop (kéo thả, phím tắt, nhiều cột), webcam, thư mục theo dõi, máy scan thật `crates/tsuscan-scanner` (eSCL mọi OS + Android, WIA 2.0, TWAIN 2.x 64-bit), CLI `tsuscan ocr/pdf`, menu chuột phải "OCR bằng Tsu Scan". SANE (Linux) sang GĐ2, ICA (macOS) sang GĐ3 - mã backend để sẵn sau `cfg`, không thêm job CI mới (5.3 điểm 3) |
| P11 | Website sản phẩm `tsuscan.tsumind.com` (GĐ1) | `apps/site` Astro tĩnh trên Cloudflare Pages (token ADR-0003 bộ quy ước), bố cục đúng `docs/ARCHITECTURE.md` mục 8 (hero chạy thử trước/sau); đủ khối bắt buộc `PRODUCT_POLICY.md` 5.1 điểm 4 (hero có hình, tính năng, nền tảng + tải về ghi giai đoạn, bảo mật/riêng tư, FAQ, nhật ký phiên bản, `/privacy`, `/terms`, hệ sinh thái); điểm 5: LCP ≤ 2,5 s, JS ≤ 170 KB, CSP/HSTS/nosniff/`frame-ancestors 'none'`/Permissions-Policy, canonical, OG, sitemap, hreflang vi/en, JSON-LD `SoftwareApplication`; TypeScript `strict` + `noUncheckedIndexedAccess`, `astro check` cảnh báo = lỗi; thẻ ở `tsumind.com/apps`; xong trước P12. **Web/PWA `/app` (lõi Rust WASM, IndexedDB chỉ giữ bản mã) chuyển sang GĐ2** |
| DP-0003 | Cổng phiên bản + cập nhật một chạm (phiếu DP-0003, trước P12) | `APP_INTEGRITY.md` mục 2 + 2.6 + 2.7: kiểm bản kê có chữ ký, modal khoá bản cũ, huy hiệu vàng/đỏ, "Cập nhật ngay" tự tải + kiểm chữ ký + cài ngầm theo người dùng + mở lại (Windows; Android mở Google Play) + test năm ca (a)-(e); `app-integrity.json` (`install_scope: "per-user"`, `silent_update`, `update_gate`); dữ liệu đúng `docs/ARCHITECTURE.md` mục 7.1 (`INSTALL_LOCATIONS.md`), test đường dẫn ra `TsuMIND\TsuScan` |
| P12 | Phát hành + kênh cài | Release ký, SBOM, chứng thực nguồn gốc; APK (reproducible, metadata F-Droid), bộ cài Windows x64 theo người dùng (không UAC); Scoop, PR winget (`Scope: user`); dmg/brew/deb/rpm/AppImage ⏸ (ADR-0009 bộ quy ước, ADR-0012); trình cập nhật kiểm chữ ký; Release NHÁP + job VirusTotal dùng chung (`tsumind-org/.github` `virustotal.yml`), sạch mới công bố (phiếu AV1) (cần 👤 khóa ký Android) |
| P13 | Kiểm định bảo mật + 1.0 | Rà soát mô hình đe dọa, OWASP MASVS-L2, fuzz dài, ZAP cho API/web, đối chiếu Luật Bảo vệ dữ liệu cá nhân, Luật An ninh mạng và chính sách Google Play/Microsoft Store/App Store hiện hành; phát hành 1.0.0 |
| P14 | Kiểm thử thật đầu-cuối (phiên mới) | Agent điều khiển điện thoại qua adb + trình duyệt Edge/Playwright, chạy từng tính năng theo kịch bản `docs/E2E_SCENARIOS.md` (lập ở P13), ghi lỗi, sửa triệt để, lặp tới khi sạch |

Thứ tự phụ thuộc: P0 → P1 → P2 → P3 → P4 → P5 → P6 → P7 → S1 → P8 → P9 → P10 → P11 → DP-0003 → P12 → P13 → P14.
Song song được (theo ranh giới `AGENTS.md` B.3): P2 ∥ P3 sau P1; P8 ∥ P7 sau P5.

Lý do thứ tự: toàn bộ thuật toán (P1-P4) nằm trong lõi Rust dùng chung, có test và bộ ảnh mẫu đo được, nên khi mở
rộng sang nền tảng mới chỉ thêm lớp giao diện/phần cứng, không viết lại logic ⇒ dữ liệu giữa các máy luôn khớp.
Android đi trước vì camera là luồng cốt lõi và phát hành miễn phí.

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

- Token Cloudflare (Workers, D1, R2, DNS cho `tsuscan.tsudev.com`, quyền tối thiểu) ở P8: agent nhận qua
  `tsu-nhan-bi-mat` (chủ dự án chỉ bấm Copy trên trang Cloudflare, KHÔNG dán vào chat/tệp/lệnh `!`), lưu
  `~/.config/tsudev/tsuscan-cloudflare.env` (chmod 600, ngoài repo) hoặc đẩy thẳng `--stdout | wrangler secret put`;
  thu hồi sau khi xong (phiếu SEC1).
- Đăng ký client OIDC `tsuscan` ở tsudev.com, redirect `https://tsuscan.tsudev.com/auth/callback` (P8).
- Khóa ký Android giữ ngoại tuyến → secret Environment `release` (P12). Duyệt Environment `packages` khi phát hành APT.
- Duyệt logo riêng (`BRAND_ASSETS.md` mục 15), tạm dùng logo TsuDEV.
- Điện thoại Android bật gỡ lỗi USB/không dây cho P6 và P14.
- Tùy chọn: tài khoản Apple Developer (99 USD/năm) nếu muốn lên App Store.
