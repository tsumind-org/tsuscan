/// Phiên bản app đang chạy (khuôn `YY.M.DDNN`, `VERSIONING.md` mục 2) - PHẢI khớp `version:` của `pubspec.yaml` (test
/// `update_gate_test` kiểm). Biến dựng `TSUSCAN_APP_VERSION` chỉ dùng cho test cổng phát hành "bản cũ thấy yêu cầu cập
/// nhật" (`APP_INTEGRITY.md` mục 6): dựng với phiên bản giả lập thấp hơn.
const appVersion = String.fromEnvironment('TSUSCAN_APP_VERSION', defaultValue: '26.11.1901');

/// Kênh phát hành (biết lúc dựng, khớp flavor Android): `github` (GitHub Releases) hoặc `play`.
const appChannel = String.fromEnvironment('TSUSCAN_CHANNEL', defaultValue: 'github');
