# PHIẾU ĐIỀU PHỐI AP2 - Quy trình Apple (iOS, iPadOS, macOS) thống nhất cho mọi project: CI/CD từ Ubuntu, ký, TestFlight

- **Mã phiếu**: 20261125-AP2 - **Từ**: điều phối `projects-4c`, 25/11/2026 - **Trạng thái**: MỞ
- **Yêu cầu chủ dự án (25/11/2026)**: mọi project TsuDEV có bản Apple được xây dựng và phát triển theo MỘT quy trình
  triển khai thống nhất, chuyên nghiệp: dựng trên GitHub Actions macOS, tự ký và đẩy lên TestFlight/App Store, cài được
  trên iPhone (kể cả iPhone 8 dùng thử), iPad, Mac; làm hoàn toàn từ Ubuntu/WSL2, không cần Mac.
- **Chuẩn**: tsudev-standards **v6.2.0** `docs/APPLE_CICD.md` v1.0.0 (đọc HẾT trước khi làm; phiếu này chỉ chia việc).
  Tệp đi kèm trong bộ quy ước: `scripts/apple/setup_apple_signing.sh`, `scripts/apple/apple-apps.tsv`,
  `templates/apple/apple-testflight.yml`. Workflow dùng chung: `tsudev-org/.github/.github/workflows/apple-ios-testflight.yml`
  (SHA ghim ở mục 2).
- **Kế tiếp**: `20261119-AP1` (mẫu `apple.yml` không ký, bài học 1-13 vẫn hiệu lực). Liên quan: `20261125-PRO3` (Pro
  trên iOS = StoreKit `com.tsudev.pro.nam`), `STORE_SUBMISSION` 4.3.

## 0. Mọi agent MUST đọc - tóm tắt APPLE_CICD.md

1. iOS chỉ qua **App Store / TestFlight**. `MUST NOT` đăng `.ipa` lên Release, nguồn AltStore/SideStore, "ký IPA".
2. Bundle ID = `applicationId` = `com.tsudev.<ma>` (phần mở rộng `.<Ten>`), không đổi. Theo `scripts/apple/apple-apps.tsv`.
3. Bí mật `APPLE_DIST_P12_BASE64`, `APPLE_DEVID_P12_BASE64`, `APPLE_P12_PASSWORD`, `APPLE_ASC_KEY_P8_BASE64` +
   biến `APPLE_ASC_KEY_ID`, `APPLE_ASC_ISSUER_ID` ở **environment `apple`** (chỉ `main` + `v*`); `APPLE_TEAM_ID` biến
   repo. Do **điều phối** đặt bằng `setup_apple_signing.sh push` - phiên repo KHÔNG tự đặt, không tạo tên khác.
4. Ghim: `macos-26` + `Xcode_26.6` (chặn beta), Flutter nhãn + commit, Action theo SHA. Deployment target **15.0-16.0**.
5. `Info.plist` `MUST` có `ITSAppUsesNonExemptEncryption` đúng sự thật (thư viện mã hoá riêng ⇒ `true`); không chắc ⇒
   hỏi chủ dự án. `PrivacyInfo.xcprivacy` `MUST` có trong gói.
6. Nhãn `vYY.M.DDNN` ⇒ TestFlight; đẩy `main` chỉ khi biến `APPLE_TESTFLIGHT_ON_PUSH=true`. `NN = 99` dành cho CI.
7. Chưa có Apple Developer Program: vẫn làm ĐỦ phần repo (mục 1), `team-id-pin: ''` ⇒ job tự bỏ qua. Không cần tài khoản.
8. Commit/PR không ghi đồng tác giả AI; mỗi repo một PR, CI xanh trước khi gộp; ghi kết quả vào STATE/phiếu của repo.

## 1. Việc theo repo

| Repo | Việc AP2 (phiên của repo làm, PR riêng) |
| --- | --- |
| **tsudev-org/sound-db** (`apps/app`, `com.tsudev.sounddb`) - **PILOT** | (a) Thêm `PrivacyInfo.xcprivacy` (+ 4 dòng `project.pbxproj`, mẫu lotus-share); (b) xác minh khai mã hoá (dùng `ring` ⇒ nhiều khả năng `true`) - hỏi chủ dự án nếu không chắc; (c) `apple.yml` theo AP1 (`macos-26`, `Xcode_26.6`); (d) `.github/workflows/apple-testflight.yml` từ `templates/apple/` (`app-dir: apps/app`, `extension-ids: ''`, Flutter 3.47.9 + commit đang ghim) |
| **tsudev-org/qulythuchi** (`apps/app`, `com.tsudev.qulythuchi` + `.QuickWidget`) | (a) `Info.plist` thêm `ITSAppUsesNonExemptEncryption = true` (libsodium; CI đã chặn `false`); (b) `apple.yml` đổi `macos-15` + `ls | sort -V` ⇒ `macos-26` + `Xcode_26.6`; (c) tệp gọi `apple-testflight.yml` (`extension-ids: com.tsudev.qulythuchi.QuickWidget`, Flutter 3.50.1); (d) màn mua Pro trên iOS = StoreKit `com.tsudev.pro.nam` + `ProPurchaseSheet` (tsudev_ui v0.6.0) |
| **tsudev-org/tsuscan** (`apps/app`, `com.tsudev.tsuscan`) | (a) `PrivacyInfo.xcprivacy`; (b) xác minh khai mã hoá (E2EE ⇒ nhiều khả năng `true`, đang `false`); (c) `apple.yml` (đang có `app-platforms.yml` - gộp hoặc thêm job theo AP1); (d) tệp gọi `apple-testflight.yml` |
| **tsudev-org/lotus-share** (`app`, `com.tsudev.lotusshare` + `.ShareExtension`) | (a) xác minh khai mã hoá (đang `false`; rustls/WebRTC ⇒ AP1 bài học 8); (b) `apple.yml` ⇒ `macos-26` + `Xcode_26.6`; (c) `release-lotus.yml`: thêm `environment: apple` cho job macOS ký Developer ID; THAY job `ios` bằng tệp gọi `apple-testflight.yml` (tránh tải lên hai lần); (d) `tools/day-khoa-apple.sh` ⇒ ghi chú dùng `setup_apple_signing.sh` của bộ quy ước. 👤 xin quyền multicast trước lần archive đầu |
| **tsudev-tsudev/app-la-ban** (`app`, `com.tsudev.laban`) | (a) `PrivacyInfo.xcprivacy`; (b) thêm khoá `ITSAppUsesNonExemptEncryption` (chưa có); (c) `apple.yml` (chỉ job iOS); (d) tệp gọi `apple-testflight.yml`. Repo ở tài khoản cá nhân: KHÔNG chuyển/đổi tên trong phiếu này (quy tắc tên repo cũ ở `~/.claude/CLAUDE.md`) |
| **tsudev-ui-flutter** | Không có app. Giữ `ProPurchaseSheet` cho màn mua StoreKit; không việc AP2 |
| **tsufiles, tsuswico, tsucwico, tsucontact, tsutramon, tsudisk, tsugamelabs/*** | Không có `ios/`: không làm. Có bản macOS sau này ⇒ `APPLE_CICD.md` mục 8.5 |
| **tsudev-standards** | ✅ v6.2.0 (PR #80) |
| **tsudev-org/.github** | ✅ `apple-ios-testflight.yml` (#6, #7) |
| Không áp dụng | Repo UBND/xanuicam, b4djl1h-cmdb, mieubathuong, homebrew-tap, scoop-bucket, linux-packages |

## 2. Workflow dùng chung - SHA ghim

`uses: tsudev-org/.github/.github/workflows/apple-ios-testflight.yml@179e7710c115adce84430655b0dfa916cb04a846` (đã có sẵn trong
`templates/apple/apple-testflight.yml` của bộ quy ước v6.2.0 - chép nguyên). Dependabot `github-actions` tự mở PR khi
SHA đổi.

## 3. Việc của điều phối (sau khi có tài khoản)

1. 👤 H1-H9 (`APPLE_CICD.md` mục 6): Apple Developer Program, khoá API Team Key **Admin**, App Record, tester iPhone 8,
   quyết định khai mã hoá từng app, multicast (lotus-share), Developer ID, thoả thuận Paid Apps.
2. `setup_apple_signing.sh init` → `cert-dist` → `backup` → `register-bundles` → `push --repos <pilot>` → `verify`.
3. Pilot sound-db: PR điền `team-id-pin`, chạy tay, `builds com.tsudev.sounddb`, 👤 cài trên iPhone 8.
4. Theo đợt ≤ 3 repo; ghi kết quả bảng mục 4.

## 4. Bảng theo dõi

| Repo | Phần repo (mục 1) | Bí mật (điều phối) | Pilot / TestFlight | Ghi chú |
| --- | --- | --- | --- | --- |
| tsudev-standards | ✅ v6.2.0 | - | - | PR #80 |
| tsudev-org/.github | ✅ | - | - | #6, #7 |
| sound-db | ⬜ | ⬜ | ⬜ PILOT | |
| qulythuchi | ⬜ | ⬜ | ⬜ | |
| tsuscan | ⬜ | ⬜ | ⬜ | |
| lotus-share | ⬜ | ⬜ | ⬜ | chờ multicast |
| app-la-ban | ⬜ | ⬜ | ⬜ | tài khoản cá nhân |

## 5. Điều kiện đóng

Mọi repo có `ios/` đạt DoD `APPLE_CICD.md` mục 15 (trừ dòng TestFlight khi chưa có tài khoản ⇒ ghi "chờ H1").

## 6. Kết quả xử lý

- 25/11/2026 - projects-4c: mở phiếu. Bộ quy ước v6.2.0 (`APPLE_CICD.md`, `scripts/apple/`, `templates/apple/`),
  workflow dùng chung `tsudev-org/.github`. Bản sao phiếu vào `logs/handover/` của 5 repo có iOS (chưa commit - phiên
  repo tự commit cùng PR AP2).
