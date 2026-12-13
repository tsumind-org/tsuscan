# PHIẾU RÀ SOÁT BẢO MẬT - Sinh trắc trên Android 8/9 (androidx.biometric 1.4.0) + chữ tiếng Việt cho hộp sinh trắc

> Bắt buộc vì đụng xác thực cục bộ (khoá app bảo vệ kho D3). Đính kèm PR `fix/a4-sinh-trac-android9`.

- **PR / nhánh**: `fix/a4-sinh-trac-android9`
- **Người thực hiện**: agent-scan - **Người rà soát**: subagent rà độc lập (làn C, ADR-0024)
- **Ngày**: 13/12/2026

## 1. Thay đổi này đụng vào đâu

- [x] Xác thực hoặc quản lý phiên (khoá app cục bộ: PIN + sinh trắc, không tài khoản)
- [ ] Phân quyền hoặc kiểm tra quyền sở hữu đối tượng
- [ ] Tải tệp lên hoặc phục vụ tệp
- [ ] Truy vấn cơ sở dữ liệu có dữ liệu do người dùng nhập
- [ ] Hiển thị nội dung do người dùng tạo ra HTML
- [ ] Gọi ra dịch vụ ngoài
- [ ] Xử lý dữ liệu cá nhân (D2) hoặc bí mật (D3) - gián tiếp: khoá app che kho D3; khoá mở kho KHÔNG phụ thuộc sinh trắc

Ba thay đổi:

1. `apps/app/android/app/build.gradle.kts`: thêm `implementation("androidx.biometric:biometric:1.4.0")`. Trước đó
   `local_auth_android 2.3.0` kéo `androidx.biometric 1.1.0`, vốn trên API <= 28 hỏi `FingerprintManagerCompat` của
   `androidx.core`; từ `androidx.core 1.18.0` lớp đó là bản rỗng (luôn `false`) ⇒ Android 8/9 luôn báo "chưa cài sinh trắc" (AKB
   ISS-20261213-1340-db0c). `biometric 1.4.0` có `FingerprintManagerCompat` nội bộ.
2. `BiometricText` (lý do, tiêu đề, gợi ý, nút huỷ) truyền từ màn khoá xuống `local_auth` qua `AndroidAuthMessages`; trước đó plugin
   điền mặc định tiếng Anh ("Authentication required", "Verify identity", "Cancel") - trái ADR-0021.
3. `local_auth_android` thành phụ thuộc trực tiếp (đã có dạng bắc cầu, bản ghim 2.3.0 không đổi) để dùng `AndroidAuthMessages`.

## 2. Phân loại dữ liệu

| Dữ liệu chạm tới | Mức | Đã mã hóa khi truyền | Đã mã hóa khi lưu | Thời hạn lưu |
| --- | --- | --- | --- | --- |
| Kết quả xác thực sinh trắc (true/false) - mẫu sinh trắc do hệ điều hành giữ, app không thấy | - | Không truyền | Không lưu | Không lưu |
| Cờ "đã bật sinh trắc" (`shared_preferences`) | D1 | Không truyền | Không (cờ, không bí mật) | Tới khi tắt |

## 3. Đối chiếu OWASP

| Rủi ro | Có liên quan | Biện pháp đã áp dụng |
| --- | --- | --- |
| A01 Kiểm soát truy cập | Có | Không đổi luồng: `unlockWithBiometric` chỉ chạy khi đã bật khoá + bật sinh trắc; thất bại/huỷ ⇒ về màn PIN, đếm sai PIN và thời gian chờ giữ nguyên |
| A02 Mật mã | Không | Khoá kho nằm ở kho bí mật hệ điều hành, không gắn với sinh trắc (không đổi) |
| A03 Tiêm mã | Không | Chuỗi tiếng Việt là hằng trong ARB |
| A05 Cấu hình sai | Có | `biometricOnly: true` giữ nguyên (không lùi về mật khẩu màn hình máy - PIN app là đường dự phòng duy nhất) |
| A06 Thành phần lỗi thời | Có | Nâng `androidx.biometric` 1.1.0 (2021) → 1.4.0 ổn định (Google Maven); phụ thuộc kéo theo đều là AndroidX đã có, cao nhất vẫn do Gradle chọn |
| A07 Định danh | Có | Sinh trắc chỉ là tiện ích mở khoá cục bộ; vân tay lạ bị từ chối (thử máy ảo) |
| A10 SSRF | Không | Không mạng mới (`network-egress.json` không đổi) |

## 4. Ca tấn công đã cân nhắc

1. **Ca**: người cầm máy dùng vân tay chưa đăng ký để mở app.
   - **Chặn ở**: hệ điều hành (FingerprintService) + `biometricOnly`. - **Test**: thử tay máy ảo API 28 13/12/2026 - `adb emu finger touch 2`
     (chưa đăng ký) ⇒ "Not recognized", app vẫn khoá; `touch 1` (đã đăng ký) ⇒ vào được. Logic dùng chung: `app_lock_test.dart` "sinh trắc chỉ
     dùng được khi đã bật trong cài đặt".
2. **Ca**: huỷ hộp sinh trắc để lách PIN.
   - **Chặn ở**: `authenticate` trả `false` khi huỷ ⇒ `unlockWithBiometric` không mở khoá. - **Test**: thử tay - bấm "DÙNG MÃ PIN" ⇒ về màn
     "TsuScan đang khóa"; `app_lock_test.dart`.
3. **Ca**: bản nâng `androidx.biometric` đổi hành vi trên Android 10+ (Galaxy M32) làm mở khoá dễ hơn.
   - **Chặn ở**: API 29+ thư viện vẫn dùng `BiometricPrompt` của hệ thống; `biometricOnly` ⇒ chỉ lớp sinh trắc (WEAK|STRONG) như cũ. Lưu ý
     1.4.0 không chỉ "nâng bản": phần nội bộ được tách lại (gói `androidx.biometric.internal`, `AuthenticationHandlerFingerprintManager`,
     `FingerprintManagerCompat` riêng); API công khai mà `local_auth_android 2.3.0` gọi (`BiometricManager.from`, `canAuthenticate(int)`,
     `BiometricPrompt(FragmentActivity, Executor, cb)`, `PromptInfo.Builder.setAllowedAuthenticators`, mã `ERROR_*`) còn nguyên (rà độc lập kiểm
     bằng `javap`). - **Test**: chưa thử máy thật (👤 Phase A4); không đổi tham số gọi.
4. **Ca**: chữ hộp sinh trắc thiếu bản Việt (người dùng không hiểu nút huỷ đưa về đâu).
   - **Chặn ở**: `BiometricText` bắt buộc đủ 4 trường. - **Test**: `app_flow_test.dart` "mở khóa bằng sinh trắc: hộp hệ điều hành nhận đủ chữ
     tiếng Việt"; máy ảo hiện "Cần xác thực" / "Xác minh danh tính" / "DÙNG MÃ PIN". Dòng trạng thái do `androidx.biometric` tự dịch theo
     ngôn ngữ máy (APK có bản `vi`: "Chạm vào cảm biến vân tay").

## 5. Kiểm tra bắt buộc

- [x] Đầu vào được kiểm tra bằng lược đồ tại biên hệ thống. (không áp dụng - không đầu vào mới)
- [x] Đầu ra được mã hóa đúng ngữ cảnh (HTML / thuộc tính / JS / URL / SQL). (không áp dụng)
- [x] Quyền được kiểm tra ở phía máy chủ, trên từng thao tác. (không áp dụng - không máy chủ)
- [x] Kiểm tra quyền **sở hữu đối tượng**, không chỉ vai trò. (không áp dụng)
- [x] Có giới hạn tần suất cho endpoint mới. (không áp dụng; hệ điều hành tự khoá sau 5 lần vân tay sai)
- [x] Có giới hạn kích thước (chuỗi, tệp, mảng, độ sâu JSON). (chuỗi hằng <= 60 ký tự theo giới hạn plugin)
- [x] Không secret nào trong mã, log, hay thông báo lỗi. (log thử tạm đã gỡ trước commit)
- [x] Thông báo lỗi không lộ chi tiết nội bộ. (không đổi)
- [x] Hành vi nhạy cảm được ghi nhật ký, nhưng không ghi giá trị nhạy cảm. (không đổi)
- [x] `gitleaks detect --redact` sạch. (cổng CI)
- [x] Không thêm phụ thuộc mới chưa rà soát theo `SECURITY_BASELINE.md` mục 5. (`androidx.biometric` đã có, chỉ nâng; `local_auth_android` đã có)

## 6. Rủi ro còn lại

- ~~Chưa thử trên Galaxy M32 thật (Android 11+)~~ - ĐÃ THỬ 13/12/2026 tối trên bản **ký thật** `26.12.1301-beta.2` arm64 (release R8,
  SHA-256 khớp `SHA256SUMS.txt`, vân tay chứng thư = ghim), Galaxy M32 SM-M325FV **Android 13**, cảm biến nút nguồn: cài đè lên beta.1 giữ dữ liệu
  (tài liệu cũ mở/giải mã được); công tắc sinh trắc bật được (`canAuthenticate result: 0`); hộp hệ điều hành hiện "Cần xác thực / Xác minh danh tính /
  Mở khóa TsuScan / Dùng mã PIN"; vân tay đúng ⇒ `handleAuthenticated: true` → vào thư viện (3 lần); "Dùng mã PIN" ⇒ về màn "TsuScan đang khóa";
  PIN sai ⇒ "Sai mã PIN (1 lần)", vẫn khoá; PIN đúng ⇒ vào; vân tay lạ (4 lần, 22:32) ⇒ `handleAuthenticated: false` →
  `onAuthenticationFailed`, app vẫn ở màn khoá; logcat 0 FATAL. Đã tắt khoá app sau khi thử (kiểm lại: mở app vào thẳng thư viện).
- Thứ tự thực tế: beta.2 đã ký + tự công bố (Pre-release, không `latest`, VirusTotal sạch) TRƯỚC khi thử M32, vì repo có `VT_API_KEY` và thử trước
  bằng bản tự dựng phải gỡ beta.1 (mất dữ liệu trên máy chủ dự án). Chủ dự án ủy quyền 13/12/2026 đẩy beta.2 để thử trên bản ký thật.
- Ghim tay `androidx.biometric` cần gỡ khi `local_auth_android` tự kéo >= 1.4.0 (ghi chú trong `build.gradle.kts`); Dependabot Gradle sẽ báo bản mới.
- Đã thử trên bản debug x86_64 và (13/12, chiều) bản **release có R8** x86_64 kênh `play` (kênh `github` dựng tại máy ký khoá debug nên cổng
  toàn vẹn chặn đúng "Phiên bản không chính thức"; `play` chưa ghim vân tay ⇒ không kiểm): Android 9 máy ảo ĐẠT - hộp tiếng Việt, vân tay lạ "Not
  recognized", vân tay đúng vào. Điều kiện Android 11+ đã đáp ứng (Galaxy M32 Android 13, mục trên). aar có sẵn quy tắc R8 (`proguard.txt`: `-dontwarn FingerprintManager**`, giữ callback
  `internal.FingerprintManagerCompat$Api23Impl$1`) nên app không tự thêm quy tắc.
- aar-metadata 1.4.0: `minCompileSdk=36` (minor 1), `minAndroidGradlePluginVersion=8.9.1`, `minSdk=24`. Repo đang AGP 9.1.0, compileSdk 36 của
  Flutter 3.47.8 - `checkAarMetadata` cho qua (bản debug dựng được). Hạ Flutter/AGP hoặc AGP sau này kiểm chặt số minor ⇒ có thể lỗi dựng (lỗi lúc
  dựng, không lỗi âm thầm lúc chạy).

## 7. Kết luận của người rà soát

- [ ] Đạt - được merge
- [x] Đạt có điều kiện - phải sửa các điểm ghi ở mục 6 trước khi phát hành (rà độc lập 13/12/2026: luồng mở khoá đóng an toàn khi huỷ/lỗi/ngoại
  lệ, `biometricOnly` giữ nguyên, đủ 3 chỗ cài `BiometricAuth` + 1 chỗ gọi, biometric 1.4.0 tương thích API `local_auth_android 2.3.0`, có quy tắc R8;
  test 13/13 xanh. Điều kiện: release R8 thử Android 9 + Android 11+ thật trước khi phát hành) - **cả hai điều kiện ĐÃ ĐẠT 13/12/2026** (Android 9
  máy ảo bản R8 `play`; Android 13 Galaxy M32 bản ký thật beta.2)
- [ ] Không đạt - lý do:
