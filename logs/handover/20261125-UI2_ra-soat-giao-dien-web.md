# PHIẾU - UI2: rà quét sâu giao diện web + hiện đại hoá (tsuscan)

- **Mã phiếu**: 20261125-UI2 (phiếu con của `~/projects/logs/handover/20261125-UI2_ra-soat-giao-dien-web-toan-he.md`)
- **Từ**: chủ dự án (25/11/2026), phát bởi phiên `tsudev-3e` - **Đến**: agent của repo `tsuscan`
- **Trạng thái**: HOÀN THÀNH (09/12/2026)
- **Phạm vi**: A + B (thuộc hệ sinh thái TsuDEV)
- **Ủy quyền**: chủ dự án cho agent TỰ MỞ TRÌNH DUYỆT (Playwright/Chromium headless) để rà website của repo này.

> Repo này có thể KHÔNG có giao diện web (kho gói/cấu hình). Kiểm trước: không có trang nào ⇒ ghi "Không áp dụng" ở Kết quả và đóng phiếu; có trang (README hiển thị trên GitHub Pages, trang tải, trang cài đặt) thì rà phần A trên trang đó.

## Việc cần làm

1. Đọc phiếu toàn hệ (đường dẫn ở trên) - mục 0 là ba nguyên nhân "trang nhúng khi Ctrl+F5" đã gặp ở tsudev.com; kiểm
   cả ba ở repo này TRƯỚC (fade-in ở màn đầu, font không preload/dự phòng lệch số đo, scroll-reveal ẩn trước khi đo).
2. Làm phần A (rà quét sâu bằng trình duyệt: quay khung hình tải lạnh, ảnh 3 khổ × Sáng/Tối, console/mạng, tiếng
   Việt, bàn phím, LCP/CLS/INP).
3. Làm phần B (hiện đại hoá) - thay đổi bảng màu/font CHUNG chờ bản phát hành tsudev-standards, không tự đổi hex.
4. Ghi từng lỗi + cách sửa vào mục Kết quả; sửa theo PR nhỏ; `akb new issue` cho lỗi tốn > 10 phút.

## Kết quả xử lý

- 25/11/2026 - tsudev-3e: mở phiếu.
- **09/12/2026 - agent-scan**: phiếu mở khi repo chưa có trang web; website `scan.tsumind.com` dựng ở P11 (08-09/12, PR #36/#38/#41) đã
  làm theo phần A/B và có cổng tự động thay cho rà tay. Ba nguyên nhân "trang nhúng khi Ctrl+F5": (1) không có fade-in nội dung ở màn đầu -
  chỉ lớp SVG trang trí `.do-mep` (`aria-hidden`) và tia quét đổi opacity/transform, nằm trong `prefers-reduced-motion: no-preference`,
  không gây dịch bố cục; (2) font Inter/Lexend tự lưu trữ, preload nét latin + vietnamese, `font-display: swap`; (3) không có
  scroll-reveal (`IntersectionObserver`). Đo lại trên bản dựng hiện tại 09/12: `check-perf` 6 trang CLS 0,000, LCP 1,3-2,2 s, JS <= 4,6 KB
  gzip; `check-bo-cuc` 6 trang x 8 khổ x 2 chế độ màu 0 lỗi; `check-a11y` 6 trang x 2 chế độ màu 0 lỗi; cổng theme + bản chạy thử chạy
  trong CI `website.yml`. Phần B (màu/font): dùng lớp bản sắc `scan` từ bộ quy ước v13.59.0, không tự đổi hex.
