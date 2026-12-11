# TsuScan

**Quét tài liệu chuyên nghiệp, xử lý hoàn toàn trên thiết bị, OCR tiếng Việt, dữ liệu chỉ ở máy của bạn.**
Một sản phẩm của [TsuMIND](https://tsumind.com).

> Trạng thái: đang xây dựng, bản thử nghiệm Android sắp có. Kế hoạch: [`docs/PLAN.md`](docs/PLAN.md).

## Chạy thử

```bash
cargo test --workspace                               # lõi Rust
export PATH="$HOME/tools/flutter-3.47.8/bin:$PATH"   # Flutter 3.47.8 (bản CI ghim)
cargo install flutter_rust_bridge_codegen --version 2.13.0 --locked
./scripts/gen-bridge.sh                              # chỉ khi đổi API trong crates/tsuscan-ffi/src/api
cd apps/app && flutter test && flutter run           # máy tính; Android thêm --flavor github (play: kèm --dart-define=TSUSCAN_CHANNEL=play)
```

- Chụp tài liệu, sách, CCCD, danh thiếp, bảng trắng; dò mép, nắn phẳng, khử bóng, làm phẳng trang cong.
- OCR tiếng Việt + Anh ngay trên máy, PDF tìm kiếm được, xuất DOCX/XLSX.
- Điều khiển máy scan thật trên Windows, macOS, Linux.
- Không tài khoản, không máy chủ: đồng bộ điện thoại ⇄ máy tính trực tiếp qua cùng Wi-Fi (ghép đôi bằng mã QR), sao lưu
  bằng tệp `.tsubak` mã hóa do bạn tự giữ ([ADR-0013](docs/adr/0013-du-lieu-chi-o-thiet-bi-dong-bo-tsulink.md)).
- Miễn phí, không quảng cáo, mã nguồn mở (AGPL-3.0).

Nền tảng theo giai đoạn: Windows + Android trước; Linux, web, iOS, macOS sau (`docs/ARCHITECTURE.md` mục 7).

## Giấy phép

[AGPL-3.0-only](LICENSE). Tên "TsuScan", "TsuMIND" và logo không thuộc phạm vi giấy phép, xem [`NOTICE`](NOTICE).
