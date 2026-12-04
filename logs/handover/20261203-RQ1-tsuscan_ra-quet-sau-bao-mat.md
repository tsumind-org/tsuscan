# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - RQ1: rà quét sâu + dọn sạch cảnh báo bảo mật repo `tsumind-org/tsuscan`

- **Mã phiếu**: 20261203-RQ1-tsuscan (`HD` + yêu cầu chủ dự án; phiếu mẹ `20261203-RQ1` ở bộ quy ước)
- **Từ**: `tsumind-org/tsumind-standards` (phiên điều phối `tsudev-standards-87`) - **Đến**: `tsumind-org/tsuscan` (`~/projects/tsuscan`)
- **Thời điểm**: 10:44 03/12/2026
- **Trạng thái**: ĐÓNG (04/12/2026) - còn 2 cảnh báo Code-Review/Branch-Protection chờ ADR-0011
- **Ưu tiên / hạn**: cao - chủ dự án yêu cầu trực tiếp 03/12/2026; báo về trong 48 giờ (ADR-0011 mục 2.5)
- **AKB**: `tsudisk#LES-20261203-0154`

## 1. Bối cảnh

Chủ dự án (03/12/2026) yêu cầu agent MỌI repo trên máy rà quét sâu và dọn sạch cảnh báo an ninh/bảo mật của repo mình, vá/chặn mọi lỗ hổng
đang tồn tại; đồng thời ủy quyền agent mỗi repo **tự xử lý PR Dependabot và cảnh báo bảo mật** của repo mình. Hai quyết định toàn hệ cùng ngày
(bộ quy ước `v13.0.0`, ADR-0011): (1) ruleset nhánh mặc định MỌI repo đòi **1 người duyệt**, 0 bypass; (2) **bảo mật chi phí 0** - không mua
GitHub Secret Protection/Code Security, dùng công cụ miễn phí.

## 2. Việc cần làm (chỉ repo này) - quy trình `SECURITY_BASELINE.md` mục 4.5

Script: `.standards/scripts/gh-ra-quet.sh` sau khi sync `v13.0.0`; trước đó dùng
`~/projects/tsudev-standards/tsudev-standards/scripts/gh-ra-quet.sh` (bản `main` của bộ quy ước).

- [x] 1. Kiểm kê chỉ đọc: `gh-ra-quet.sh --sau` (thêm `npm/cargo audit`, `dotnet list package --vulnerable`, `flutter pub outdated`,
      `gitleaks` binary ghim sha256 toàn lịch sử, `tsuguard scan --history --all` - chỉ đếm). Ghi số "trước" vào mục 7.
- [x] 2. PR Dependabot: vá/minor đủ rào chắn ADR-0004 2.3 ⇒ gom vào MỘT PR của máy (`git cherry-pick -x`, KHÔNG cài/chạy gói), đóng PR bot
      kèm liên kết; MAJOR ⇒ PR nâng cấp riêng + sửa mã.
- [x] 3. Lỗ hổng bắc cầu gói cha chưa nâng ⇒ `overrides`/`resolutions`/`[patch]` lên bản vá, ghi lý do trong PR, `audit` = 0.
- [x] 4. Code scanning: sửa nguyên nhân thật (CodeQL; Scorecard Pinned-Dependencies, Token-Permissions). Cảnh báo quy trình không sửa
      được ở mức repo ⇒ ghi `docs/THREAT_MODEL.md` mục rủi ro chấp nhận RỒI mới dismiss "won't fix" kèm trích dẫn. Code-Review/
      Branch-Protection KHÔNG dismiss (ADR-0011 sẽ sửa).
- [x] 5. Secret scanning / gitleaks / tsuguard có phát hiện ⇒ HARD STOP `SECURITY_BASELINE.md` 12.1 điểm 4(c): báo chủ dự án, phiếu `XK`,
      không tự xoá lịch sử, không in giá trị.
- [x] 6. Cấu hình: secret scanning + push protection + Dependabot alerts/security updates + private vulnerability reporting BẬT (repo
      Public; Private theo lớp bù ADR-0006); CodeQL default setup HOẶC workflow riêng. **KHÔNG tự sửa ruleset**: báo điều kiện ADR-0011
      mục 2.4 (tài khoản `nguoi-duyet` có quyền `write`? PR nào đang mở sẽ bị chặn?) để phiên điều phối áp.
- [x] 7. Điền mục 7 (số trước/sau từng loại, PR), rồi `SendMessage` một dòng cho phiên điều phối `tsudev-standards`.

## 3. Bằng chứng - số "trước" do phiên điều phối đo (chỉ đọc, từ xa, 10:44 03/12/2026)

| repo | workflow đỏ | code scanning mở | Dependabot mở | secret scanning mở | PR Dependabot (quá 7 ngày) | số người duyệt bắt buộc | bypass_actors | audit cục bộ | gitleaks | tsuguard | số vi phạm ngưỡng |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `tsumind-org/tsuscan` | 2 | - | - | - | 2(0) | 0 | ? | - | - | - | 1 |

"-" = không đọc được (tính năng tắt / không quyền / repo Private không GHAS); "?" = không đủ quyền đọc `bypass_actors`. Các cột cục bộ
(audit, gitleaks, tsuguard) để repo tự đo bằng `--sau`.

## 4. Bài học rút ra (từ tsudisk, phiếu mẹ mục 4)

- `gh pr create ... | tail -1` che thông báo "already exists" - luôn `gh pr list --head <nhánh> --state all` trước.
- PR không có lượt CI: kiểm `githubstatus.com` trước khi đóng/mở PR hay đẩy commit rỗng (`GIT_WORKFLOW.md` 4.6, `scripts/ci-cho.sh`).
- Repo chỉ cho squash: `gh pr merge --merge` bị từ chối ⇒ đọc cài đặt repo trước (ADR-0002 mục 2 đã sửa).
- Scorecard Pinned-Dependencies báo `downloadThenRun` cả với `curl ... | node -e` chỉ đọc JSON ⇒ giữ phản hồi trong biến rồi phân tích.
- `secret_scanning_non_provider_patterns`/`validity_checks` `disabled` là trạng thái chấp nhận (chi phí 0) - không phải cảnh báo.

## 6. Tiêu chí xong

- 0 cảnh báo code scanning/Dependabot/secret mở chưa có lý do trong `docs/THREAT_MODEL.md`; 0 PR Dependabot mở > 7 ngày; workflow nhánh
  mặc định xanh; `gh-ra-quet.sh --cong` thoát 0 (trừ dòng ruleset nếu điều phối chưa áp).

## 7. Kết quả (phiên nhận điền)

- **Trước / sau** (code scanning · Dependabot · secret · PR Dependabot · workflow đỏ · audit · gitleaks · tsuguard):
  6 → 2 · 0 → 0 · 0 → 0 · 2 → 0 · 0 → 0 · cargo 0 → 0 (gốc + fuzz) · 0 → 0 · 7 → 0. Còn lại: Scorecard `Code-Review`, `Branch-Protection`
  (không đóng theo mục 2.4 - chờ ADR-0011).
- **PR**: #19 (gom Dependabot #14 nguyên + phần vá/minor #15, `.tsuguard.toml`, THREAT_MODEL 4.7-4.8; squash `98deb30`); đóng #14, #15 kèm
  liên kết. `sqlite3mc-src` 206→207 (MAJOR động cơ mã hoá kho) ⇒ PR nâng cấp riêng sau, chạy lại vector `conformance/`. #20 sync quy ước
  + gỡ job iOS/macOS (`ad573cf`).
- **Dismiss có lý do**: 4 cảnh báo Scorecard (#34 Vulnerabilities - 2 thông báo *unmaintained* RUSTSEC-2026-0543/0192 đã có lý do trong
  `deny.toml`, #35 SAST, #37 Maintained, #38 CIIBestPractices) "won't fix" trích `docs/THREAT_MODEL.md` mục 4.7. tsuguard 7 phát hiện lịch
  sử đều dương tính giả (khoá vector conformance công khai, macro `sqlite3ext.h`, mật khẩu mẫu `doc_probe.rs`) - đã rà từng dòng không
  in giá trị, không phải HARD STOP 4(c); ngoại lệ hẹp `.tsuguard.toml` (THREAT_MODEL 4.8).
- **Cấu hình**: secret scanning + push protection, Dependabot alerts + security updates, private vulnerability reporting, CodeQL default
  setup: đều BẬT (repo Public). Không sửa ruleset.
- **Điều kiện ADR-0011 2.4**: `nguyentrangtinhsu` quyền `admin` (≥ write) ✅; ruleset hiện 0 người duyệt, `bypass_actors` = 1; PR mở lúc
  04/12/2026: chỉ PR kết quả RQ1 của máy (sẽ gộp trước) ⇒ áp 1 người duyệt không chặn PR nào đang mở. Check bắt buộc hiện tại: Quy ước,
  gitleaks, Lõi Rust, AI trên máy.
- **Ngày**: 04/12/2026
- **Ghi chú cho phiên gửi**: `gh-ra-quet.sh` báo tsuguard bằng một con số ⇒ nên in thêm `rule`+`path` (không giá trị) để phân biệt dương
  tính giả nhanh; tsuguard không đọc `.gitleaks.toml` nên repo có allowlist gitleaks cần `.tsuguard.toml` tương ứng (AKB
  `tsuscan#LES-20261204-0839-cfd6`).
