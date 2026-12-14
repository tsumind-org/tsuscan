# ADR-0017: TsuScan chỉ làm Android, dừng bản Windows

- **Trạng thái**: ĐÃ CHẤP NHẬN - ngoại lệ với thứ tự nền tảng tuyệt đối của bộ quy ước (ADR-0009 mục 2: Website → Windows → Android) cho repo
  này; thay ADR-0016 mục 2 điểm 1 (bản ổn định Android chờ Windows) và phần Windows của ADR-0012 mục 2 điểm 2
- **Ngày**: 14/12/2026
- **Người quyết định**: chủ dự án TsuMIND ("Dự án TsuScan này không cần phiên bản Windows - tập trung ưu tiên xây dựng/phát triển hoàn thiện
  cho app Android", phiên agent-scan 14/12/2026); agent-scan soạn
- **Liên quan**: ADR-0009 bộ quy ước (phiếu gửi bộ quy ước XD-0063), ADR-0012, ADR-0016, `docs/ARCHITECTURE.md` mục 7 + 8, `docs/PLAN.md` P10/P12

## 1. Bối cảnh

Luồng cốt lõi của TsuScan là chụp giấy tờ bằng camera điện thoại. Android đã có bản thử nghiệm (`26.12.1101-beta.1`, `26.12.1301-beta.2`), khoá
ký, cổng phiên bản và cập nhật một chạm. Bản Windows (P10: bố cục máy tính, webcam, máy scan thật WIA/TWAIN) chưa bắt đầu, nhưng thứ tự tuyệt
đối của hệ bắt bản ổn định Android và Google Play phải chờ Windows hoàn thiện - nghĩa là người dùng Android phải chờ một nền tảng TsuScan không cần.

## 2. Quyết định

1. **Android là nền tảng duy nhất đang phát triển và phát hành** của TsuScan. Bản ổn định Android (không `-beta`) và Google Play KHÔNG còn chờ Windows.
2. **Windows DỪNG** như Linux/macOS/iOS (ADR-0009 2.4): không dựng, không ký, không phát hành, không job CI. Gỡ workflow `app-platforms.yml`
   (job `windows` x64). Mã `apps/app/windows/` giữ nguyên, không sửa.
3. **Website** bỏ mọi hứa hẹn bản Windows (nền tảng "Sắp có", khối "Máy scan trên Windows", câu hỏi thường gặp, `operatingSystem`); chỉ ghi
   Android. Không thêm dòng "Windows: tạm dừng" (`PRODUCT_POLICY.md` 5.1 điểm 4a: không liệt kê nền tảng đã dừng).
4. **P10** thành "dừng"; **máy scan thật** thu về **eSCL qua mạng trên Android** (Phase sau, không bắt buộc), WIA/TWAIN dừng cùng Windows.
   **P9 TsuLink** đổi thành đồng bộ Android ⇄ Android cùng mạng nội bộ.
5. Lựa chọn này **không đổi tên miền, định danh, khoá ký, bản kê**: `com.tsumind.tsuscan`, `app-integrity.json` (`platforms: ["android"]`) đã
   đúng sẵn.

## 3. Khôi phục khi chủ dự án cần lại bản Windows

```bash
git show 0cf1dda:.github/workflows/app-platforms.yml   # job windows (windows-2025, flutter build windows x64)
```

Chép lại workflow, ghim lại SHA action/runner hiện hành; mở lại P10 trong `docs/PLAN.md`; website thêm lại nền tảng Windows; ADR mới thay ADR này.

## 4. Hệ quả

- Bản ổn định Android có thể phát hành khi đạt tiêu chí của chính nó ⇒ cổng "Cập nhật ngay" hoạt động từ bản chính thức đầu tiên (bản `-beta`
  theo bộ quy ước không nâng bản kê).
- Tiết kiệm phút runner Windows (job 75 phút mỗi PR đụng app).
- Lỗi biên dịch riêng Windows không còn bị bắt; chấp nhận vì nền tảng đã dừng.
- Lệch chuẩn được khai ở `AGENTS.md` B.4 và phiếu XD-0063 gửi bộ quy ước (cổng kiểm thứ tự nền tảng, nếu có, cần ghi nhận ngoại lệ).
