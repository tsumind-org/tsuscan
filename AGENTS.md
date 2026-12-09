# AGENTS.md - tsuscan (TsuScan)

> **ĐỌC FILE NÀY ĐẦU TIÊN trong mọi phiên làm việc mới.**

## Phần A - Quy ước chung của hệ sinh thái (KHÔNG SỬA Ở ĐÂY)

Toàn bộ quy ước chung nằm trong bản sao chỉ-đọc tại
[`.standards/AGENTS.md`](.standards/AGENTS.md). `MUST` đọc file đó trước.

Bản quy ước repo này đang dùng: xem [`.standards-version`](.standards-version).

| Cần gì | Đọc file nào |
| --- | --- |
| Điểm vào, nguyên tắc chung | `.standards/AGENTS.md` |
| Quy trình phiên, khóa file, bàn giao | `.standards/docs/AGENT_PROTOCOL.md` |
| Bảo mật bắt buộc | `.standards/docs/SECURITY_BASELINE.md` |
| Quy tắc `.gitignore` | `.standards/docs/GITIGNORE_POLICY.md` |
| Nhánh, commit, PR, phát hành | `.standards/docs/GIT_WORKFLOW.md` |
| Đăng nhập, đăng ký, xác minh tài khoản | `.standards/docs/AUTH_AND_ACCOUNT.md` |
| Giao diện và token | `.standards/docs/DESIGN_SYSTEM.md` |
| Bảng bản ghi, bộ chọn số bản ghi | `.standards/docs/DATA_TABLE.md` |
| Logo, favicon, icon ứng dụng | `.standards/docs/BRAND_ASSETS.md` |
| tsumind.com, ảnh đại diện, trang hồ sơ | `.standards/docs/ECOSYSTEM_IDENTITY.md` |
| Cấu trúc thư mục | `.standards/docs/PROJECT_STRUCTURE.md` |
| Chọn ngôn ngữ, framework | `.standards/docs/LANGUAGE_SELECTION.md` |
| Hạ tầng 0 đồng | `.standards/docs/FREE_TIER_STACK.md` |
| Trình soạn thảo nội dung | `.standards/docs/RICH_TEXT_EDITOR.md` |
| Tìm kiếm và lọc tiếng Việt | `.standards/docs/SEARCH_AND_FILTER.md` |
| Kiểm thử và chất lượng mã | `.standards/docs/TESTING_QUALITY.md` |
| Khả năng truy cập | `.standards/docs/ACCESSIBILITY.md` |

`MUST NOT` sửa bất kỳ file nào trong `.standards/`. Cần đổi quy ước thì mở đề
xuất tại repo `tsumind-standards` theo `.standards/docs/SYNC.md` mục 1.

## Phần B - Riêng của repo này

### B.1. Repo này là gì

- **Loại**: app di động + desktop + web app + website + dịch vụ (monorepo, hình trạng B của `PROJECT_STRUCTURE.md`)
- **Sản phẩm**: TsuScan - quét tài liệu xử lý trên thiết bị, OCR tiếng Việt, dữ liệu chỉ ở thiết bị (đồng bộ TsuLink nội bộ + `.tsubak`). Repo `tsumind-org/tsuscan`.
- **Stack**: Rust (`crates/*`, lõi dùng chung; `tsulink`/`tsubak` từ P8/P9), Flutter (`apps/app`) qua `flutter_rust_bridge`,
  Astro (`apps/site`). Không máy chủ (ADR-0013 bỏ `services/sync-api`). Lý do: `docs/adr/0001-*`, `0013-*`.
- **Hạng xác thực**: không tài khoản (bộ quy ước ADR-0008); chỉ khóa app cục bộ PIN/sinh trắc. Mạng chỉ E1-E5 khai ở
  `network-egress.json` (cổng 5f). ADR-0013 thay ADR-0003.
- **Nền tảng theo giai đoạn** (`LANGUAGE_SELECTION.md` 5.3): website → Windows (x64) → Android; Linux/macOS/iOS
  DỪNG (bộ quy ước ADR-0009, ADR-0012 repo); đang ở GĐ1 (chưa phát hành). Chi tiết + cổng chuyển: `docs/ARCHITECTURE.md` mục 7
- **Website sản phẩm** (`PRODUCT_POLICY.md` 5.1): `scan.tsumind.com` (chưa dựng - P11); bố cục khai ở
  `docs/ARCHITECTURE.md` mục 8
- **Mức phân loại dữ liệu cao nhất**: **D3** (giấy tờ tùy thân, hợp đồng, hồ sơ) - mọi thay đổi đụng mã hóa/đồng
  bộ/xác thực/bộ đọc dữ liệu không tin cậy `MUST` có phiếu rà soát theo `.standards/docs/templates/SECURITY_REVIEW.md`.
- **Người liên hệ khi có sự cố**: chủ dự án TsuMIND (GitHub `tsumind-tsudev`). <!-- TMNC-EXCEPTION: tên tài khoản GitHub -->
- **Agent chính**: agent-scan. Kế hoạch theo phase: `docs/PLAN.md`. Tính năng: `docs/FEATURES.md`.

### B.2. Chạy trong 5 phút

```bash
./scripts/check-standards.sh
cargo test --workspace                                # lõi Rust (từ P1)
export PATH="$HOME/tools/flutter-3.47.8/bin:$PATH"    # Flutter 3.47.8 = bản CI ghim (~/tools/flutter là 3.50.1, KHÔNG dùng)
cd apps/app && flutter test && flutter run -d linux
```

### B.3. Ranh giới sở hữu file

| Vùng | Chủ sở hữu | Ghi chú |
| --- | --- | --- |
| `crates/tsuscan-imaging`, `crates/tsuscan-ml` | agent-scan (ảnh/AI) | Đổi thuật toán ⇒ chạy lại bộ đo `testdata/`, không hạ ngưỡng |
| `crates/tsuscan-doc` | agent-scan (tài liệu) | |
| `crates/tsuscan-vault` | agent-scan (mật mã) | Đổi định dạng phong bì ⇒ tăng phiên bản + sinh lại `conformance/` CÙNG PR |
| `crates/tsuscan-scanner` | agent-scan (phần cứng) | |
| `apps/app` | agent-scan (app) | |
| `apps/site` | agent-scan (web) | |
| `docs/adr` | agent-scan | ADR đã chấp nhận chỉ được thay bằng ADR mới |

### B.4. Điểm lệch chuẩn đã biết

| Lệch ở đâu | Vì sao | Kế hoạch |
| --- | --- | --- |
| Tên repo `tsuscan` thay vì dạng có tiền tố hệ (`ECOSYSTEM_IDENTITY.md` mục 3) | Theo cách đặt tên mới của hệ (tsufiles, tsucontact, tsuswico), chủ dự án chốt 18/11/2026; `NAMING_CONVENTION.md` mục 3.4 nay đã ghi `tsuscan` | Không cần đề xuất thêm |
| Logo riêng (cú + tia quét) từ 04/12/2026, chưa có SVG | Chủ dự án giao ảnh raster; vector hoá tự động mất quầng sáng (`assets/brand/README.md` mục 2) | Có tệp vector gốc ⇒ thêm `mark.svg`; đổi logo = thay `assets/brand/source/original/` + `tools/brand/*` |
| iOS/macOS: giữ mã `ios/`, `macos/` (không dựng), job CI Apple đã gỡ 04/12/2026 | Thứ tự nền tảng tuyệt đối (bộ quy ước ADR-0009 2.4, phiếu UT1/KN5R): Linux, macOS, iOS dừng; Windows chỉ x64 | Không việc iOS/macOS mới; tới GĐ3 hỏi chủ dự án ngày, khôi phục job theo `docs/adr/0012-*.md` mục 3 |
| Bản thử nghiệm Android trước Windows hoàn thiện (thứ tự tuyệt đối ADR-0009 bộ quy ước) | Chủ dự án duyệt 09/12/2026 - luồng cốt lõi là camera điện thoại (`docs/adr/0016-*.md`) | Bản ổn định Android + Play chờ Windows hoàn thiện (P10); hết lệch khi đó |
| Giấy phép AGPL-3.0 | Dữ liệu D3, bản phái sinh phải công khai mã | ADR-0004 |
| Mô hình OCR tải từ `huggingface.co` (E2 chỉ cho GitHub Releases/CDN TsuMIND/cửa hàng) | Có từ P7c (ADR-0011), trước ADR-0008 | Trước bản phát hành đầu tiên: chép lên GitHub Releases của repo, đổi `url`, bỏ khỏi `update_hosts` (ADR-0013 mục 2.2) |

### B.5. Việc riêng của repo cần biết trước khi sửa

- KHÔNG bao giờ commit giấy tờ thật của người thật vào `testdata/`. Ảnh mẫu tự tạo (giấy tờ giả in ra) hoặc giấy phép mở.
- KHÔNG gửi ảnh/chữ OCR/bất kỳ dữ liệu người dùng nào lên internet (ADR-0002, ADR-0013); chỉ đồng bộ TsuLink trong mạng
  nội bộ. Thêm URL/thư viện mạng ⇒ khai `network-egress.json` đúng E1-E5, chạy `.standards/scripts/check-network-egress.sh`.
- Mô hình AI không vào git: chỉ sửa `models/manifest.toml`.
- `.gitignore` chuẩn có mẫu `*secret*`, `*password*`, `*.key`: đặt tên file mã nguồn tránh các từ này hoặc thêm ngoại lệ
  có lý do; luôn chạy `git check-ignore -v <file>` khi file mới "biến mất".
- gh: chạy `gh api user -q .login` trước gh/push (phải là `tsumind-tsudev`); không `gh auth switch`. <!-- TMNC-EXCEPTION: tên tài khoản GitHub -->
- KHÔNG tạo/đổi tên repo thành các tên cũ bị cấm trong `~/.claude/CLAUDE.md`.
