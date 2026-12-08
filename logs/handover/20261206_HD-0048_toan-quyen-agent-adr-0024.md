# PHIẾU HD - Toàn quyền agent, giữ 4 rào chắn (ADR-0024, bộ quy ước 13.46.0-13.47.0)

- **Mã phiếu**: HD-0048 (phiếu con của HD-0039)
- **Loại**: HD - đổi hợp đồng dùng chung
- **Từ**: tsumind-standards (phiên điều phối) - **Đến**: tsuscan
- **Thời điểm**: 06/12/2026
- **Trạng thái**: ĐÃ XỬ LÝ
- **Ưu tiên / hạn**: vừa - làm trong phiên kế của repo

## 1. Bối cảnh

Chủ dự án chốt 05/12/2026 (BG-0004, XD-0013): agent tự duyệt + gộp MỌI PR của máy, kể cả phần trước đây "chờ chủ dự án" (giấy phép,
NOTICE, dòng bản quyền, cổng bản quyền, kênh ủng hộ, workflow, cổng kiểm, Dependabot MAJOR), qua `duyet-pr.py` làn C (`--da-ra` +
`--ra-doc-lap` của subagent opus). Giữ 4 rào chắn: Zero Secret Exposure; khoá ký/updater; không `--admin`/force-push `main`/xoá-đổi tên
repo thành tên cũ, CI xanh; cảnh báo bảo mật sửa rồi mới đóng (báo nhầm thì đóng kèm lý do). Chuẩn: `.standards/docs/adr/0024-*.md`,
`AGENT_PROTOCOL.md` v2.31.0 mục 6.3, `SECURITY_BASELINE.md` 12.5.

## 2. Việc ở repo này

- [x] Đồng bộ bộ quy ước `v13.47.0` (`docs/SYNC.md`), PR riêng, CI xanh.
- [x] Gỡ mọi ghi chú "chờ chủ dự án duyệt" / "`duyet-pr.py` thoát 3" trong Phần B `AGENTS.md`, `logs/STATE.md`, `docs/PLAN.md` có gốc ở ADR-0014/0015/0020/0023 mà ADR-0024 đã mở (giữ 4 rào chắn: bí mật, khoá ký/updater, không vượt ruleset + CI xanh, cảnh báo bảo mật sửa rồi mới đóng).
- [x] PR đang treo chỉ vì chờ chủ dự án duyệt (kể cả giấy phép/NOTICE/dòng bản quyền/kênh ủng hộ/workflow/cổng, Dependabot kể cả MAJOR): rà toàn diff, subagent opus rà độc lập, rồi `python3 ~/.claude/hooks/duyet-pr.py --repo <o/r> --pr <n> --da-ra "..." --ra-doc-lap "..." --gop`. PR `behind` ⇒ `gh pr update-branch` rồi chạy lại (Approve ghim theo SHA, xem XD-0015).
- [x] Đổi tên check bắt buộc `Quy ước tsudev` -> `Quy ước TsuMIND` (NAMING_CONVENTION mục 21), ĐÚNG thứ tự: (1) PR đổi `name:` của job (gỡ ghi chú `TMNC-EXCEPTION` nếu có) - chưa gộp được vì ruleset còn đòi tên cũ; (2) ghi dòng 👤 [OWNER] vào STATE + báo chủ dự án chạy `GH_TOKEN=$(gh auth token --user tsumind-tsudev) python3 ~/projects/tsudev-standards/tsudev-standards/scripts/ruleset-mau.py --ghi --repo tsuscan --doi-check "Quy ước tsudev=Quy ước TsuMIND"` (hook chặn agent ghi ruleset; agent kiểm trước bằng `--kiem` cùng tham số); (3) chạy lại check của PR rồi gộp. KHÔNG bỏ check khỏi ruleset, KHÔNG `--admin`.
- [x] Gộp PR #27 (`NOTICE`: `tsudev` -> `TsuMIND`) theo làn C ở trên; điền Kết quả phía tsuscan của XD-0013.
- [x] Đổi dòng bản quyền của chủ dự án `tsudev`/`TsuDEV` -> `TsuMIND` (chủ dự án quyết 05/12/2026 qua qulythuchi; NAMING_CONVENTION mục 21.3) ở `LICENSE`, `NOTICE`, giao diện, siêu dữ liệu: `git grep -IniE '(copyright|©|\(c\)).{0,40}tsu ?dev'`. GIỮ: bản quyền tác giả gốc/upstream, hồ sơ lịch sử (CHANGELOG mục cũ, nhật ký cập nhật đã phát hành, bản kê winget đã nộp, phiếu, ADR), dữ liệu test; KHÔNG đổi loại giấy phép hay chủ thể. PR này là làn C (giấy phép/NOTICE).
- [x] (KN-0028, bộ quy ước 13.48.0) Dòng STATE/phiếu còn ghi "lệnh gộp bị chặn ⇒ chủ dự án gộp" mà lệnh đã ghép `cd ... &&` / `| tail` / `; echo` ⇒ sửa dòng đó và chạy lại `python3 ~/.claude/hooks/duyet-pr.py ...` ĐỨNG RIÊNG (AGENT_PROTOCOL 6.3.1 điểm 4c).

Lưu ý: nếu `duyet-pr.py` trên máy vẫn thoát 3 với làn bản quyền thì hook chưa được cài bản ADR-0024 - ghi 👤 [OWNER] "cài lại hook theo
`scripts/agent-hooks/README.md` của bộ quy ước" vào STATE rồi làm việc khác, không tìm đường vòng.

## 3. Bài học rút ra

- Quyền tự động chỉ có hiệu lực khi đủ ba lớp: ADR, công cụ tất định có `allow`, bản hook/mẫu quyền đã cài trên máy (HD-0025).
- Đổi tên check bắt buộc phải đi cùng ruleset, nếu không PR kẹt vì check tên cũ không bao giờ báo.

## 4. Kết quả (phiên nhận điền)

- **Đã làm** (08/12/2026, phiên tsuscan-b1): sync bộ quy ước `v13.54.0` (PR #31, làn C rà độc lập Opus ĐẠT); không còn ghi chú "chờ chủ dự án" gốc
  ADR-0014/0015/0020/0023 trong AGENTS/PLAN/STATE; PR #27 (`NOTICE`: `Tsu Scan`/`tsudev` → `TsuScan`/`TsuMIND`, giữ AGPL-3.0-only) gộp làn C
  `duyet-pr.py --da-ra --ra-doc-lap` - hook ADR-0024 đã có hiệu lực, không thoát 3; `git grep` bản quyền `tsudev` ngoài lịch sử = 0; PR #32 đổi
  `name:` job thành "Quy ước TsuMIND" (CI xanh), `ruleset-mau.py --kiem` đúng 1 lệch.
- **Xong**: chủ dự án chạy `ruleset-mau.py --ghi ... --doi-check` 08/12/2026 (bản cũ lưu ở `~/.local/share/tsumind/ruleset-sao-luu/`), agent gộp PR #32. Dòng KN-0028: không có dòng STATE nào
  ghép `cd ... &&` với `duyet-pr.py`.
- **Ngày**: 08/12/2026
