# TsuScan

**Quét tài liệu chuyên nghiệp, xử lý hoàn toàn trên thiết bị, OCR tiếng Việt, dữ liệu chỉ ở máy của bạn.**
Một sản phẩm của [TsuMIND](https://tsumind.com). *English below.*

> Trạng thái: đang xây dựng (P5 - khung app). Kế hoạch: [`docs/PLAN.md`](docs/PLAN.md).

## Chạy thử

```bash
cargo test --workspace                               # lõi Rust
export PATH="$HOME/tools/flutter/bin:$PATH"          # Flutter 3.47.8
cargo install flutter_rust_bridge_codegen --version 2.13.0 --locked
./scripts/gen-bridge.sh                              # chỉ khi đổi API trong crates/tsuscan-ffi/src/api
cd apps/app && flutter test && flutter run           # Android/desktop; web là bản xem trước (kho bộ nhớ)
```

- Chụp tài liệu, sách, CCCD, danh thiếp, bảng trắng; dò mép, nắn phẳng, khử bóng, làm phẳng trang cong.
- OCR tiếng Việt + Anh ngay trên máy, PDF tìm kiếm được, xuất DOCX/XLSX.
- Điều khiển máy scan thật trên Windows, macOS, Linux.
- Không tài khoản, không máy chủ: đồng bộ điện thoại ⇄ máy tính trực tiếp qua cùng Wi-Fi (ghép đôi bằng mã QR), sao lưu
  bằng tệp `.tsubak` mã hóa do bạn tự giữ ([ADR-0013](docs/adr/0013-du-lieu-chi-o-thiet-bi-dong-bo-tsulink.md)).
- Miễn phí, không quảng cáo, mã nguồn mở (AGPL-3.0).

Nền tảng theo giai đoạn: Windows + Android trước; Linux, web, iOS, macOS sau (`docs/ARCHITECTURE.md` mục 7).

## English

**TsuScan** is a free, open-source document scanner: on-device edge detection, dewarping, filters and Vietnamese +
English OCR, searchable PDF export, real scanner support on desktop. No account, no server: data stays on your devices,
synced directly over the local network and backed up to encrypted `.tsubak` files. Status: in
development, see [`docs/PLAN.md`](docs/PLAN.md) (Vietnamese).

## Giấy phép

[AGPL-3.0-only](LICENSE). Tên "TsuScan", "TsuMIND" và logo không thuộc phạm vi giấy phép, xem [`NOTICE`](NOTICE).
