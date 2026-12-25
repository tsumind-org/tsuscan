# KIẾN TRÚC - TsuScan

## 1. Tổng quan

```
┌──────────────────────── apps/app (Flutter: Android; iOS · Windows · macOS · Linux · Web dừng) ───────────────────┐
│ Giao diện (chỉ vi), điều hướng, camera (plugin), kho bí mật HĐH, sinh trắc, chia sẻ, in                          │
└───────────────┬───────────────────────────────────────────────────────────────────────────────┬──────────────────┘
                │ flutter_rust_bridge (FFI; web: WASM)                                           │ mTLS 1.3 ghim vân tay,
┌───────────────▼───────────────────── crates/ (Rust, dùng chung mọi nền tảng) ─────────┐  │ chỉ mạng nội bộ (E4)
│ tsuscan-imaging  dò mép, phối cảnh, lọc, xoay                                          │  ┌──────▼────────────────┐
│ tsuscan-ml       suy luận ONNX (tract): phân đoạn, dewarp, ngón tay, OCR, bố cục       │  │ Thiết bị khác đã ghép │
│ tsuscan-doc      PDF/PDF-A/DOCX/XLSX, nhập PDF/ảnh, che, ký, QR                        │  │ đôi (TsuScan đang mở)│
│ tsuscan-vault    SQLite mã hóa, FTS5, tệp mã hóa luồng, khóa, HLC, phong bì niêm phong │  │ - KHÔNG có máy chủ    │
│ tsuscan-scanner  eSCL · SANE · WIA · TWAIN · ICA (chỉ desktop + eSCL Android)          │  └───────────────────────┘
│ tsuscan_ffi      API ổn định cho Flutter (+ tsulink, tsubak từ P8/P9); tsuscan-cli     │
└────────────────────────────────────────────────────────────────────────────────────────┘
apps/site (Astro, Cloudflare Pages): giới thiệu, tải về, hướng dẫn, riêng tư.
Mạng của sản phẩm chỉ theo danh sách đóng E1-E5 khai ở `network-egress.json` (ADR-0013 mục 2.2).
```

## 2. Cấu trúc thư mục (hình trạng B của `PROJECT_STRUCTURE.md`)

| Đường dẫn | Nội dung |
| --- | --- |
| `crates/*` | Workspace Rust (`Cargo.toml` gốc), MSRV ghim trong `rust-toolchain.toml` |
| `apps/app` | Flutter, `lib/l10n/*.arb`, `lib/src/{features,ui,data,services,bootstrap,bridge}`; `rust_builder/` (cargokit) build `crates/tsuscan-ffi` (crate `tsuscan_ffi`, ADR-0010) |
| `apps/site` | Astro |
| `models/` | Chỉ **manifest** mô hình (URL, sha256, chữ ký, giấy phép); tệp mô hình tải lúc build/chạy |
| `testdata/` | Bộ ảnh mẫu có nhãn (ảnh tự chụp hoặc giấy phép mở, KHÔNG có giấy tờ thật của người thật) |
| `conformance/` | Vector đối chiếu định dạng mã hóa (Rust ⇄ bộ kiểm độc lập Python/libsodium) |
| `docs/adr`, `docs/security-reviews` | Quyết định, phiếu rà soát |

## 3. Luồng quét một trang

1. Camera đưa khung YUV (xem trước) → `tsuscan-imaging::detect` trả tứ giác + điểm tin cậy; app vẽ khung, tính độ ổn
   định qua N khung ⇒ tự chụp.
2. Ảnh độ phân giải đầy đủ → nắn phối cảnh → (chế độ Sách) dewarp + tách trang + xóa ngón tay (`tsuscan-ml`) → bộ lọc.
3. OCR chạy nền (hàng đợi ưu tiên thấp), kết quả: chữ + hộp bao theo dòng/từ → FTS5 + lớp chữ PDF.
4. Lưu: ảnh gốc (tùy chọn) + ảnh đã xử lý mã hóa luồng vào kho; bản ghi trang/tài liệu vào SQLite mã hóa.
5. Đồng bộ (khi người dùng mở màn "Đồng bộ thiết bị" trên hai máy đã ghép đôi, P9): bản ghi đã niêm phong + tệp trang
   đã mã hóa đi thẳng giữa hai thiết bị trong mạng nội bộ (TsuLink); sao lưu = tệp `.tsubak` người dùng tự giữ (P8).

Mọi bước chạy **ngoại tuyến**; dữ liệu không bao giờ lên internet (ADR-0013).

## 4. Mô hình AI

- Định dạng ONNX, suy luận bằng `tract` (Rust thuần ⇒ build từ nguồn được cho F-Droid, chạy WASM cho web). Bản
  desktop có thể bật `ort` (ONNX Runtime) để tăng tốc GPU sau 1.0, sau cờ tính năng.
- Mô hình KHÔNG nằm trong git. `models/manifest.toml` ghi URL, sha256, kích thước, giấy phép; tải lúc build (APK nhúng
  mô hình nhỏ) hoặc tải thêm trong app (đường E2) có kiểm sha256 ghim trong bản app đã ký (ADR-0011). Nguồn tải là Release
  `models-v1` của repo (chép nguyên bản từ nguồn gốc, A3; ADR-0013 mục 2.2); chuyển hướng chỉ trong danh sách máy chủ khai ở `network-egress.json`.
- Chỉ dùng mô hình có giấy phép cho phép phân phối lại (Apache-2.0, MIT, BSD); ghi vào `THIRD-PARTY-NOTICES.md`.

## 5. Bảo mật (chi tiết `docs/THREAT_MODEL.md` từ P4)

- Dữ liệu D3. Kho trên máy: SQLite3MultipleCiphers (ChaCha20-Poly1305), khóa CSDL trong Keystore/Keychain/DPAPI/libsecret.
- Tệp trang: XChaCha20-Poly1305 dạng luồng chia khối 64 KiB, mỗi tệp một khóa ngẫu nhiên bọc bằng khóa tài liệu.
- Không tài khoản, không máy chủ dữ liệu (ADR-0013). Đồng bộ: TsuLink mTLS 1.3 ghim vân tay, máy đã ghép đôi dùng chung
  MK; sao lưu `.tsubak` mã hóa Argon2id + secretstream (mặc định bật).
- Bộ đọc dữ liệu không tin cậy (ảnh, PDF, phản hồi eSCL) viết bằng Rust an toàn bộ nhớ +
  `cargo fuzz` (`fuzz/`; chạy hằng tuần: `.github/workflows/fuzz.yml`).
- `#![forbid(unsafe_code)]` mọi crate trừ `tsuscan-ffi` và backend phần cứng (WIA/TWAIN/SANE), mỗi khối `unsafe` có
  chú thích `// SAFETY:`.
- Chuỗi cung ứng: `cargo deny` (giấy phép, lỗ hổng, nguồn), `cargo audit`, ghim action theo SHA, SBOM + chứng thực
  nguồn gốc khi phát hành.

## 6. Hiệu năng

- Xem trước: xử lý ở độ phân giải giảm (≈ 640 px cạnh dài) trên luồng riêng, bỏ khung khi bận.
- Ảnh lớn: xử lý theo ô (tile) để giới hạn bộ nhớ < 300 MB trên điện thoại.
- OCR: hàng đợi nền, có thể hủy, ưu tiên trang đang xem.

## 7. Nền tảng theo giai đoạn (`LANGUAGE_SELECTION.md` 5.3, `PRODUCT_POLICY.md` mục 2 - phiếu NN1, 02/12/2026)

Loại sản phẩm: **app điện thoại, chỉ Android** (ADR-0017, 14/12/2026; trước đó đa nền tảng máy tính + điện thoại). Thay quyết định 19/11/2026 "iOS/macOS phát triển song song" (chủ
dự án chốt lại 02/12/2026 qua `PRODUCT_POLICY.md` v4.0.0 mục 2.1).

| Giai đoạn | Nền tảng | Vì sao |
| --- | --- | --- |
| **Hiện tại (ADR-0017, 14/12/2026)** | **Chỉ Android** (camera, luồng cốt lõi) | Chủ dự án quyết: TsuScan không cần bản Windows, dồn sức hoàn thiện Android |
| ⏸ (trước ADR-0017: GĐ1) | Windows (máy scan thật WIA/TWAIN, P10) | Dừng; khôi phục theo ADR-0017 mục 3 |
| GĐ2 | Linux (SANE) + Web/PWA tại `/app` (lõi Rust → WASM) | Linux đã dựng được trên CI; PWA cần kho IndexedDB chỉ giữ bản mã (P11) |
| GĐ3 | iOS + macOS (ICA) | Cần máy Mac + Apple Developer Program, dự kiến đầu 2027 (5.3 điểm 5) |

- **Đã phát hành**: chưa nền tảng nào (chưa có bản công khai). Không có gì phải giữ theo điểm 4 ngoài mã/CI đã có.
- **Dừng (bộ quy ước ADR-0009 2.4, 04/12/2026 - ADR-0012 repo)**: job CI iOS + macOS đã gỡ; thư mục
  `apps/app/{ios,macos,linux,web}` giữ nguyên, không dựng/sửa. Job Linux trong `ci.yml` chỉ là khung kiểm thử tích hợp
  (chạy thật app, kiểm `vault.db` đã mã hoá), không đóng gói. Tới lịch GĐ2/GĐ3 ⇒ hỏi chủ dự án ngày, ghi Phase `⏰`.
- **Windows DỪNG** (ADR-0017, 14/12/2026): job CI `app-platforms.yml` đã gỡ, mã `apps/app/windows/` giữ nguyên, không dựng/ký/phát hành.
  Khi còn làm: một target `x64` (ADR-0012, phiếu KN5R), không ARM64.
- **Khả năng chuyển (điểm 1)**: toàn bộ logic ở `crates/*` không gọi API riêng của hệ điều hành (trừ `tsuscan-scanner`
  backend phần cứng, tách theo `cfg`); định danh chốt sẵn cho mọi nền tảng: `com.tsumind.tsuscan` (đổi định danh cũ ngày 05/12/2026 khi chưa phát hành,
  `NAMING_CONVENTION.md` mục 21.1, phiếu HD-0007).
- **Cổng sang GĐ kế (điểm 2)**: Android có bản chính thức trên Google Play; 0 lỗi mức cao đang mở;
  đạt ngân sách tốc độ `LANGUAGE_SELECTION.md` 5.1 và chỉ tiêu `docs/PLAN.md`; đạt cổng `APP_INTEGRITY.md`;
  `docs/THREAT_MODEL.md` đã rà cho nền tảng mới (GĐ2: SANE/libsecret, WASM + IndexedDB; GĐ3: Keychain, ICA).
- **Đảo thứ tự** so với bảng 5.3 / ADR-0009 bộ quy ước: chỉ Android, bỏ Windows (ADR-0017, chủ dự án 14/12/2026; phiếu XD-0064; AKB `decision`
  ghi theo điểm 6). Nếu có lý do người dùng cụ thể
  để đưa iOS/PWA lên sớm (vd. phiếu `20261125-AP3` iPhone qua PWA) ⇒ chủ dự án quyết, ghi lại ở đây.

### 7.1. Vị trí cài đặt và dữ liệu (`INSTALL_LOCATIONS.md` v1.0.0, phiếu DP-0003, 04/12/2026)

Chưa phát hành bản nào ⇒ không có dữ liệu cũ phải chép (mục 6). Đường dẫn lấy qua `path_provider`
(`getApplicationSupportDirectory`, `apps/app/lib/src/bootstrap/platform_native.dart`), không ghép cứng.

| Nền tảng | Chương trình | Dữ liệu người dùng | Bộ đệm / nhật ký | Đóng gói |
| --- | --- | --- | --- | --- |
| Windows (x64) - ⏸ ADR-0017 | theo bộ cài theo người dùng (`%LOCALAPPDATA%\Programs\TsuMIND\TsuScan`), chọn công cụ ở P12 | `%APPDATA%\TsuMIND\TsuScan\library` (kho mã hoá), `...\models` (mô hình OCR tải theo manifest) - từ `Runner.rc` `CompanyName=TsuMIND`, `ProductName=TsuScan` (sửa 04/12/2026) | `%TEMP%` (tệp tạm xuất/chia sẻ), không ghi nhật ký ra tệp | P12: winget `Scope: user` + Scoop; không MSI theo máy |
| Android | hộp cát | `getFilesDir()/library`, `/models` | `getCacheDir()` | Google Play |

- **Cập nhật một chạm** (`APP_INTEGRITY.md` 2.7) + `app-integrity.json` (`install_scope: "sandbox"`, `silent_update: true`, `platforms:
  ["android"]`): xong ở Phase A2 (Android kênh `github` PackageInstaller, kênh `play` mở Google Play).

## 8. Website sản phẩm (`PRODUCT_POLICY.md` 5.1)

- **Host**: `scan.tsumind.com` (tên miền chuẩn `NAMING_CONVENTION.md` mục 3.4), mã ở `apps/site` (Astro tĩnh,
  Cloudflare Pages dự án `tsuscan`, deploy tầng 0 qua `.github/workflows/website.yml`). Dựng ở P11 (08/12/2026).
- **Trang**: `/` (8 khối dưới đây), `/security/`, `/changelog/`, `/privacy/` (URL chính sách của hồ sơ Play), `/terms/`, 404.
  JS phía trình duyệt: `public/theme.js` (mọi trang) + `public/thu.js` (chỉ trang chủ, `defer`); không JS vẫn đọc đủ nội dung.
- **Kiểu hero: bản chạy thử tương tác "trước / sau"** - một ảnh mẫu chụp nghiêng (giấy tờ giả, tự tạo) có thanh trượt kéo
  ngang: bên trái ảnh gốc kèm khung dò mép, bên phải trang đã nắn phẳng + lọc, rê chuột lên chữ thấy lớp chữ OCR tiếng
  Việt chọn được. Chạy hoàn toàn trong trình duyệt bằng ảnh tĩnh dựng sẵn (không tải ảnh của người xem đi đâu). Ảnh "sau"
  do chính `tsuscan-cli scan` tạo từ ảnh "trước" (`apps/site/scripts/tao-anh-mau.mjs`); lớp chữ là SVG `<text>` trong suốt.
- **Thứ tự khối**: (1) hero chạy thử; (2) "Ba bước" Chụp → Làm sạch → Tìm lại (dải ngang, mỗi bước một đoạn ảnh động
  ngắn); (3) tính năng theo **tình huống giấy tờ** dạng thẻ chọn (CCCD 2 mặt, hợp đồng nhiều trang, sách, bảng trắng,
  danh thiếp → vCard), mỗi thẻ đổi ảnh minh hoạ bên cạnh - không dùng lưới biểu tượng; (4) "Ảnh không rời máy": sơ đồ
  xử lý trên thiết bị + mã hoá (bảo mật và quyền riêng tư); (5) nền tảng + tải về: chỉ Android (ADR-0017 - khối "máy scan thật
  trên Windows" đã bỏ 14/12/2026; không liệt kê nền tảng đã dừng, `PRODUCT_POLICY.md` 5.1 điểm 4a), không thu email chờ;
  (6) câu hỏi thường gặp; (7) nhật ký phiên bản; (8) khối "Thuộc hệ sinh thái TsuMIND"; chân trang `/privacy`, `/terms`.
- **Điểm nhấn riêng**: thanh trượt trước/sau ở hero; ô tìm thử "tim khong dau" trên văn bản mẫu tô sáng kết quả có dấu;
  chuyển động đặc trưng là đường quét sáng chạy dọc trang (tắt khi `prefers-reduced-motion`).
- **Kỹ thuật bắt buộc (5.1 điểm 5)**: LCP ≤ 2,5 giây, JS ≤ 170 KB; CSP không `unsafe-inline` cho script, HSTS, `nosniff`,
  `frame-ancestors 'none'`, `Permissions-Policy` tối thiểu; `canonical`, Open Graph `/og-image.png`, `sitemap.xml`, chỉ
  tiếng Việt (không `hreflang`, ADR-0021 bộ quy ước), JSON-LD `SoftwareApplication`; `ACCESSIBILITY.md`; không SDK theo dõi bên thứ ba.
