# PHIẾU ĐIỀU PHỐI AP3 - iPhone/iPad dùng bản web cài được (PWA) tới khi có Apple Developer Program (02/2027)

- **Mã phiếu**: 20261125-AP3 - **Từ**: điều phối `projects-05`, 25/11/2026 - **Trạng thái**: MỞ
- **Quyết định chủ dự án (25/11/2026)**: Apple Developer Program đăng ký **tháng 02/2027**. Tới lúc đó mọi project ưu tiên
  phương án/nền tảng tối ưu chi phí nhất, nhưng mọi app/tool cho hệ Apple (đặc biệt iPhone/iPad) vẫn tải, cài, dùng được
  bình thường.
- **Chuẩn**: tsudev-standards **v6.3.0** (PR [#81](https://github.com/tsudev-org/tsudev-standards/pull/81)),
  `docs/APPLE_CICD.md` v1.1.0 **mục 3.1** + Phụ lục A. Đọc nguyên văn; phiếu này chỉ chia việc.
- **Liên quan**: `20261125-AP2` (phần repo iOS - VẪN làm, 0 đồng), `20261125-PRO3` (Pro web qua `tsudev.com/pro`),
  `20261125-UI2` (rà giao diện web).

## 0. Mọi agent MUST đọc

1. Không có cách hợp lệ phát app iOS gốc cho người khác khi chưa có tài khoản trả phí ⇒ iPhone/iPad dùng **PWA** tự host
   trên `*.tsudev.com` (Cloudflare gói miễn phí, 0 đồng). Mac: PWA hoặc DMG ký ad-hoc.
2. **Vẫn cấm** `.ipa` trên Release, AltStore/SideStore, dịch vụ ký, chứng chỉ doanh nghiệp (R6).
3. PWA tối thiểu: `display: "standalone"`, `apple-touch-icon` 180×180 nền đặc, `theme-color` sáng/tối, safe-area,
   service worker tài nguyên tĩnh, CSP giữ nguyên, `navigator.storage.persist()`.
4. Trang tải + README: mục **"iPhone / iPad"** - nút mở bản web + 3 bước "Thêm vào Màn hình chính" (vi/en), "bản App Store
   sẽ có sau" (không hứa ngày, không IPA).
5. Chỉ khai tính năng chạy thật trên Safari; thiếu ⇒ ghi "chưa có trên iPhone/iPad bản web". Kiểm trên Safari iOS thật
   (👤 iPhone 8, iOS 16.7) trước khi ghi ✅.
6. Pro trên web: `tsudev.com/pro?app=<ma>`, không StoreKit.
7. Quy tắc chung: chỉ sửa repo mình; repo có phiên khác ⇒ phiếu + SendMessage; commit/PR KHÔNG ghi đồng tác giả AI;
   AKB bắt buộc.

## 1. Việc theo repo (phiên của repo làm, PR riêng; có thể gộp PR với AP2)

| Repo | Hiện trạng web (quét 25/11) | Việc AP3 |
| --- | --- | --- |
| **sound-db** (`sound.tsudev.com`, Astro `apps/web`) | Trang đo `/do`, có `manifest.webmanifest`, `apple-touch-icon` | (a) Kiểm manifest `standalone` + service worker; (b) micro trên Safari iOS: tắt `echoCancellation/noiseSuppression/autoGainControl`, ghi sai số web; (c) mục "iPhone / iPad" ở trang tải/README |
| **qulythuchi** (Flutter web `/app/`) | `manifest.json`, `apple-touch-icon`, libsodium.js, sqlite3.wasm | (a) Kiểm `standalone`, service worker, `storage.persist()`, cảnh báo sao lưu; (b) widget nhanh không có trên web ⇒ ghi rõ; (c) mục "iPhone / iPad" |
| **tsuscan** (Flutter web `/app/`) | `manifest.json`, icon 192/512, có thẻ apple-touch trong `index.html` | (a) Kiểm tệp `apple-touch-icon` 180×180 tồn tại; camera `getUserMedia` trên Safari; (b) `storage.persist()`; (c) mục "iPhone / iPad" |
| **lotus-share** (Tsu Lotus) | Có `app/web` + tính năng "chia sẻ qua liên kết" (`web_share_state.dart`) | Web KHÔNG tìm máy LAN được. (a) Hướng dẫn iPhone/iPad NHẬN tệp: máy kia bật chia sẻ qua liên kết → mở bằng Safari; (b) ghi rõ chiều gửi từ iPhone chưa có (trừ khi kiểm thật trang chia sẻ có tải lên); (c) mục "iPhone / iPad" |
| **app-la-ban** (`tsudev-tsudev`) | `web/` chỉ có admin/landing/shield/status; `app/` không có `web/` | (a) Bản web la bàn (Flutter web hoặc trang tĩnh): `DeviceOrientationEvent.requestPermission()` khi chạm, `webkitCompassHeading`; (b) PWA tối thiểu mục 0.3; (c) mục "iPhone / iPad". KHÔNG chuyển/đổi tên repo |
| tsufiles, tsuswico, tsucwico, tsucontact, tsutramon, tsudisk, tsugamelabs/* | Không có `ios/` | Không làm. Game web (nếu có) tự nhiên chạy trên Safari - chỉ kiểm safe-area |
| **tsudev** (tsudev.com) | Trang `/apps` | Sau khi các repo xong: cột/nút "iPhone / iPad (web)" ở `/apps` - phiên tsudev làm, báo qua phiếu |
| Không áp dụng | Repo UBND/xanuicam, b4djl1h-cmdb, mieubathuong, homebrew-tap, scoop-bucket, linux-packages |

## 2. Việc 👤 chủ dự án

1. Duyệt PR tsudev-standards #81 (v6.3.0).
2. Khi repo báo xong: mở bản web trên iPhone 8 / iPad bằng Safari → "Thêm vào Màn hình chính" → báo tính năng nào chạy.
3. Tháng 02/2027: H1 (Apple Developer Program) ⇒ điều phối làm AP2 mục 3.

## 3. Bảng theo dõi

| Repo | PWA tối thiểu | Mục "iPhone / iPad" | Kiểm Safari iOS thật | PR / ghi chú |
| --- | --- | --- | --- | --- |
| tsudev-standards | ✅ v6.3.0 (PR #81 chờ duyệt) | - | - | |
| sound-db | ⬜ | ⬜ | ⬜ | |
| qulythuchi | ⬜ | ⬜ | ⬜ | |
| tsuscan | ⬜ | ⬜ | ⬜ | |
| lotus-share | ⬜ | ⬜ | ⬜ | chỉ chiều nhận |
| app-la-ban | ⬜ | ⬜ | ⬜ | cần bản web la bàn |
| tsudev `/apps` | - | ⬜ | - | sau các repo |

## 4. Điều kiện đóng

Mọi hàng mục 3 ✅ hoặc "không áp dụng" có lý do; HOẶC H1 xong và AP2 có TestFlight cho repo đó (bản web vẫn giữ).

## 5. Kết quả xử lý

- 25/11/2026 - projects-05: mở phiếu; tsudev-standards v6.3.0 PR #81; bản sao vào `logs/handover/` của 5 repo có iOS
  (chưa commit - phiên repo tự commit cùng PR AP2/AP3). Không có phiên đang mở ở 5 repo đó.
