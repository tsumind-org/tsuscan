# STATE.md - Trạng thái project Tsu Scan

> Agent đọc file này ở đầu mỗi phiên và cập nhật ở cuối mỗi phiên.
> Quy trình: `.standards/docs/AGENT_PROTOCOL.md`. Kế hoạch tổng: `docs/PLAN.md`.

## Hàng đợi task (làm từ trên xuống)

- [x] 31/12/2026: công bố `26.12.3102` (HD-0330): VirusTotal 0/74, bản kê đã nâng, website đổi số bản và SHA-256. Còn: thử "Cập nhật ngay" từ 26.12.1402 trên máy thật.
- [x] 25/12/2026: nâng `tsubak` lên tsulink v0.13.2 (LO-0025), bỏ phần chừa lề bản kê tạm khi xuất `.tsubak`. Vào bản phát hành kế.
- [ ] **Phase P12 - bản chính thức Android `26.12.1402`** (chủ dự án 14/12/2026 "phát hành bản Android hoàn chỉnh"; 15/12 uỷ quyền agent tự chọn
  phương án tối ưu; P9 TsuLink sang bản sau): ĐÃ CÔNG BỐ 14/12 23:51 (Release latest, không Pre-release, VirusTotal 0/73), bản kê
  `tsuscan.github.latest = 26.12.1402`, website `scan.tsumind.com` "Bản chính thức" (PR #85). Phiếu WEB-0039 (website chính), KN-0060 (bộ quy ước)
  đã gửi + nhắn. Thẻ `v26.12.1401` có nhưng KHÔNG có Release (run huỷ trước ký). "Cập nhật ngay" beta.2 → 26.12.1402 trên M32 ĐẠT
  (15/12). **Còn**: app chưa tự mở lại sau khi cài (APP_INTEGRITY 2.7 bước 4) - mục mới trong PLAN P12. Đẩy thẻ in "Bypassed rule violations": tài khoản máy được vượt ruleset thẻ, thẻ vẫn tạo.
- [x] **P7b chạy thật trên Galaxy M32** (14/12/2026): đạt sau khi sửa bút đánh dấu (chi tiết phiếu `20261124-08` mục 7) ⇒ phiếu đó XONG.
- [x] **P7a chạy thật trên Galaxy M32** (14/12/2026): đạt hết (chi tiết phiếu `20261124-08` mục 7). Còn P7b (chú thích/ký/che) trên máy thật.
- [x] **Phase AND1 - chỉ Android, dừng Windows** (chủ dự án 14/12/2026, ADR-0017): gỡ job CI Windows (`app-platforms.yml`), giữ mã
  `apps/app/windows/`; AGENTS/ARCHITECTURE/PLAN (P10 ⏸, huy hiệu C4-C7 ⏸)/README/FEATURES/ghi chú phát hành; website bỏ Windows + khối máy
  scan. Phiếu XD-0064 (bộ quy ước, ngoại lệ ADR-0009), WEB-0038 (website chính). Kế tiếp: P9 (TsuLink Android ⇄ Android) hoặc P12 bản ổn
  định Android đầu tiên - hỏi chủ dự án khi tới.
- [ ] **Cập nhật bắt buộc (modal "Cập nhật ngay")** (15/12: thử trọn vòng trên M32 ĐẠT - modal, tải, kiểm, cài đè giữ dữ liệu) (chủ dự án 14/12/2026): phía app đủ (A2, có cả modal bản không chính thức). Đã bật biến
  `PHAT_HANH_SAN_SANG=true`; `kenh-phat-hanh.yml` thêm bước bỏ qua khi chưa có Release chính thức (script đỏ 404 - phiếu **LO-0037**). Bản `-beta` theo
  quy ước không nâng bản kê ⇒ modal chỉ hiện từ bản CHÍNH THỨC đầu tiên (không còn chờ Windows - ADR-0017; chủ dự án bấm công bố ⇒ sự kiện
  `release: published` ⇒ nâng `latest` ngay). Còn: thử trọn vòng trên M32 sau bản chính thức đầu tiên. Đề xuất bắt buộc toàn hệ: phiếu **HD-0211**.
- [x] **Rà quét định kỳ 14/12/2026**: vi phạm duy nhất là Fuzz định kỳ đỏ do `fuzz/Cargo.lock` lệch (`--locked`), không phải lỗi fuzz.
  PR #79 sửa lock + CI kiểm lock của fuzz (rà độc lập ĐẠT); Fuzz chạy tay trên `main` (run 49246687401) xanh ⇒ rà lại: không vi phạm.
- [x] **Rà đổi tên tsudev → tsumind** (chủ dự án 14/12/2026): repo không còn chỗ đổi được; `check-naming` nghiêm ngặt ĐẠT. Còn chờ bên khác:
  khoá `tsudev.pagesize` (XD-0010) và đường bản kê `/.well-known/tsudev/` (**XD-0062** mới, đường `tsumind` còn 404). Đã gỡ app cũ
  `com.tsudev.tsuscan` 26.11.1901 khỏi Galaxy M32 (chủ dự án uỷ quyền).
- [x] **BG-0008 - màu biểu tượng + xanh dương tươi** (XONG 14/12/2026): PR #75 + #76 ĐÃ GỘP, website deploy, phiếu WEB-0036 (website chính
  nhận, xử lý ở ngữ cảnh mới). Galaxy M32 (APK thử `com.tsumind.tsuscan.thu` dựng từ `main`, đã gỡ): Sáng + Tối thanh điều hướng, chip, màn
  camera chế độ Sáng ĐẠT. Bẫy: dựng APK release arm64 lần đầu ~32 phút, adb rớt `offline` trong lúc đó ⇒ cắm lại cáp + cho phép gỡ lỗi USB.
- [ ] **Phase A4 - beta.2 + Galaxy M32** (13/12/2026 tối): PR #73 (phiên bản `26.12.1301`) ĐÃ GỘP; thẻ `v26.12.1301-beta.2` ký (chủ dự án duyệt
  Environment `release` - agent `tsumind-tsudev` không nằm trong Required reviewers, đổi là quyết định chủ dự án + ADR), VirusTotal sạch ⇒ tự công
  bố Pre-release. Rà độc lập opus trước ký: ĐẠT CÓ ĐIỀU KIỆN (đã đáp ứng). M32 Android 13 qua USB (adb Windows `C:\Users\tsumind\tools\platform-tools`;
  WSL không thấy USB, chưa có usbipd): cài đè beta.1 → beta.2 giữ dữ liệu, khoá PIN + sinh trắc bản ký thật ĐẠT (cả vân tay lạ bị từ chối) ⇒ điều kiện phiếu rà soát A4 đủ.
  Website `tai-ve.ts`/`nhat-ky.ts` → beta.2 (PR docs/a4-beta2-m32) + phiếu WEB. **Còn**: "Cập nhật ngay" - bản kê chưa có mục `tsuscan`, XD-0056 XONG 14/12 (phiên bộ quy ước: 2 ruleset thẻ `v*`,
  `dat-versions-env.sh --kiem` ĐẠT) ⇒ CI tự nâng `latest` ở lần phát hành kế; P7a/P7b mục chưa kiểm (nâng lược đồ ĐÃ ĐẠT qua cài đè). Bẫy: adb.exe
  gọi từ WSL thỉnh thoảng `UtilAcceptVsock: accept4 failed 110` ⇒ lệnh rơi im lặng; gộp nhiều thao tác vào MỘT `adb shell "..."` và kiểm lại trạng thái (lần đầu tắt khoá app tưởng xong mà chưa ăn - kiểm `checked=` trong uiautomator).
- [x] **Phase A4 - sinh trắc Android 8/9 + OCR/camera** (13/12/2026): PR #71 ĐÃ GỘP (làn C, rà độc lập opus "đạt có điều kiện") - ép
  `androidx.biometric 1.4.0` (`androidx.core` >= 1.18 làm rỗng `FingerprintManagerCompat`, AKB ISS-20261213-1340-db0c), chữ hộp sinh trắc tiếng
  Việt; release R8 x86_64 (kênh `play` - kênh `github` dựng tại máy bị cổng toàn vẹn chặn đúng) trên API 28 ĐẠT. beta.1: tải mô hình OCR từ
  `models-v1`, OCR trang mẫu lệch 2 chỗ, tìm không dấu, camera chụp → lưu ĐẠT. Phiếu KN-0057 → bộ quy ước. Phần còn lại: xem mục beta.2 + Galaxy M32 ở trên.
- [x] **Phase A4 - thử APK trên máy ảo `a9`** (13/12/2026): beta.1 universal đã ký chạy được trên Android 9 x86_64 - mở kho, thêm trang,
  xuất `.tsubak` mã hoá, khoá PIN ĐẠT (chi tiết PLAN A4). Còn: sinh trắc thật, camera + OCR, "Cập nhật ngay" (cần `-beta.2`), 👤 điện thoại.
  Máy ảo dùng chung với qlld (phiếu XD-0060). Bẫy: phiên shell cũ chưa nhận nhóm `kvm` ⇒ `wsl --shutdown` rồi mở lại; máy tải cao ⇒
  `adb install` treo, dùng `adb push` + `pm install`.
- [x] **Phase A3 (phần làm được, 12/12/2026)**: PR #67 (logo HD-0159, sync v13.88.0) + PR #68 (`kenh-phat-hanh.yml` + `version_raise`, chạy khi
  `PHAT_HANH_SAN_SANG=true`) ĐÃ GỘP làn C (rà độc lập opus). Còn: phiếu XD-0056 (phiên điều phối đặt Environment `versions` + secret + biến repo);
  kênh `play` chờ pipeline Play; phiếu WEB-0031 (logo đổi lề) đã gửi; 👤 duyệt Environment `release` + đẩy thẻ `v26.12.DDNN-beta.1`.
- [ ] **👤 Chạy thật P7a + P7b (+ P7c) trên điện thoại** - cắm Galaxy M32 qua USB (bật gỡ lỗi USB) rồi agent tự làm theo phiếu
  `logs/handover/20261124-08_p7a-to-chuc-trang-thung-rac.md` mục 3-4; adb nay ở `~/tools/android-sdk/platform-tools/adb`
  (đường Windows cũ không còn). 02/12/2026: `adb devices` trống (kiểm lại 2 lần trong ngày).
- [x] **Phiếu NN1** (02/12/2026, PR riêng `chore/nn1-v11-1-0`): bộ quy ước v11.1.0; `docs/ARCHITECTURE.md` mục 7 (GĐ1
  Android + Windows → GĐ2 Linux + Web/PWA → GĐ3 iOS + macOS) + mục 8 (website `tsuscan.tsumind.com`, hero chạy thử
  trước/sau); AGENTS B.1 + B.4; PLAN: Phase S1 (khoảng trống 5.2), P10 chỉ Windows, P11 = website (PWA sang GĐ2).
- [x] **P7c - OCR trong app** + đặt tên thông minh, nhận diện giấy tờ, danh thiếp → vCard (04/12/2026, mốc 1-3; còn 👤
  chạy thật trên máy Android cùng P7a/P7b)
- [x] **Bộ nhận diện thương hiệu Tsu Scan** (04/12/2026): logo riêng từ `assets/brand/source/original/logo-tsuscan.png`,
  dây chuyền `tools/brand/` (Real-ESRGAN + khử pha trộn nền), 114 tệp sinh + cổng CI `build_brand.py --check`
- [x] **Phiếu RQ1, KN5R, DP-0001, DP-0003** (04/12/2026, PR #19, #20): xem "Đã hoàn thành". Còn mở: HD3/HD4R/HD9R/HH1/KN9R (tự
  duyệt, huy hiệu, chi phí 0), NB1R (kiểm kê đường mạng - khai đường E2 tải mô hình OCR), UT1 (dừng iOS/macOS/Linux - phần CI đã làm ở
  ADR-0012), CT0 (đã commit ở PR P7c - đóng phiếu).
- [x] **PR nâng `sqlite3mc-src` 206 → 207** (09/12/2026, nhánh `deps/sqlite3mc-207`): SQLite3MC 2.7.1 / SQLite 3.54.1 (khớp header
  bindings dựng sẵn); tệp mẫu `testdata/sqlite3mc/sqlite3mc-2.6.1.mcdb` sinh bằng 2.6.1 TRƯỚC khi nâng + test `sqlite3mc_compat` (mở,
  integrity, FTS, ghi tiếp, sai khoá); conformance trùng byte, libsodium ĐẠT; `.so` +11,8 KB; phiếu `docs/security-reviews/20261209-sqlite3mc-2-7-1.md`. PR #48 ĐÃ GỘP (`370be65`, làn C có rà độc lập). AKB
  LES-20261209-2001-0d95; phiếu KN-0047 → tsutmylink (cũng ghim 206, đã nhắn phiên), KN-0048 → qulythuchi (SQLite3MC qua gói Dart).
- [ ] Phiếu GP1 - Google Play Console (sau P6, cần 👤 bấm gửi duyệt); PRO1/PRO2 sau P8
- [x] **Phase SYN1 - Dữ liệu chỉ ở thiết bị** (04/12/2026): ADR-0013 thay ADR-0003, `network-egress.json` (cổng 5f ĐẠT),
  PLAN (P8 = `.tsubak`, P9 = TsuLink), ARCHITECTURE/THREAT_MODEL/FEATURES/README/SECURITY/AGENTS; phiếu HD-0005 tới tsudev-ui-flutter.
  Còn mở từ phiếu NB1R: chép mô hình OCR lên GitHub Releases (trước bản phát hành đầu), chế độ máy bay + proxy (P12/P13), `/privacy` (P11).
- [x] **Phiếu DP-0005** (05/12/2026): bộ quy ước v13.42.0; không khoá ký tự quản nào (chưa phát hành) ⇒ "không áp dụng", đóng; mục
  tuyên bố liên tục khoá ghi vào P12.
- [x] **Phiếu HD-0007** (05/12/2026, PR #26 squash `1d69430`): "TsuScan", `com.tsumind.tsuscan`, `scan.tsumind.com`, cổng tên nghiêm ngặt
  trong CI; gồm TM7/TM7XR/DL1/TMD1. Còn: PR #27 (`NOTICE`) ĐÃ GỘP 08/12 làn C; đổi tên check bắt buộc
  "Quy ước TsuMIND" + ruleset XONG 08/12 (PR #32); khoá `tsudev.pagesize` chờ phiếu XD-0010 ở bộ quy ước.
- [x] **Cảnh báo Scorecard**: #36 Code-Review hết mở (09/12/2026); #33 Branch-Protection còn mở nhưng chỉ báo theo XD-0034 - ruleset `main` đã
  bắt 1 người duyệt, `bypass_actors` = 0, phần còn lại là trần ADR-0011 của bộ quy ước. Không dismiss.
- [x] **Phiếu HD-0018** (09/12/2026, nhánh `refactor/hd-0018-chi-tieng-viet`): gỡ EN, chỉ `vi`, bỏ mục Ngôn ngữ; 78 test đạt.
- [ ] **Phiếu HD-0030** (thấp, cùng P9): `TsuLinkAccessControl` khi nối `tsulink` >= 0.12.0 - không bắt buộc.
- [ ] **Phiếu tồn đọng** (nhận 02/12/2026, thứ tự đề xuất): (1) SEC3 + GH1 rà soát/dọn repo; (2) TM7 + TM7XR + DL1 + TMD1
  đổi tên TsuMIND (định danh `com.tsudev.tsuscan` chưa phát hành ⇒ đổi trước bản công khai đầu tiên, theo `TSUMIND_MIGRATION.md`
  0.5.1); (3) LG4 + PRO3 + QR1 + MH1 khi làm tài khoản/Pro (sau SYN1); (4) SEC2 + UI2 + TK1 cùng P11 website; (5) INT1 cùng P12;
  (6) AP3 (PWA, GĐ2) + AP2 (Apple, GĐ3). AM1 (agent tự merge PR của máy) hiệu lực ngay.
- [x] S1 - Gia cố ngôn ngữ mạnh 5.2 (04/12/2026, PR #23, #24)
- [x] P8 - Sao lưu `.tsubak` (ADR-0013 mục 2.3) - PR #29 (`601b147`) + PR #34 (luồng, bỏ trần RAM, 2 việc rà độc lập) - 08/12/2026
- [x] **Phiếu HD-0048** (06/12/2026, ADR-0024): sync `v13.54.0` (PR #31), PR #27 `NOTICE` → TsuMIND, đổi check bắt buộc "Quy ước TsuMIND"
  (chủ dự án chạy `ruleset-mau.py --ghi --doi-check` 08/12, agent gộp PR #32) - XONG 08/12/2026.
- [x] **Phiếu DP-0010.tsuscan** (08/12/2026): sync `v13.54.0` (>= 13.50.0); Phase `⏰ Play Console (sau 25/12/2026)` trong PLAN; hồ sơ
  `docs/store/IDENTITY.md` + `docs/store/google-play.md` (không tài khoản, không thu thập dữ liệu). KHÔNG đụng Play Console trước 26/12/2026.
- [x] **P11 - Website sản phẩm `scan.tsumind.com`** - XONG 09/12/2026: `https://scan.tsumind.com/` trả 200 (Pages `active`, đủ CSP/HSTS/
  `x-frame-options: DENY`), phiếu WEB-0013 "ra mắt" gửi website chính, XD-0031 đề nghị đóng. Đã lên `https://tsuscan.pages.dev/` (08/12/2026, PR #36 + #38, deploy CI tầng 0 run
  48043818658; chủ dự án đã tạo Environment `production` chỉ `main` + 2 secret + `WEBSITE_DEPLOY=1`). Còn: tên miền `scan.tsumind.com` (gắn domain Pages
  + CNAME) chờ phiên điều phối - phiếu XD-0031 ở bộ quy ước; trả 200 ⇒ gửi phiếu WEB "ra mắt" (website chính đã có thẻ "Sắp có", tsumind PR #535).
  Lớp bản sắc `scan` (sync v13.59.0, PR `chore/sync-v13-59-0`): website nhận màu xanh thép + tiêu đề Lexend 700 tự lưu trữ (preload latin +
  vietnamese), app nhận màu nhấn + bo góc `mem` + Lexend 600/700 qua `tool/gen_tokens.dart`. Cổng a11y/theme/thu/bo-cuc/perf, flutter analyze/test xanh.
  09/12/2026 (chủ dự án uỷ quyền gắn tên miền): PR #41 - job deploy tự gắn `scan.tsumind.com` vào dự án Pages (token Pages sẵn có, không nới
  quyền); lượt deploy main đã gắn, `status=initializing`, xác minh `pending`. Còn DUY NHẤT CNAME `scan` → `tsuscan.pages.dev` (proxied) cần
  `Zone · DNS · Edit`: phiếu XD-0031 mục 8, phiên điều phối đã nhận nhưng chưa có token ⇒ 👤 cấp token DNS Edit cho phiên điều phối HOẶC tự
  thêm bản ghi trên dashboard DNS zone `tsumind.com`. Job App Flutter PR #41 từng treo 75 phút ở bước apt (lỗi runner, chạy lại xanh).
  09/12/2026 (uỷ quyền chuyển tsudev → tsumind + bảo mật khoá): rà repo - định danh app đã `com.tsumind.*`, còn `tsudev.pagesize` giữ theo
  `DATA_TABLE.md` (XD-0010 mở), còn lại là hồ sơ lịch sử (phiếu/ADR/CHANGELOG) ⇒ không sửa. `tsudev.com` đã 301 → `tsumind.com` (giữ đường
  dẫn); `tsuscan.tsudev.com` chưa từng phân giải ⇒ không cần 301 (phiếu XD-0037 ghi quyết định). PR #43: job deploy kiểm hạn khoá deploy qua
  API xác minh (chỉ siêu dữ liệu) - khoá Pages hết hạn **07/01/2027**, đã ghi sổ hạn máy (nhắc 24/12/2026, `~/so-han-tsumind.ics`);
  👤 tạo lại khoá trước hạn ⇒ cập nhật secret Environment `production` + `so-han.py them`. 09/12: chủ dự án tạo CNAME; lúc đầu `522` tới khi
  Pages xác minh, chạy lại deploy (run 48149159520) ⇒ `status=active`, `scan.tsumind.com -> 200`.
- [x] **Phase A1 - 2 khoá ký** (09/12/2026, chủ dự án tự chạy script): Environment `release` (chỉ thẻ `v*`, người duyệt
  `nguyentrangtinhsu`) có `TSUSCAN_UPDATER_KEY`, `TSUSCAN_APK_STORE`, `TSUSCAN_APK_STORE_PASSWORD`, `TSUSCAN_APK_KEY_ALIAS`; vân tay ghim
  `data/updater/jwks.json` + `data/android/apk-signing-cert.sha256`; sao lưu age ở ổ E: (`khoa-ky/`) + bản chép ổ G:. Cụm mật khẩu do chủ dự án giữ.
- [ ] **👤 Giải mã thử 2 tệp sao lưu khoá ký** (trước bản phát hành đầu, A3): bước giải mã thử chỉ có trong script từ `e277ccc`, sau lúc khoá
  được tạo ⇒ chưa có bằng chứng tệp `.age` mở được. Chủ dự án tự mở cả bản ổ E: và ổ G: trong terminal thật, đối chiếu khoá công khai/vân
  tay đã ghim; agent không làm thay.
- [ ] **Phase A4** (11/12/2026): PR #61 (website: khối Tải về APK arm64 + universal, nhật ký beta.1, `/privacy/` E1/E2, bỏ Linux/macOS/iOS) và PR #62 (vá css-what) ĐÃ GỘP, `scan.tsumind.com` hiện beta.1; phiếu `WEB-0028` gửi website chính. **Chạy thật trên Galaxy M32 (Android 13, SM-M325FV, qua adb không dây) 11/12/2026**: máy đang cài đúng APK universal của Release (SHA-256 `487f28ec…` trùng, vân tay chứng thư = ghim); trên bản release R8 đạt: mở kho, nhập ảnh, nhận dạng chữ trang, xoay phải, Chuyển vào thùng rác + Hoàn tác, thùng rác (ngày xoá hẳn +30 ngày), Khôi phục, Xoá vĩnh viễn (hộp xác nhận), đóng hẳn rồi mở lại vẫn đúng, logcat không panic/exception. Tài liệu thử đã xoá, ảnh thử đã gỡ khỏi máy. **P7b + camera (11/12/2026, cùng máy) ĐẠT**: Chú thích & ký (bút đỏ, văn bản, chèn chữ ký đã lưu, lưu ⇒ "Đã lưu chú thích", đóng hẳn app mở lại vẫn đủ nét = lớp vector còn sửa được, hộp "Bỏ thay đổi?" khi thoát); Che thông tin (khoanh vùng, hộp "Che vĩnh viễn" nói rõ xoá điểm ảnh + OCR, kết quả khối đen, chú thích giữ nguyên); quét camera chế độ Tài liệu (CameraX kết nối, dò mép + khung xanh, tự chụp "Giữ yên…", duyệt trang 2 trang, đặt tên, lưu, tìm thấy trong thư viện); ống kính bị che ⇒ trang đen (không lỗi, lỗi người dùng). Đã xoá hẳn 2 tài liệu thử, thùng rác trống, ảnh thử gỡ khỏi máy, logcat 0 FATAL. **Chưa kiểm**: nâng lược đồ khi cài đè bản cũ, chuyển/tách/ghép trang, sửa góc có kính lúp, các chế độ Sách/CCCD/Danh thiếp/QR, hiệu năng xoay 12 MP; "Cập nhật ngay" (cần `-beta.2` hoặc bản kê trỏ bản mới hơn); Android 8/9 trên máy ảo `a9` (emulator + system-image android-28 đã cài, chờ nhóm `kvm` có hiệu lực sau `wsl --shutdown`). Còn: HD-0181 sync `13.79.0` + cổng `check-nen-tang-dung.py`; HD-0102/HD-0123/HD-0159 chưa làm. Bẫy: `adb connect` lần đầu báo "failed" dù cổng mở, `kill-server` rồi connect lại thì được; bộ chọn tệp Android mở ở "Gần đây" hiện ảnh cá nhân của chủ máy ⇒ vào thẳng thư mục thử, xoá ảnh chụp màn hình sau.
- [ ] **Phiếu HD-0102** (cao, nhận 10/12/2026, gộp vào bản phát hành kế = A3): sync bộ quy ước `13.73.0` (ADR-0030); gỡ Pro gần như chỉ còn
  `docs/store/IDENTITY.md` dòng Thanh toán; nút "Ủng hộ" (Cài đặt + Giới thiệu, bỏ khi dựng flavor `play`); **modal xác nhận trước mọi lối ra
  ngoài app** + danh sách trắng ghim trong mã (mục 3.9); riêng nút "Cập nhật ngay" của modal khoá KHÔNG thêm modal (3.9 điểm 3), chỉ lọc URL qua danh sách trắng; website: nút
  Ủng hộ ⇒ `tsumind.com/ung-ho?app=tsuscan` + phiếu WEB. Phiếu `logs/handover/20261210_HD-0102_go-pro-va-modal-ngoai-app.md`.
- [ ] **Phiếu HD-0123** (vừa, nhận 10/12/2026, con của HD-0092; lần phát hành kế hoặc trước khi đổi logo/website): sync bộ quy ước
  `13.75.0`; logo nguồn SVG/PNG trong suốt >= 512 px (không nền, không chữ) cho giao diện + website, icon OS/cửa hàng giữ nền đặc sinh từ đó;
  CI `check-logo-nen.py`; phiếu WEB (logo cũ trên tsumind.com còn ô nền #112846). Phiếu `logs/handover/20261210_HD-0123_logo-khong-nen-khong-chu.md`.
- [ ] **Phiếu HD-0159** (cao, nhận 10/12/2026): logo/favicon/icon hiện trọn vẹn, icon Android adaptive trong vùng an toàn 66/108 dp; sync
  `13.78.0`, cổng `check-logo-nen.py`. Làm chung với HD-0123 ở lần phát hành kế (A3) hoặc trước khi đổi logo/website/icon.
- [ ] **Phiếu HD-0181** (cao, nhận 10/12/2026): bỏ nội dung Linux/macOS/iOS đã dừng khỏi website/app/README; sync `13.79.0`, cổng
  `check-nen-tang-dung.py`; làm ở lần phát hành/triển khai website kế (A3/A4).
- [ ] **Phiếu HD-0142** (vừa, nhận 10/12/2026): chuẩn giao diện app chung (sync `>= 13.77.0`, `DESIGN_SYSTEM.md` 5.1) - làm ở lần phát
  hành kế có sửa giao diện.
- [ ] **Phase A3** (11/12/2026): PR #58 ĐÃ GỘP (`fcc51f3`, làn C, rà độc lập opus ĐẠT). Thẻ `v26.12.1101-beta.1` đã chạy hết (run 48753556538, chủ dự án duyệt Environment `release` trên web): Release NHÁP có 2 APK + mô tả gói + SBOM + SHA256SUMS + Sigstore + provenance; APK arm64 kiểm lại: sha256 khớp, v2+v3, vân tay `49dbe734…45b0` = ghim, `gh attestation verify` rc=0 (universal chưa tự tải kiểm, job ký đã đối chiếu). **Cập nhật 11/12/2026: VirusTotal SẠCH 0/73 (2 APK + 2 mô tả gói), `VT_API_KEY` đã đặt, bản `v26.12.1101-beta.1` ĐÃ CÔNG BỐ (Pre-release) - tiêu chí nghiệm thu đạt.** Còn (bỏ mục 1 cũ): (1) [xong] `VT_API_KEY` (tài khoản VirusTotal cần email + captcha, agent không làm được; cất qua `tsu-kv dat-khoa`, rồi agent đặt secret repo + `gh run rerun --job` của job VirusTotal) HOẶC tự quét 2 APK ⇒ agent công bố nháp; chưa quét thì KHÔNG công bố; (2) `kenh-phat-hanh.yml` + kênh `play` chờ sync >= 13.79.0 + token VR1; (3) giải mã thử 2 tệp sao lưu khoá ký. Duyệt Environment lần sau: `duyet-moi-truong.py` (ADR-0022), không nới `quyen-guard.py`. Bẫy: `pkill -f` theo lệnh dài giết cả shell của mình; tải APK 140 MB qua `gh release download` chậm, dùng `timeout`.
- [x] **Phase A2** (10/12/2026): cổng phiên bản + cập nhật một chạm Android; `cargo test` 276, `flutter test` 107, test JVM 6, cổng
  5e/5f đạt; PR #56 ĐÃ GỘP 11/12/2026 (làn C, rà độc lập Opus: đạt có điều kiện, mục còn lại ở A4). **Bước kế: Phase A3** (`docs/PLAN.md`). Bẫy: tài sản chép từ `.standards/` mang quyền 0444 ⇒ dựng Android lần hai hỏng; `default-flavor` trong pubspec đổi cả đường ra bản Linux/Windows ⇒ không dùng, Android luôn `--flavor github`.
- [ ] **Phase A2-A4 - bản thử nghiệm Android** (ADR-0016, chủ dự án duyệt 09/12/2026: Android trước Windows, Pre-release, agent tạo khoá):
  A2 cổng phiên bản + cập nhật một chạm (chép tsutmylink), A3 `release.yml` + mô hình OCR lên Release, A4 tải về trên website. WEB-0016 có Kết
  quả 09/12/2026: không cần đăng ký (route nâng tự tạo mục `tsuscan/github` ở lần nâng đầu), token nâng `latest` RIÊNG tsuscan cấp ở
  Phase VR1 của website chính, bản `-beta` không bị chặn. Còn chờ: XD-0043 (bộ quy ước ghi ngoại lệ).
- [ ] **Script khoá ký, trước khi chạy `tao-keystore-android.sh upload`** (rà độc lập PR #53): (S1) `gh secret set` hỏng sau khi đã sao lưu thì
  phải báo tệp `.age` đó có thể chứa khoá không dùng, nhắc kiểm secret trước khi bỏ tệp; (N1) `dich_hop_le` phải từ chối khi `stat` lỗi; (N2)
  từ chối `/mnt/<ổ>` chưa gắn.
- [ ] P9 - Đồng bộ TsuLink trong app (ADR-0013 mục 2.4; chờ màn chung TL3/HD-0005)
- [ ] P10 - Bản máy tính + máy scan thật
- [ ] P12 - Phát hành + kênh cài (cần 👤 khóa ký Android)
- [ ] P13 - Kiểm định bảo mật + 1.0
- [ ] P14 - Kiểm thử thật đầu-cuối qua adb + Edge (phiên mới)

## Đang thực hiện

| Task | Agent | Bắt đầu |
| --- | --- | --- |
| Phase A1 (ADR-0016) xong, PR #51-#53 đã gộp. **A2** đang làm: mốc 1 crate `tsuscan-integrity` ĐÃ GỘP (PR #54 `7c3e6e3`, làn C, rà độc lập opus ĐẠT; vá chặn cổng lạ khi chuyển hướng + gỡ `prefer-post-quantum` theo KN-0051R); đích fuzz `version_manifest`, `update_descriptor` chạy 120 s/đích, 0 lỗi (nhánh `feat/a2-fuzz-ban-ke`). Kế tiếp: cầu FRB + Dart (chép `crates/tmylink-ffi/src/api/{integrity,update}.rs`, `services/update_gate.dart`, `features/update/*`, `test/update_gate_test.dart` từ tsutmylink `origin/main`) + dựng chéo Android `aws-lc-sys`, đo `.so`. Bẫy: fuzz dựng lại cả cây có đo phủ (tract_core > 45 phút) khi Cargo.lock đổi - chạy nền qua `nang`. KHÔNG đụng Play Console trước 26/12/2026 | agent-scan | 09/12/2026 |

## Đã hoàn thành (mới nhất trên cùng)

- 09/12/2026 23:26 - Rà sâu lần 3: **0 vi phạm** (`logs/RA_QUET.md`) ⇒ được mở Phase A2.
- 09/12/2026 - PR #52 (ADR-0016 + script khoá ký) ĐÃ GỘP `ecc845e`, làn C, rà độc lập ĐẠT. PR #53 theo sau (ĐÃ GỘP, rà độc lập ĐẠT): kiểm
  secret vô điều kiện trước khi sinh khoá updater, ghi `_STORE` sau cùng, từ chối đích sao lưu trên tmpfs. Phiếu LO-0028 → bộ quy ước:
  status line mất hạn mức tài khoản, `ccx`/`cc-ls` chưa có bản gốc.
- 09/12/2026 - Rà sâu lần 2 (HD-0061, `logs/RA_QUET.md`): 2 → 1 vi phạm. tsuguard 0; Scorecard CodeReviewID #36 lên 28/30 (cần thêm
  2 PR có duyệt ⇒ tự đóng, không dismiss). Đóng 5 phiếu cũ sau khi kiểm chứng: TM7, TM7XR, DL1 (HOÀN THÀNH qua HD-0007/PR #26, #32,
  #47), UI2 (HOÀN THÀNH - cổng perf CLS 0,000/bố cục/a11y 0 lỗi trên website P11), PRO1 (KHÔNG LÀM - bị ADR-0008 + ADR-0013 thay;
  Pro theo `PRODUCT_POLICY.md` mục 3, 7). Giữ mở có chủ đích: `20261124-08_p7a` chờ 👤 cắm điện thoại.
- 09/12/2026 - Đồng bộ bộ quy ước v13.59.0 → **v13.68.1** (nhánh `chore/sync-v13-68-1`: HD-0061 rà sâu 3 ngày, XD-0035 danh tính commit,
  XD-0034 trần BranchProtection, KN-0043 cache Gradle). Lần rà sâu đầu tiên (`logs/RA_QUET.md`): 2 vi phạm - (1) tsuguard dương tính giả
  `kTestBackupPhrase` (cụm GIẢ trong `apps/app/test/support.dart`) ⇒ ngoại lệ hẹp luật + đường dẫn trong `.tsuguard.toml`, quét lại 0;
  (2) Scorecard CodeReviewID #36 = 25/30 changeset có duyệt (PR #17-#21 trước 05/12 chưa duyệt) ⇒ tự hết sau 5 PR có duyệt nữa, KHÔNG
  dismiss. BranchProtectionID #33 nay chỉ báo (XD-0034). Chỉ báo: 6 phiếu `logs/handover` MỞ > 7 ngày (PRO1, 08_p7a, UI2, TM7, DL1, TM7XR).
- 08/12/2026 - P11 website `scan.tsumind.com` (nhánh `feat/p11-website`): `apps/site` Astro 7 - trang chủ 9 khối theo ARCHITECTURE mục 8 (hero
  trước/sau: ảnh hợp đồng GIẢ sinh bằng `scripts/tao-anh-mau.mjs`, ảnh "sau" do `target/debug/tsuscan scan -f shadow` tạo, lớp chữ SVG chọn được;
  tìm thử không dấu; thẻ tình huống ARIA; sơ đồ riêng tư), `/privacy/` `/terms/` `/bao-mat/` `/nhat-ky/` 404; `website.yml` (deploy chỉ khi
  `vars.WEBSITE_DEPLOY == '1'`). Cổng tại máy: check-dist 0, a11y 0 (6 trang x 2 màu), theme 0, bản chạy thử 0, bố cục 0 (6 khổ x 2 màu); perf
  trang chủ LCP 1,7-2,6 s khi máy tải 12-15/3 nhân (trang khác <= 1,7 s) ⇒ CI máy trống là phép đo chuẩn. Ghi nhận ảnh: bộ lọc Tự động để lại ánh
  vàng của đèn ấm trên ảnh mẫu (Khử bóng sạch) - xem lại khi P13 rà chất lượng lọc. Phiếu HD-0060 (lớp màu `scan`) gửi bộ quy ước. AKB LES-20261208-1132. PR #36 gộp squash.
  Rà độc lập Opus PR #36: sửa /privacy (máy chủ chuyển hướng khi tải mô hình, IP; xoá dữ liệu Android vs Windows), workflow không huỷ deploy
  main, bỏ bước thương hiệu thừa. Việc sau: (1) `model_download.dart` theo chuyển hướng tới MỌI máy chủ HTTPS ⇒ giới hạn danh sách máy được
  chuyển tới (cùng lúc chuyển mô hình lên GitHub Releases, AGENTS B.4); (2) cân nhắc `npm ci --ignore-scripts` ở job deploy (thử sharp/astro).
  HD-0060 ĐÓNG ở bộ quy ước v13.59.0 (lớp `scan`, phông Lexend) ⇒ PR sync riêng + tự lưu trữ Lexend + axe/theme.

- 08/12/2026 - Phiên tsuscan-b1: gộp PR #30 (giới hạn debug, XD-0019), #33 (serde_json 1.0.157 - RUSTSEC-2026-0649/0650 làm đỏ `cargo deny` mọi
  PR; AKB ISS-20261208-0640), #27 (`NOTICE` TsuMIND, làn C), #31 (sync `v13.54.0` + DP-0010 hồ sơ Play `docs/store/` + Phase ⏰ Play Console +
  Kế hoạch huy hiệu HH1). P8 hoàn tất ở PR #34: `.tsubak` theo luồng (`tsubak` `af85e4c`), xuất kiểm như nhập, dọn tệp mồ côi, `cycles_broken`,
  Android trần chép 3 GiB; rà độc lập Opus 2 lượt (5 + 1 phát hiện, đã sửa); phiếu `LO-0025` gửi tsulink; AKB LES-20261208-0639. Job Flutter
  đỏ vì mạng Gradle Plugin Portal ⇒ chạy lại (lặp lại lần 2, cùng PR #29).

- 06/12/2026 - P8: PR #29 gộp squash `601b147` qua `duyet-pr.py` làn C (rà độc lập Opus ĐẠT bản sửa `f0fecf9`). Job Flutter đỏ do lỗi mạng
  Gradle Plugin Portal ⇒ chạy lại xanh. GitGuardian 42747097: chủ dự án mở trình duyệt, agent đánh dấu "Not a secret (false positive)"
  (giá trị là mật khẩu test giả), Re-run check ⇒ xanh. Rà độc lập nêu 2 việc nên sửa sau (ghi PLAN P8): trần xuất chưa tính JSON +
  khung ⇒ kho sát 512 MiB xuất được mà không nhập lại được; tệp mã hoá cũ mồ côi khi xoá lỗi sau commit (cần dọn khi mở kho).

- 06/12/2026 - P8 sửa theo CI + rà độc lập Opus (PR #29): cổng độ phủ `tsuscan_ffi` 84,11% → 89,10% (test cầu sao lưu, tách
  `export_with`/`import_with`); GitGuardian báo nhầm hằng mật khẩu giả trong test Dart (đổi sang `kTestBackupPhrase`; sự cố cũ ở commit
  `5c1ef45` cần 👤 đánh dấu "False positive" trên GitGuardian - check này không bắt buộc). Rà độc lập: dò vòng thư mục O(n) + phá vòng
  thay vì từ chối, chặn tệp > 512 MiB trước khi đọc, `COALESCE` từng `SUM`, bỏ qua lỗi xoá tệp cũ sau commit, xuất không sao chép bộ
  đệm; 3 test mới. Còn: Activity Android bị tạo lại khi đang mở hộp chọn tệp ⇒ Future Dart treo (sửa khi chạy thật Android).

- 05/12/2026 - P8 mốc 4 (agent-scan, nhánh `feat/p8-tsubak`): ADR-0015 GỠ `KeyBackup`/`RecoveryPhrase`/`password_kek`/`KdfParams`,
  ngữ cảnh `mk|pw`/`mk|rec`/`ak`, `VaultError::{WeakPassword,KdfParams,RecoveryPhrase}`, `Vault::master_key()`; bỏ phụ thuộc
  `bip39`/`argon2`/`hkdf`/`sha2` của `tsuscan-vault`. `conformance/vault-v1.json` sinh lại: bỏ `argon2id`/`recovery`, phong bì
  `key-mk-pw` → `key-sk` (các vector khác giữ nguyên từng byte, không tăng phiên bản); `verify_libsodium.py` ĐẠT. ADR-0014 bảng: bỏ 2
  hàng KEK, thêm hàng `.tsubak`; ghi "thay một phần" ở ADR-0009/0010, đóng ý ở ADR-0013 2.1. Phiếu rà soát
  `docs/security-reviews/20261205-p8-tsubak.md` (Đạt); THREAT_MODEL (T4 + MK không rời máy), FEATURES, CHANGELOG.
  Bước kế: PR P8 → CI xanh → tự duyệt/gộp (`duyet-pr.py`; có tệp mật mã + conformance ⇒ kiểm làn tệp nhạy cảm) → Phase P11 website (chủ dự án duyệt đưa lên trước P9). Mục cuối P8 (bỏ trần
  `MAX_BACKUP_PLAIN_BYTES`) + chặn bom nén khi nhập chờ XD-0014 (PHẢI xong trước P12) ở tsulink - không chặn gộp. 👤 chạy thật xuất/nhập trên Android + Windows.

- 05/12/2026 - P8 mốc 3 (agent-scan, nhánh `feat/p8-tsubak`, CHƯA PR): Cài đặt ⇒ mục "Sao lưu" (Xuất/Nhập dữ liệu,
  `features/settings/backup_flow.dart`): mật khẩu ≥ `backupMinPasswordLength` nhập 2 lần, tắt mã hoá qua `confirmDanger` "ai có tệp sẽ
  đọc được giấy tờ", hộp tiến độ + Hủy (hủy ⇒ bỏ tệp đích), nhập: giải thích LWW, sai mật khẩu hỏi lại. `data/backup.dart`
  (`LibraryBackup`, `LibraryRepository.backup` - web `null`), `services/backup_files*.dart` (`PlatformBindings.backupFiles`): máy tính
  `file_selector` `getSaveLocation`/`openFile`; Android kênh `com.tsumind.tsuscan/backup` trong `MainActivity.kt` (SAF
  `CreateDocument`/`OpenDocument`, chép luồng trên luồng nền, chỉ chép vào/ra `cacheDir`, trần nhập 1 GiB, tệp tạm xoá sau commit/hủy và
  dọn đầu mỗi lần). 8 thông báo lỗi tiếng Việt mới; chuỗi mới chỉ `vi` (ADR-0021). `test/backup_test.dart` 9 test; `flutter test` 72 đạt.
  Bước kế (mốc 4): gỡ `KeyBackup`/24 từ + vector conformance cùng PR, ADR-0015, phiếu rà soát bảo mật P8, THREAT_MODEL/FEATURES.
  👤 chạy thật xuất/nhập trên Android + Windows (cùng P7a/P7b).

- 05/12/2026 - P8 mốc 1-2 (agent-scan, nhánh `feat/p8-tsubak`, CHƯA PR): `tsuscan-vault/src/store/backup.rs` (mô hình JSON mở,
  xuất `tsubak::write_file_with`, nhập gộp LWW-HLC một giao dịch, bia mộ cục bộ không hồi sinh, trần RAM 512 MiB chờ XD-0014),
  `tests/backup.rs` 6 test; cầu `tsuscan-ffi/src/api/backup.rs` (`backupExport/Import` trả `Stream<BackupEvent>`,
  `BackupCancelHandle`, `backupInspect`, 8 loại lỗi mới trong `ApiErrorKind`), đích fuzz `backup_json` + `fuzz/seeds/backup_json`.
  Ghi chú quy tắc: bia mộ TRANG có HLC mới hơn thắng cả khi tài liệu ở máy kia được đổi tên sau (LWW từng bản ghi, ADR-0013 2.4).
  Bước kế (mốc 3): Android không có hộp "Lưu thành" trong `file_selector` ⇒ cần `ACTION_CREATE_DOCUMENT` (kênh nền tảng, ghi
  `.tsubak` vào thư mục tạm của app rồi chép luồng sang URI - tệp tạm đã mã hoá; nếu tắt mã hoá thì xoá ngay sau khi chép) hoặc gói
  có `saveFile` theo luồng; Windows dùng `getSaveLocation`. Nhập: `openFile` (Android trả đường dẫn bộ nhớ đệm).

- 05/12/2026 - Ủy quyền tự duyệt/gộp (agent-scan): chủ dự án nhắc lại ủy quyền toàn quyền duyệt/gộp. Máy đã khớp mẫu quyền
  (`ap-mau-quyen.py --kiem` thoát 0; XD-0008 `13.41.0`, XD-0009 `13.43.0` - phương án B). Tự duyệt + gộp qua `duyet-pr.py`: PR #25
  (DP-0005), PR #26 (HD-0007). PR #27 (`NOTICE`) thoát làn bản quyền (trước ADR-0024; nay làn C - HD-0048). Dependabot 0, secret 0, code scanning 2 (Scorecard, thật).

- 05/12/2026 - Phiếu HD-0007 (agent-scan, nhánh `refactor/hd-0007-tsumind`): đổi tên TsuDEV → TsuMIND, tên hiển thị "TsuScan",
  định danh `com.tsumind.tsuscan`, host `scan.tsumind.com`, `allowlist-legacy.txt`, cổng `check-naming` nghiêm ngặt trong CI, sinh lại
  ảnh og. Gửi phiếu XD-0010 (khoá `tsudev.pagesize` trong `DATA_TABLE.md`) tới bộ quy ước - đã nhận.

- 05/12/2026 - Phiếu DP-0005 (agent-scan, nhánh `chore/dp-0005-lien-tuc-khoa-ky`): sync bộ quy ước v13.24.0 → v13.42.0 (cổng đạt, 8
  lưu ý không chặn; token Dart sinh lại không đổi); kiểm kê khoá ký ⇒ không áp dụng; nhận phiếu HD-0007, HD-0018, HD-0030.

- 04/12/2026 - Phase S1 (agent-scan, PR #23 squash `cfb7471`, PR #24 squash `88cfb54`): 9 đích fuzz + workflow hằng tuần, ADR-0014 phiên bản →
  thuật toán, Kotlin cảnh báo = lỗi. Fuzz tìm ra và đã sửa: mất lớp chú thích khi xoay trang có chữ ký lấn mép; tràn số nguyên khi nắn tứ
  giác gần suy biến. Phiếu KN-0014 gửi bộ quy ước. Lệnh Approve của agent bị từ chối quyền (chưa rõ quy tắc nào) ⇒ chủ dự án tự duyệt.

- 04/12/2026 - Phase SYN1 (agent-scan, PR #22 squash `0dacd4d`): ADR-0013 (dữ liệu chỉ ở thiết bị, bỏ
  `services/sync-api` + tài khoản, E1-E5, `.tsubak` qua crate `tsubak`, TsuLink qua crate `tsulink` trong `tsuscan-ffi`, LWW-HLC
  bia mộ thắng, MK chung giữa máy ghép đôi); ADR-0003 BỊ THAY THẾ; `network-egress.json`; kết quả phiếu SYN1 + NB1R; phiếu HD-0005.

- 04/12/2026 - Phiếu RQ1 + KN5R + DP-0001 + DP-0003 (agent-scan): PR #19 (`98deb30`) gom Dependabot #14 + vá/minor #15 (giữ
  `sqlite3mc-src` 206), `.tsuguard.toml` cho 7 dương tính giả lịch sử, THREAT_MODEL 4.7-4.8, đóng 4 cảnh báo Scorecard có lý do
  (còn Code-Review/Branch-Protection chờ ADR-0011). PR #20 (`ad573cf`): bộ quy ước v13.23.1, ADR-0012 gỡ job iOS/macOS + Windows chỉ
  x64, `docs/vi/PHAT-TRIEN.md`, `Runner.rc` ⇒ dữ liệu `%APPDATA%\TsuMIND\TsuScan`, ARCHITECTURE 7.1, Phase `DP-0003` (cập nhật một
  chạm, trước P12). PR kết quả: bộ quy ước v13.24.0 (KN-0006: BRAND_ASSETS mục 15 lấy mẫu từ tsuscan). Kiểm kê sau: code scanning 2,
  Dependabot 0, secret 0, PR bot 0, cargo audit 0, gitleaks 0, tsuguard 0.

- 04/12/2026 - P7c OCR trong app (agent-scan, nhánh `feat/p7c-ocr`): mốc 1 Rust (ADR-0011) + mốc 2 Dart: `OcrBackend`
  (`RustOcrBackend` native, `UnsupportedOcrBackend` web), `ModelDownloader` (chỉ HTTPS kể cả chuyển hướng ≤ 5, dừng khi vượt
  kích thước manifest, hủy ⇒ xóa `.part`, Rust kiểm SHA-256 rồi đổi tên nguyên tử), `OcrQueue` nền (ưu tiên trang đang xem,
  hủy theo tài liệu), Cài đặt › Nhận dạng chữ (48 MB, Tải/Hủy/Xóa, giấy phép + nguồn), tự nhận dạng sau khi quét (chỉ khi đã
  có mô hình), màn Chữ (xem/sửa/chép/chia sẻ/nhận dạng lại), gợi ý tên SnackBar cho tên mặc định (không tự đổi), chip loại
  giấy tờ, danh thiếp → `.vcf` qua bảng chia sẻ (`share_plus`, không quyền danh bạ); quyền Android `INTERNET` + cổng CI.
  Phiếu rà soát `docs/security-reviews/20261202-p7c-ocr.md`, THREAT_MODEL T6. Test Dart 63 (+8 `ocr_test.dart`).
  Bộ nhận diện thương hiệu: `assets/brand/README.md`. Chưa chạy thật trên máy (adb trống).

- 02/12/2026 - P7b Chú thích + chữ ký + che thông tin (agent-scan, PR #16 squash `1ecdd2f`): kho lược đồ v3 (cột
  `pages.annotations` niêm phong DK ngữ cảnh `an|<trang>`, bảng `signatures` - tệp `.tsf` FK bọc MK ngữ cảnh `sk|<id>`,
  tối đa 50, xóa = bia mộ + xóa tệp); lớp chú thích JSON v1 tọa độ chuẩn hóa (bút, bút dạ quang, chữ, chữ ký nhúng PNG)
  kiểm chặt ở biên Rust (`tsuscan-ffi` `api/annotate.rs`), xoay trang xoay cả lớp, chuyển trang niêm phong lại bằng DK
  đích; làm phẳng (Dart vẽ lớp PNG → Rust ghép), che xóa hẳn điểm ảnh trong Rust + xóa FK cũ + bỏ chữ OCR; trình sửa
  hoàn tác/làm lại, tẩy, chọn/kéo, "Chữ ký của tôi" (vẽ tay hoặc tách từ ảnh). Thuật toán ảnh chuyển từ `tsuscan-doc`
  sang `tsuscan-imaging::annotate` (giữ `.so` nhỏ). Phiếu rà soát `docs/security-reviews/20261202-p7b-annotate.md`.
  Test: vault +5 (gồm nâng v1/v2→v3), imaging +, ffi +4 tích hợp, Dart `annotate_test.dart`. CI 11/11 đạt; job iOS +
  macOS không ký không lấy được runner macOS (GitHub hết sức chứa, không phải lỗi mã) - xem lại lần chạy trên `main`.
  Chưa chạy thật (không có máy qua adb). Nhánh cũ `feat/p7b-annotate` trên GitHub chỉ còn 2 commit tài liệu đã có
  trong `main` - 👤 xóa được.

- 24/11/2026 - P7a Tổ chức trang + thùng rác (agent-scan, PR #12 squash `35598d4`): kho lược đồ v2 (`trashed_ms`), thùng
  rác 30 ngày (Hoàn tác, khôi phục, xóa vĩnh viễn, tự dọn khi mở kho, không lập chỉ mục tìm kiếm), xoay/sắp xếp trang,
  chuyển/tách/ghép tài liệu (mã hóa lại bằng DK đích), kính lúp khi kéo góc. Phiếu rà soát
  `docs/security-reviews/20261124-p7a-organize.md`. Test: vault +5, ffi +1, Dart 47. Chưa chạy thật (điện thoại ngắt adb).

- 24/11/2026 - P6 Quét bằng camera (agent-scan, PR #9 squash `a7bee25`): dò mép thời gian thực trong lõi Rust, tự chụp,
  chụp loạt, chế độ Tài liệu/CCCD/Danh thiếp/Bảng trắng/Ảnh/Sách (tách 2 trang)/QR-mã vạch, duyệt + sửa trang, nhớ chế
  độ; chạy thật Galaxy M32 5G (Android 13): khung theo nhịp, ảnh làm việc 320 px; `.so` arm64 5,2 MB (`pages`/`barcode`
  chuyển sang `tsuscan-imaging`); quyền duy nhất `CAMERA`; sửa màn khóa không che hộp thoại (lỗi P5); hạ `jni` 1.1.2.
  Phiếu rà soát `docs/security-reviews/20261119-p6-camera.md`. Phiếu SEC1, AV1 ĐÓNG.

- 19/11/2026 - P5 Khung app Flutter (agent-scan, PR #8 `feat/p5-app`): `apps/app` 6 đích + `crates/tsuscan-ffi` (crate
  `tsuscan_ffi`, flutter_rust_bridge 2.13.0 + cargokit); thư viện (thư mục, nhãn, lọc, phân trang `DATA_TABLE.md`,
  nhập ảnh bỏ EXIF), chi tiết tài liệu, tìm không dấu có tô sáng, khóa app PIN Argon2id + sinh trắc, khóa CSDL trong kho
  bí mật HĐH, i18n vi/en, token Sáng/Tối/Hệ thống, mặc định theo hệ thống (T3); web = bản xem trước kho bộ nhớ (P11);
  kho thêm `list_documents_page`/`count_documents`. ADR-0010, phiếu rà soát `docs/security-reviews/20261119-p5-app.md`.
  CI: job `App Flutter (Linux, Web, Android)` (chạy thật bản Linux, kiểm `vault.db` đã mã hóa) + workflow
  `app-platforms.yml` (iOS/macOS không ký, Windows). Test: Rust ffi 15, Dart 31.

- 19/11/2026 - P4 Kho dữ liệu + mật mã (agent-scan, PR `feat/p4-vault`): `crates/tsuscan-vault` - SQLite3MC
  (ChaCha20-Poly1305) qua bản vá `third_party/libsqlite3-sys`, lược đồ v1 tài liệu/trang/thư mục/nhãn + bia mộ/HLC,
  FTS5 không dấu (khớp đúng dấu xếp trên), tệp trang mã hóa luồng v1, phong bì v1, Argon2id + 24 từ BIP39, HLC;
  ADR-0009, `docs/THREAT_MODEL.md`, phiếu rà soát `docs/security-reviews/20261119-p4-vault.md`, vector
  `conformance/vault-v1.json` (libsodium độc lập kiểm đạt). Đo `.so` arm64: SQLite3MC 1,37 MB vs SQLCipher 5,48 MB;
  độ phủ 93,02%.

- 19/11/2026 - P3 Tài liệu + xuất (agent-scan, PR `feat/p3-doc`): `crates/tsuscan-doc` - PDF lớp chữ OCR ẩn (phông
  không nét tự sinh), PDF/A-2b, AES-256 R6, nén tự nhận màu/xám/đen trắng (JPEG/G4), DOCX/XLSX/TXT/MD/ảnh, nhập PDF
  (hayro) + ảnh, HEIC qua hệ điều hành, chặn bom giải nén 2 lớp, che thông tin xóa hẳn, chữ ký hình, QR/mã vạch (rxing);
  CLI `pdf/export/import/redact/barcode`; ADR-0008; phiếu rà soát `docs/security-reviews/20261119-p3-doc.md`. Đo:
  OCR → PDF → pdftotext CER 0,66% (lớp chữ 0,00% so chữ OCR); qpdf/pikepdf/poppler/python-docx/openpyxl đối chiếu đạt.

- 18/11/2026 - P2 AI trên máy + OCR (agent-scan, PR `feat/p2-ml`): `crates/tsuscan-ml` trên tract - OCR PP-OCRv5 det +
  AsterNet (CER 0,51% / 12 trang), hướng trang (24/24), làm phẳng UVDoc (CER trang cong 33,8% → 0,46%), tách 2 trang,
  xóa ngón tay, bố cục → Markdown; manifest mô hình kiểm sha256/minisign, `scripts/fetch-models.sh`, ADR-0007, phiếu
  rà soát `docs/security-reviews/20261118-p2-ml.md`, CI job `AI trên máy (tsuscan-ml)`. Benchmark P1 đã chứng minh
  (31,6 ms CPU/khung). Ruleset `main` bắt buộc PR (phiếu AN1R).

- 18/11/2026 - P1 Lõi ảnh (agent-scan, PR `feat/p1-imaging`): `crates/tsuscan-imaging` (giải mã có giới hạn, dò mép,
  nắn, 7 bộ lọc), `crates/tsuscan-cli`, bộ sinh ảnh có nhãn, IoU TB 0,9977 / 100% ≥ 0,80 trên 150 ảnh, ảnh vàng bộ lọc,
  fuzz + test bền vững, CI `Lõi Rust (crates)`, phiếu rà soát `docs/security-reviews/20261118-p1-imaging.md`.
  Mở: chứng minh benchmark < 40 ms trên máy rảnh (phiếu 02 mục 2).

- 18/11/2026 - P0 Nền móng (agent-scan): bộ quy ước v3.7.0, `docs/PLAN.md` (15 phase), `docs/ARCHITECTURE.md`,
  `docs/FEATURES.md` (chọn lọc từ 10 app tham chiếu), ADR 0001-0006, LICENSE AGPL-3.0, README/SECURITY/NOTICE/CHANGELOG,
  CI (quy ước + gitleaks), Dependabot.

## Quyết định quan trọng

- 02/12/2026 - NN1: iOS/macOS là GĐ3 (thay quyết định 19/11 "iOS song song" theo `PRODUCT_POLICY.md` v4.0.0); giữ
  `ios/`, `macos/` + job dựng không ký đã có (5.3 điểm 4), không thêm việc iOS mới. Đúng thứ tự 5.3 ⇒ không cần AKB
  decision (phiên điều phối projects-20 xác nhận). GĐ1 Android + Windows: `docs/ARCHITECTURE.md` mục 7.

- 02/12/2026 - P7b: lớp chú thích là dữ liệu riêng của trang (không đốt vào ảnh) tới khi người dùng "Làm phẳng"; chữ
  ký chèn vào trang được NHÚNG trong lớp (xóa chữ ký lưu sẵn không đổi tài liệu đã ký); che luôn xóa toàn bộ chữ OCR
  của trang (P7c chạy lại OCR). Việc sau: fuzz bộ đọc lớp chú thích (`Layer::parse`) theo `LANGUAGE_SELECTION.md` 5.2
  khi đồng bộ (P9) đưa lớp từ máy khác vào; đồng bộ bộ quy ước v11.0.0 (NN1) theo CHANGELOG của tsumind-standards.

- 24/11/2026 - P7 chia P7a/P7b/P7c (`docs/PLAN.md`). Thùng rác 30 ngày bằng cột `trashed_ms` (lược đồ v2), tài liệu
  trong thùng rác không có dòng FTS; chuyển trang giữa tài liệu luôn mã hóa lại bằng FK mới/DK đích
  (`docs/security-reviews/20261124-p7a-organize.md`).

- 19/11/2026 - App: `AppScope` + màn khóa nằm trong `MaterialApp.builder` (phủ mọi route/hộp thoại) - sửa lỗi màn khóa
  không che hộp thoại có từ P5. Quét: lõi Rust dò trên kênh Y khung xem trước, ảnh chụp giải mã một lần (opaque, xóa
  trắng khi giải phóng), phiên chụp loạt chỉ giữ JPEG gốc; plugin `camera` chính chủ, quyền duy nhất `CAMERA`
  (`docs/security-reviews/20261119-p6-camera.md`).
- 19/11/2026 - Chủ dự án cho agent tự chọn giải pháp an toàn tối ưu ⇒ đóng 24 cảnh báo CodeQL dương tính giả (khóa/nonce
  cố định trong test/vector; bộ đệm `[0u8; N]` được `fill_random` ghi đè).

- 19/11/2026 - App: FRB 2.13.0 + cargokit, ghim cùng bản 4 nơi + test chặn lệch; khóa CSDL trong kho bí mật HĐH; PIN
  là khóa giao diện (Argon2id, chờ tăng dần); web chưa lưu dữ liệu tới P11: `docs/adr/0010-*`.

- 19/11/2026 - Chủ dự án: iOS/macOS phát triển song song mọi phase (Mac/iPhone tải và cài được), phát hành đầu 2027
  khi có máy Mac (`AGENTS.md` B.4).
- 19/11/2026 - Kho: SQLite3MC qua bản vá libsqlite3-sys (loại SQLCipher +4 MB/ABI, loại mã hóa tầng ứng dụng vì chỉ
  mục FTS lộ chữ OCR); phong bì/luồng v1, Argon2id 3/64 MiB sàn 2/19 MiB, KEK khôi phục HKDF: `docs/adr/0009-*`.

- 19/11/2026 - Tầng tài liệu: ghi PDF tự làm trên pdf-writer (mã hóa R6 tự cài), nhập PDF bằng hayro vẽ thành ảnh,
  G4 thay JBIG2, JPEG thuần Rust thay MozJPEG, HEIC qua bộ giải mã hệ điều hành: `docs/adr/0008-*`.

- 18/11/2026 - OCR: PP-OCRv5 mobile det + AsterNet rec trên tract; hướng trang PP-LCNet; làm phẳng UVDoc; tách trang/
  ngón tay/bố cục cổ điển; chưa thêm AI phân đoạn (xem lại ở P6): `docs/adr/0007-*`.

- 18/11/2026 - Thư mục dự án đổi thành `~/projects/tsuscan` (khớp tên repo), chủ dự án yêu cầu.
- 18/11/2026 - Dò mép P1: nhiều bộ sinh ứng viên (contour, vùng sáng, Hough có hướng) + một bộ chấm điểm cực tính;
  lượt sắc độ R-B chỉ chạy khi lượt độ sáng < 0,8 (sắc độ cứu bàn trắng nhưng là nhiễu trên gỗ).

- 18/11/2026 - Chủ dự án chốt: repo `tsudev-org/tsuscan` Public, E2EE + xử lý trên máy, máy scan thật (agent chọn: đầy
  đủ), iOS hoãn dùng PWA, vi mặc định + en, tên miền `tsuscan.tsudev.com`, mã app `com.tsudev.tsuscan` (`docs/PLAN.md`).
- 18/11/2026 - Lõi Rust + Flutter + Workers: `docs/adr/0001-*`
- 18/11/2026 - Xử lý trên thiết bị, ONNX bằng tract: `docs/adr/0002-*`
- 18/11/2026 - E2EE + đăng nhập tsudev qua máy chủ: `docs/adr/0003-*`
- 18/11/2026 - AGPL-3.0-only: `docs/adr/0004-*`
- 18/11/2026 - Máy scan thật eSCL/SANE/WIA/TWAIN/ICA: `docs/adr/0005-*`
- 18/11/2026 - i18n vi/en từ đầu: `docs/adr/0006-*`

## Sự cố bảo mật

> Ghi theo `.standards/docs/SECURITY_BASELINE.md` mục 9. Để trống nếu chưa có.

- (chưa có)
