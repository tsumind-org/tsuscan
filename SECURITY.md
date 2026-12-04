# Chính sách bảo mật - Tsu Scan

## Báo lỗ hổng

**KHÔNG mở issue công khai.** Dùng [Báo cáo lỗ hổng riêng tư của GitHub](https://github.com/tsumind-org/tsuscan/security/advisories/new).
Gửi kèm: thành phần (app/web), phiên bản, cách tái hiện, tác động. Phản hồi trong 7 ngày, bản sửa lỗi
nghiêm trọng trong 30 ngày. Quy trình chung: [`.standards/SECURITY.md`](.standards/SECURITY.md).

## Cam kết bảo mật (dữ liệu mức D3)

- **Xử lý trên thiết bị**: dò mép, AI, OCR chạy trên máy; ảnh và chữ không gửi ra mạng ([ADR-0002](docs/adr/0002-xu-ly-tren-thiet-bi-tract-onnx.md)).
- **Mã hóa khi lưu**: CSDL và tệp trang trên máy đều mã hóa; khóa trong kho bí mật của hệ điều hành.
- **Dữ liệu chỉ ở thiết bị**: không tài khoản, không máy chủ; đồng bộ trực tiếp giữa máy đã ghép đôi trong mạng nội bộ
  (mTLS ghim vân tay), sao lưu `.tsubak` mã hóa; mạng chỉ để kiểm phiên bản và tải tài nguyên đã ghim
  ([ADR-0013](docs/adr/0013-du-lieu-chi-o-thiet-bi-dong-bo-tsulink.md), [`network-egress.json`](network-egress.json)).
- **Mã an toàn bộ nhớ**: bộ đọc ảnh/PDF/dữ liệu máy scan viết bằng Rust, kiểm thử fuzz.

## Kiểm chứng bản tải về

Mỗi bản phát hành kèm `SHA256SUMS` và chứng thực nguồn gốc bản build:

```bash
gh attestation verify <tệp> --repo tsumind-org/tsuscan
```

Bản phát hành trước 30/11/2026 (khi org GitHub còn tên `tsudev-org`) mang danh tính ký cũ / Releases built before 30/11/2026 carry the old signing identity: dùng / use `tsudev-org/tsuscan` thay cho / instead of `tsumind-org/tsuscan` (TMNC-EXCEPTION).
