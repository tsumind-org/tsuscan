# Hướng dẫn phát triển - TsuScan

> Theo mẫu bộ quy ước `.standards/docs/templates/PHAT-TRIEN.md` (`TESTING_QUALITY.md` mục 9, ADR-0009 mục 2.2.1, phiếu KN5R).

## 1. Target phát hành

- Windows: **`x64`** (một target). Máy Windows 11 ARM chạy bản x64 qua lớp giả lập Prism.
- Ngoại lệ ARM64: **không có** (`docs/adr/0012-go-job-ios-macos-mot-target-windows-x64.md`).
- Đánh đổi đã chấp nhận khi chọn x64: OCR (tract) trên máy ARM chạy qua Prism chậm hơn bản gốc; chưa có số đo - đo lại nếu có
  phản ánh người dùng (ngoại lệ (c) cần số đo).
- Android: `arm64-v8a` (+ `armeabi-v7a`, `x86_64` theo cấu hình Flutter mặc định); đây là nền tảng GĐ1 thứ hai.

## 2. Vòng lặp nhanh (Debug, tiến trình x64)

| Stack | Lệnh |
| --- | --- |
| Lõi Rust | `cargo test --workspace` (một crate: `cargo test -p tsuscan-imaging`) |
| Flutter | `export PATH="$HOME/tools/flutter-3.47.8/bin:$PATH"` (bản CI ghim) rồi `cd apps/app && flutter run -d windows` (máy Windows) hoặc `-d linux` (khung kiểm thử trên WSL); Android luôn thêm `--flavor github`; trước phát hành chạy thử gói x64 do CI dựng (`app-platforms.yml`, job `Windows`) |

Test: `cargo test --workspace` + `cd apps/app && flutter test`. Cổng quy ước: `./scripts/check-standards.sh`.

## 3. Chạy tay kiến trúc phụ

Không có job ARM64 (không ngoại lệ). Workflow của nền tảng đã dừng (iOS + macOS) đã gỡ; khôi phục khi chủ dự án ấn định lịch:
`git show de7db78:.github/workflows/app-platforms.yml` (ADR-0012 mục 3).

## 4. Độ chính xác (sản phẩm có chuyển đổi/xuất định dạng)

Bộ so sánh trước/sau trên tệp mẫu trong repo, chạy trong CI (`ci.yml`) cho mọi PR chạm `crates/**`, `Cargo.lock`, cấu hình build:

| Đối tượng | Lệnh / test | Mẫu | Ngưỡng |
| --- | --- | --- | --- |
| Bộ lọc ảnh | `cargo test -p tsuscan-imaging` (ảnh vàng) | `testdata/golden/` | sai khác điểm ảnh theo ngưỡng ghi trong test |
| Dò mép | `cargo test -p tsuscan-imaging` | `testdata/edges/` | IoU TB ≥ 0,90 |
| PDF/DOCX/XLSX xuất-nhập | `cargo test -p tsuscan-doc` (`pdf_roundtrip`, `export_and_barcode`) đối chiếu poppler/qpdf | ảnh/phông `testdata/` | số trang, chữ trích ra khớp |
| OCR → PDF lớp chữ | bước CI "OCR thật → PDF có lớp chữ → pdftotext" | `testdata/ocr-vi/` | CER ≤ 3% |
| Định dạng kho mã hoá | `gen_conformance` + `diff -u conformance/vault-v1.json` + `verify_libsodium.py` | `conformance/` | khớp từng byte |

Kết quả đổi ⇒ không gộp (`TESTING_QUALITY.md` mục 10); nâng thư viện ảnh/PDF/OCR/mật mã luôn qua bộ này (vd. `sqlite3mc-src` MAJOR ⇒ PR riêng).
