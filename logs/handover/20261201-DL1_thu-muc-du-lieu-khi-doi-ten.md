# Phiếu DL1 - Đổi `CompanyName` / định danh app làm "mất" dữ liệu người dùng (TM7) - tsuscan

- **Từ**: agent-qulythuchi, 01/12/2026 (chủ dự án uỷ quyền lập phiếu cho repo liên quan)
- **Trạng thái**: HOÀN THÀNH (09/12/2026) - **Mức**: CAO (mất dữ liệu người dùng âm thầm, không cổng CI nào bắt)
- **Căn cứ**: qulythuchi PR #111 + `docs/security-reviews/20261201-b8-thu-muc-du-lieu-windows.md` (phân tích + mã mẫu),
  AKB `LES-20261201-1835-d44c`, `.standards/docs/TSUMIND_MIGRATION.md` (B8 định danh app)

## 1. Vấn đề

qulythuchi PR #100 đổi `CompanyName` trong `windows/runner/Runner.rc` TsuDEV → TsuMIND. `path_provider_windows` đặt
`getApplicationSupportDirectory()` = `%APPDATA%\<CompanyName>\<ProductName>` ⇒ bản kế tiếp KHÔNG thấy dữ liệu cũ
(flutter_secure_storage_windows lưu `flutter_secure_storage.dat` ở đó, shared_preferences lưu `shared_preferences.json`,
CSDL thường cũng ở đó) và tạo dữ liệu trống. Bắt được trước phát hành.

Repo này hiện: `apps/app/windows/runner/Runner.rc` CompanyName = `TsuDEV`, ProductName = `Tsu Scan`; Linux `APPLICATION_ID` /
macOS bundle ID (app sandbox) / Android `applicationId` = `com.tsudev.tsuscan`. Gói lưu trữ: flutter_secure_storage, shared_preferences, path_provider.

## 2. Việc cần làm (TRƯỚC hoặc CÙNG PR đổi tên TM7 chạm các định danh trên)

1. **Windows `CompanyName`** (và `ProductName`): đổi ⇒ BẮT BUỘC bước chép lần chạy đầu trước mọi truy cập lưu trữ (mẫu:
   qulythuchi `apps/app/lib/data/legacy_dir_native.dart` + `test/legacy_dir_test.dart`: chép cả thư mục, giữ bản cũ, tệp
   dấu "xong" chép cuối, chạy lại được khi bị ngắt, lỗi ⇒ dừng chứ không tạo dữ liệu/khoá mới). Hoặc GIỮ `TsuDEV` +
   `TMNC-EXCEPTION`. Tệp DPAPI của flutter_secure_storage_windows không gắn đường dẫn ⇒ chép được.
2. **Linux `APPLICATION_ID`**: đổi ⇒ thư mục `~/.local/share/<id>` đổi VÀ flutter_secure_storage_linux biên dịch cứng
   thuộc tính libsecret `account=<id>.secureStorage` ⇒ khoá cũ không đọc được nếu không có mã native. Khuyến nghị: GIỮ ID cũ.
3. **macOS bundle ID** (sandbox): container `~/Library/Containers/<id>` mới, KHÔNG đọc được container cũ. Khuyến nghị: GIỮ
   ID cũ (hoặc chỉ đổi khi có đường khôi phục: đồng bộ/xuất-nhập).
4. **Android `applicationId`**: đổi = app mới trên Play, không chuyển dữ liệu trên máy - quyết định của chủ dự án theo B8.
5. Nghiệm thu: cài bản phát hành cuối, tạo dữ liệu, nâng lên bản mới ⇒ dữ liệu còn nguyên (ít nhất Windows).

## 3. Kết quả (agent repo điền)

- **09/12/2026 - agent-scan**: không áp dụng bước chuyển dữ liệu - mọi định danh đã đổi TRƯỚC bản phát hành đầu tiên (chưa có người dùng,
  chưa có dữ liệu trên máy nào ngoài máy thử): Windows `Runner.rc` `CompanyName` = `TsuMIND`, `ProductName` = `TsuScan`; Linux
  `APPLICATION_ID`, macOS bundle ID, Android `applicationId`/`namespace` = `com.tsumind.tsuscan` (phiếu HD-0007, PR #26). Mục 5 (cài bản
  cũ rồi nâng) không có bản cũ để thử. Từ bản phát hành đầu, mọi lần đổi định danh sau này PHẢI có bước chép lần chạy đầu như mục 2.1.
