# Hướng dẫn phát triển - TsuScan

> Theo mẫu bộ quy ước `.standards/docs/templates/PHAT-TRIEN.md` (`TESTING_QUALITY.md` mục 9, ADR-0009 mục 2.2.1, phiếu KN5R).

## 1. Target phát hành

- **Chỉ Android** (`docs/adr/0017-chi-android-dung-windows.md`): APK `arm64-v8a` + bản universal (thêm `armeabi-v7a`, `x86_64`).
- Windows, Linux, macOS, iOS: dừng (ADR-0012, ADR-0017) - mã giữ trong `apps/app/`, không dựng/phát hành.

## 2. Vòng lặp nhanh (Debug)

| Stack | Lệnh |
| --- | --- |
| Lõi Rust | `cargo test --workspace` (một crate: `cargo test -p tsuscan-imaging`) |
| Flutter | `export PATH="$HOME/tools/flutter-3.50.3/bin:$PATH"` (bản CI ghim) rồi `cd apps/app && flutter run --flavor github` (điện thoại/máy ảo Android) hoặc `-d linux` (khung kiểm thử trên WSL); trước phát hành chạy thử APK release trên điện thoại thật |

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
