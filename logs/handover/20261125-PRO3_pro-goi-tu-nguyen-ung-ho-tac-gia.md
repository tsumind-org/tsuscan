# PHIẾU YÊU CẦU PRO3 - Pro là gói TỰ NGUYỆN ủng hộ tác giả; sản phẩm miễn phí, mã nguồn mở

- **Mã phiếu**: 20261125-PRO3 (bản sao cho repo) - **Từ**: điều phối `projects-d6`, 25/11/2026, theo quyết định chủ dự án - **Trạng thái**: MỞ
- **Phiếu gốc (ĐỌC mục 0 TRƯỚC)**: `~/projects/logs/handover/20261125-PRO3_pro-goi-tu-nguyen-ung-ho-tac-gia-toan-he.md`
- **Chuẩn**: tsudev-standards v6.1.0, `docs/PRODUCT_POLICY.md` mục **3.7** (nguyên văn câu định vị + ô xác nhận vi/en ở 3.7.3).

## Việc của repo này

(a) Rà lối vào Pro, gỡ chỗ sai mục 0.3 phiếu gốc; (b) màn mua đúng 3.7.3 (Flutter: `ProPurchaseSheet` của tsudev_ui khi có; desktop/web: mở `tsudev.com/pro?app=<client_id>`); (c) bảo đảm phần miễn phí mãi; (d) Q2 khi gói UI dùng chung có chủ đề Pro; (e) website sản phẩm không tự nhận tiền, không logo BCT, không chữ "phi lợi nhuận/non-profit"; (f) README: "Miễn phí, mã nguồn mở; TsuDEV Pro là tuỳ chọn để ủng hộ tác giả".

## Ràng buộc (tóm tắt phiếu gốc mục 0)

- Quyền lợi Pro chỉ Q1 huy hiệu · Q2 giao diện Pro · Q3 đồng bộ/sao lưu đám mây; tính năng cốt lõi, Sáng/Tối, tiếp cận,
  xuất tệp, bảo mật MIỄN PHÍ mãi; giao diện Pro chỉ thêm lựa chọn.
- Lối vào Pro chỉ ở Tài khoản/Cài đặt, Giới thiệu, tsudev.com/pro, hộp thoại 7.3/7.6; không đếm ngược, giảm giá giả,
  confirmshaming, chọn sẵn.
- Màn mua: câu định vị → quyền lợi đang chạy thật → điều khoản 7.5 + /chinh-sach-thanh-toan → ô xác nhận không chọn sẵn.
- Pháp lý: Pro là "gói dịch vụ"; cấm "phi lợi nhuận / non-profit / từ thiện" công khai; chỉ tsudev.com nhận tiền; không
  logo Bộ Công Thương trên tên miền chưa được duyệt.
- Làm trong PR kế tiếp của repo; commit/PR không ghi đồng tác giả AI; xong ghi một dòng dưới đây + cập nhật hàng của repo
  ở mục 3 phiếu gốc; `akb` theo chuẩn.

## Kết quả xử lý

- 25/11/2026 - projects-d6: mở phiếu.

- 25/11/2026 - điều phối projects-05: **tsudev_ui v0.7.0** đã phát hành (chủ đề Pro Q2: `TsuProThemePicker`, `tsuResolveProTheme`, `tsuApplyProTheme`, `TsuProAvatarFrame`; token từ tsudev-standards v6.4.0 `DESIGN_SYSTEM.md` mục 1.3). Repo Flutter làm mục (d): nâng `ref: v0.7.0`, thêm bộ chọn ở Cài đặt → Giao diện, áp chủ đề khi JWS có Pro; chỉ sau đó mới truyền `ProBenefit.proTheme` vào `ProPurchaseSheet`.
- 25/11/2026 - điều phối projects-05: câu định vị màn mua ĐỔI (chủ dự án duyệt; tsudev-standards v6.6.0 `PRODUCT_POLICY` 3.7.3): "Ứng dụng TsuDEV miễn phí; dự án gắn nhãn OPEN công khai mã nguồn trên GitHub. …" ⇒ dùng **tsudev_ui v0.7.1** (`ProPurchaseSheet` đã đổi); màn mua tự viết thì đổi nguyên văn. Nhãn OPEN/PRIVATE theo repo GitHub: `PRODUCT_POLICY` 3.7.7 (v6.5.0).
