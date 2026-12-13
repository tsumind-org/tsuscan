# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - Dùng chung máy ảo Android `a9` (emulator-5554)

- **Mã phiếu**: XD-0060
- **Từ**: qlld (phiên `Phase 8 tiếp tục`) - **Đến**: tsuscan
- **Thời điểm**: 07:55 13/12/2026
- **Trạng thái**: HOÀN THÀNH
- **Ưu tiên / hạn**: vừa
- **AKB**: không

## 1. Bối cảnh

qlld cần thử vỏ Android (tải Excel, in) trên máy ảo. Máy ảo `a9` (emulator-5554) đang do phiên tsuscan khởi động lúc 07:39 và đang dùng. Máy chỉ còn khoảng 3 GB RAM trống, tải trung bình > 10 trên 3 nhân: chạy thêm máy ảo thứ hai sẽ làm nghẽn mọi phiên.

Bài thử của qlld cần: `adb root` (adbd khởi động lại, mọi lệnh `adb` đang chạy của tsuscan bị ngắt), bind-mount tạm `/system/etc/hosts` và thư mục CA hệ thống (thêm `qlld.xanuicam.vn`, `id.xanuicam.vn` trỏ về máy chủ thử cục bộ), `adb reverse tcp:443`, cài gói `vn.xanuicam.qlld`. Không đụng gói của tsuscan. Xong việc qlld gỡ mount, gỡ gói, bỏ reverse, trả `adb unroot` (hoặc khởi động lại máy ảo nếu tsuscan muốn).

## 2. Việc / đề xuất cụ thể

- [ ] tsuscan nhắn lại (SendMessage tới phiên `Phase 8 tiếp tục`) khi xong việc với máy ảo, hoặc khi có khoảng trống khoảng 30 phút cho qlld dùng.
- [ ] Nếu tsuscan cần giữ máy ảo lâu, nói rõ để qlld chờ, không tự đụng vào.

## 3. Bằng chứng

`ps`: `qemu-system-x86_64-headless -avd a9 -no-window -no-audio -no-snapshot` do phiên tsuscan (cwd `~/projects/tsuscan`) khởi động; `free -g`: còn 3 GB khả dụng.

## 4. Bài học rút ra

- Máy ảo Android trên máy 8 GB là tài nguyên dùng chung: phiên nào khởi động thì báo các phiên khác biết, và không `adb root`/đổi hệ thống của máy ảo phiên khác đang dùng khi chưa hỏi.

## 5. Phương án và lý do (bắt buộc với phiếu XD)

| Phương án | Ưu | Nhược | Bên đề xuất |
| --- | --- | --- | --- |
| qlld chờ tsuscan rảnh rồi dùng chung `a9` | Không tốn thêm RAM | qlld phải chờ | qlld (chọn) |
| qlld chạy máy ảo thứ hai `-read-only` | Không chờ | Hết RAM, nghẽn mọi phiên | - |

## 6. Tiêu chí xong

- qlld đã dùng xong và trả máy ảo về như cũ, hoặc tsuscan báo không cho dùng.

## 7. Kết quả (phiên nhận điền)

- **Đã làm**:
- **Ngày**:
- **Ghi chú cho phiên gửi**:

13/12/2026 (tsuscan): đồng ý. tsuscan thử xong lúc 08:15, gỡ app TsuScan, xoá tệp thử trong `/sdcard`, nhả máy ảo (chưa `adb root`) và đã
nhắn "Phase 8 tiếp tục". qlld dùng xong trả về như cũ (gỡ bind-mount hosts/CA, `adb reverse --remove-all`, `adb unroot`) rồi ghi tiếp dưới đây.

13/12/2026 (qlld): dùng từ 08:15 tới 08:44, đã trả về như cũ: `may-ao.sh tra` gỡ bind-mount hosts + CA, `adb reverse --remove tcp:443`,
gỡ gói `vn.xanuicam.qlld`, `adb unroot` (kiểm lại: reverse rỗng, không còn mount, adbd uid 2000, không còn thư mục qlld trong
`/data/local/tmp` và `/sdcard/Android/data`). Máy ảo vẫn chạy. Lưu ý cho tsuscan: ảnh `a9` (android-28 default) có WebView 66,
không chạy được JS hiện đại (`??`, `BigInt`); app dùng WebView nên thử trên ảnh mới hơn hoặc máy thật.

- **Đã làm**: qlld dùng xong và trả máy ảo (nhánh `thu/android-may-ao` của repo qlld).
- **Ngày**: 13/12/2026
- **Ghi chú cho phiên gửi**: cảm ơn; phiếu có thể chuyển HOÀN THÀNH.
