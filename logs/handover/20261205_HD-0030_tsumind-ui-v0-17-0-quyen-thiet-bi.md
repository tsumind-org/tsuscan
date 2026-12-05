# PHIẾU HD-0030 - `tsumind_ui` v0.17.0: quyền GHI theo thiết bị trên màn "Đồng bộ thiết bị"

- **Mã phiếu**: HD-0030 (`HD` hợp đồng dùng chung) - **Từ**: tsumind-ui-flutter (TL5) - **Đến**: tsuscan
- **Thời điểm**: 05/12/2026 - **Trạng thái**: MỞ - **Ưu tiên**: thấp (khi tsuscan làm Phase P9 / màn đồng bộ)

## 1. Bối cảnh

tsulink v0.12.0 thêm quyền GHI theo thiết bị, kiểm ở bên nhận (ADR-0008 của tsulink). `tsumind_ui` v0.17.0 (Release
https://github.com/tsumind-org/tsumind-ui-flutter/releases/tag/v0.17.0) hiện quyền trên màn chung. tsuscan tự cài `TsuLinkController`
bằng lõi Rust riêng (HD-0005), nên cần biết hợp đồng mới. Không phá vỡ API: controller không cài phần mới vẫn chạy, màn ẩn mục quyền.

## 2. Việc cho tsuscan

- [ ] Khi controller của tsuscan nối crate `tsulink` >= 0.12.0: cài thêm giao diện `TsuLinkAccessControl`
      (`Future<bool> setDeviceAccess(String fingerprint, TsuLinkAccess access)`) và điền `TsuLinkDevice.access` khi trả danh sách thiết bị.
- [ ] Muốn có lựa chọn "Giới hạn": truyền `TsuLinkSyncScreen(accessItems: [TsuLinkAccessItem.table('<bảng>', '<tên dễ hiểu>'), ...])`.
- [ ] Không bắt buộc - chỉ khi tsuscan muốn người dùng đặt quyền theo thiết bị.

## 3. Bằng chứng

- tsumind-ui-flutter `docs/adr/0003-*.md` mục 5, `CHANGELOG.md` `[0.17.0]`, README mục "Đồng bộ thiết bị"; PR #61, 247 test đạt.

## 4. Bài học rút ra

- Thêm khả năng mới vào giao diện trừu tượng đã có người cài: tách thành giao diện tuỳ chọn và kiểm `is`, đừng thêm phương thức
  trừu tượng (phá mọi cài đặt sẵn có).

## 7. Kết quả (phiên nhận điền)

