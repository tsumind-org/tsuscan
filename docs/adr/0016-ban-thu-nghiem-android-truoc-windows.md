# ADR-0016: Bản thử nghiệm Android trước Windows, phát hành kênh `github` (APK ký + cập nhật một chạm)

- **Trạng thái**: ĐÃ CHẤP NHẬN - ngoại lệ có thời hạn với thứ tự nền tảng tuyệt đối của bộ quy ước (ADR-0009 mục 2) cho repo này
- **Ngày**: 09/12/2026
- **Người quyết định**: chủ dự án TsuMIND (trả lời 3 câu hỏi trong phiên agent-scan 09/12/2026); agent-scan soạn
- **Liên quan**: ADR-0009 + ADR-0021 bộ quy ước, ADR-0012 + ADR-0013 repo, `APP_INTEGRITY.md` mục 2 + 2.7 + 2.7.1 + 8.1,
  `DISTRIBUTION_TRUST.md` mục 1.3, `VERSIONING.md`, `SECURITY_BASELINE.md` 12.2-12.3; mẫu đã chạy thật: tsutmylink ADR-0011 + ADR-0012

## 1. Bối cảnh

Thứ tự tuyệt đối của hệ là Website → Windows hoàn thiện → Android. Website (P11) đã lên `scan.tsumind.com`. P10 (bản Windows + máy scan
thật WIA/TWAIN/eSCL) còn lớn. Luồng cốt lõi của TsuScan là chụp bằng camera điện thoại (P6, P7) và đã chạy được trên Android; chủ dự án
muốn có **bản cài trên điện thoại tải được từ website** ngay.

## 2. Quyết định (chủ dự án chốt 09/12/2026)

1. **Ngoại lệ thứ tự**: phát hành **bản thử nghiệm Android** (GitHub Release đánh dấu Pre-release, thẻ `vYY.M.DDNN-beta.N`) trước khi
   Windows hoàn thiện. P10 làm tiếp ngay sau; bản **ổn định** Android (không `-beta`) và Google Play vẫn chờ Windows hoàn thiện + Phase
   `⏰ Play Console`. Website ghi rõ "Bản thử nghiệm Android", Windows "Sắp có". Phạm vi chỉ Android kênh `github`; Linux/macOS/iOS giữ
   DỪNG (ADR-0012).
2. **Khoá ký do agent tạo** theo ủy quyền rõ của chủ dự án (cho đúng hai khoá: keystore APK `tsuscan-apk-2026` và khoá updater
   `tsuscan-updater-2026`), bằng `scripts/tao-keystore-android.sh apk --uy-quyen` và `scripts/tao-khoa-updater.sh --uy-quyen`. Khoá riêng
   chỉ vào GitHub Environment `release` qua stdin, không in. Vì `SECURITY_BASELINE` 12.2 bắt khoá ký phát hành có >= 1 bản sao lưu mã hoá
   ngoài máy mà cụm mật khẩu `age -p` chỉ chủ dự án được đặt, chế độ ủy quyền giữ **một bản rõ tạm** ở `~/.config/tsumind/tsuscan-ky/`
   (thư mục 700, tệp 600, ổ Linux) tới khi chủ dự án chạy `scripts/sao-luu-khoa-ky.sh` (mã hoá `age -p` ra ổ ngoài rồi xoá bản rõ). Việc
   👤 này ghi STATE, chặn bản **ổn định** đầu tiên (không chặn bản thử nghiệm).
3. **Cùng thiết kế đã chạy thật ở tsutmylink ADR-0012** (không phát minh lại):
   - flavor Gradle `github` (APK, `REQUEST_INSTALL_PACKAGES` chỉ trong `src/github`) và `play` (AAB, In-App Updates - dựng sẵn, chưa phát
     hành); hai APK `tsuscan_<V>_android-arm64.apk` + `tsuscan_<V>_android-universal.apk` cùng `versionCode`;
   - `versionCode = YY·10⁶ + M·10⁴ + DD·10² + NN`;
   - cổng phiên bản: bản kê chung `tsumind.com/.well-known/tsudev/versions.json` + `.sig` Ed25519, khoá ghim lúc dựng, modal khoá bản cũ,
     huy hiệu vàng/đỏ, modal "bản không chính thức" (`APP_INTEGRITY` 2.1-2.6);
   - cập nhật một chạm: mô tả gói `tsuscan_<V>_update-android-<arch>.json` + `.sig` ký khoá updater ⇒ tải vào `cacheDir` ⇒ lõi Rust kiểm
     tên/cỡ/SHA-256 ⇒ Kotlin so chứng thư ký ⇒ `PackageInstaller` (`APP_INTEGRITY` 2.7, 2.7.1);
   - job dựng **không có bí mật**; job ký riêng (Environment `release`: chỉ thẻ `v*`, có người duyệt) chỉ chạy `apksigner` + ký mô tả gói,
     đối chiếu SHA-256 chứng thư với `data/android/apk-signing-cert.sha256` ghim trong repo;
   - Release NHÁP + quét VirusTotal dùng chung, sạch mới công bố; SBOM + chứng thực nguồn gốc (`attest-build-provenance`, OIDC).
4. **Mô hình OCR** chuyển khỏi `huggingface.co` sang Release `models-v1` của repo trước bản thử nghiệm (AGENTS B.4, ADR-0013 mục 2.2) và
   `model_download.dart` chỉ theo chuyển hướng tới danh sách máy chủ đã khai (việc tồn từ rà PR #36).
5. **Bản kê chung**: xin website chính đăng ký sản phẩm `tsuscan` + token nâng `latest` (phiếu `WEB`); khi chưa có mục ⇒ app không khoá
   (thiếu mục ≠ bản cũ), cổng vẫn có sẵn trong bản thử nghiệm để bản sau khoá được bản này.

## 3. Hệ quả

- Tốt: người dùng có bản cài điện thoại sớm; bản thử nghiệm đầu tiên đã mang cổng phiên bản + cập nhật một chạm nên không bao giờ thành
  "bản mồ côi" (`APP_INTEGRITY` 2.4).
- Lệch chuẩn: thứ tự nền tảng (ghi AGENTS B.4, phiếu `XD` báo bộ quy ước). Hết lệch khi Windows hoàn thiện.
- Rủi ro: lộ keystore + chiếm Release ⇒ phát tán bản giả cho người cài mới (người đã cài còn được khoá updater chặn). Bản rõ tạm trên máy
  agent làm tăng rủi ro tới khi chủ dự án sao lưu + xoá; mất cả secret lẫn bản sao ⇒ người dùng phải gỡ cài lại (lý do có `.tsubak`).

## 3a. Thực hiện (09/12/2026)

Lệnh `--uy-quyen` của agent bị chặn ở lớp quyền của máy, nên **chủ dự án tự chạy** hai script ở chế độ thường trong terminal thật:
khoá riêng vào Environment `release` qua stdin, sao lưu `age -p` ra ổ E: (`khoa-ky/`) + một bản chép ổ G:, cụm mật khẩu do chủ dự án giữ.
Không có bản rõ tạm nào trên máy agent ⇒ rủi ro "bản rõ tạm" ở mục 3 và việc 👤 `sao-luu-khoa-ky.sh` ở mục 2.2 **không phát sinh**;
chế độ `--uy-quyen` giữ lại trong script cho lần tạo khoá upload Play (nếu chủ dự án ủy quyền). Vân tay công khai ghim ở
`data/updater/jwks.json` (`tsuscan-updater-2026`) và `data/android/apk-signing-cert.sha256`.

## 4. Phương án đã loại

- **Giữ thứ tự, chờ P10**: đúng chuẩn nhưng trễ nhiều phiên cho luồng cốt lõi vốn là điện thoại - chủ dự án không chọn.
- **APK ký khoá debug cho bản thử**: không cập nhật được lên bản ký thật (khác chứng thư) ⇒ người thử phải gỡ cài lại, mất dữ liệu.
- **Không cổng phiên bản ở bản thử**: trái `APP_INTEGRITY` 8.1, bản đã cài không bao giờ biết có bản mới.
