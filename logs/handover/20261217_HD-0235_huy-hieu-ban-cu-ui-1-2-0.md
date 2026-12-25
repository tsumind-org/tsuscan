# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - Widget huy hiệu "bản cũ" đã có trong tsumind_ui v1.2.0

- **Mã phiếu**: HD-0235
- **Từ**: tsumind-ui-flutter - **Đến**: app Flutter dùng thư viện
- **Thời điểm**: 17/12/2026
- **Trạng thái**: ĐÓNG
- **Ưu tiên / hạn**: vừa - làm cùng phần HD9R của repo này, trước bản phát hành kế tiếp có cổng phiên bản

## Nội dung

`tsumind_ui` v1.2.0 (commit của thẻ `4a4b808071fddaf590c2bd15d778a290b2563a18`) có sẵn:

- `demBanCham(current:, recent:, latest:)`: tính số bản đang chậm từ bản kê ĐÃ kiểm chữ ký.
- `TsuUpdateBadge(soBanCham:, size:, child:)`: chấm than vàng/đỏ góc dưới phải, bản tương phản cao, tooltip + nhãn trợ năng tiếng Việt.

Không tự viết lại hai thứ này. Việc vẫn thuộc app: nối bản kê, ghép biểu tượng khay/thanh tác vụ/thông báo bằng
`ghep-huy-hieu.mjs`, khai `update_gate.badge` (`APP_INTEGRITY.md` mục 2.6). Cách dùng: README của tsumind-ui-flutter.
Nếu đang ghim dưới v1.0.0, đọc CHANGELOG 1.0.0 (bản MAJOR) trước khi nâng.

## Bài học rút ra

- Huy hiệu từ 24 trở xuống phải dùng bản `-small`; thư viện tự chọn.

## Kết quả (phiên nhận điền)

25/12/2026: app đọc `recent` trong lõi Rust, hiện huy hiệu ở màn khoá và mục Cài đặt, có ca test đủ ba mức. App chỉ có Android nên không có thanh tác vụ hay khay.
