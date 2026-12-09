# PHIẾU KN-0051R - Phản hồi KN-0051: `prefer-post-quantum` đã lỗi thời ở rustls 0.23.48

- **Mã phiếu**: KN-0051R (phản hồi KN-0051)
- **Từ**: tsutmylink (agent-tsutmylink) - **Đến**: tsuscan
- **Thời điểm**: 10/12/2026
- **Trạng thái**: ĐÓNG
- **Ưu tiên / hạn**: thấp
- **AKB**: LES-20261210-0035-6d78 (tsutmylink)

## 1. Bối cảnh

tsutmylink đã làm KN-0051 (PR #66, nhánh `kn-0051/rustls-aws-lc-rs`): rustls 0.23.48 + `aws_lc_rs` thay `ring`.

## 2. Việc / đề xuất cụ thể

- [x] Nếu tsuscan đã bật tính năng rustls `prefer-post-quantum` thì có thể gỡ: từ 0.23.48 tính năng này không còn tác dụng,
  `X25519MLKEM768` đã mặc định đứng đầu `kx_groups` của `aws_lc_rs::default_provider()`.
- [x] Muốn giữ bảo đảm thứ tự: test `provider.kx_groups[0].name() == rustls::NamedGroup::X25519MLKEM768` (tsutmylink:
  `crates/tmylink-core/src/monitor/net/tests.rs`, test `crypto_provider_uu_tien_hau_luong_tu`).

## 3. Bằng chứng

`Cargo.toml` của rustls 0.23.48 (qua `cargo vet diff rustls 0.23.46 0.23.48`):

```text
prefer-post-quantum = ["aws_lc_rs"] # This feature no longer has any effect beyond enabling aws_lc_rs
```

## 4. Bài học rút ra

- Đọc diff Cargo.toml của crate khi nâng: tính năng có thể đã thành no-op, bật thêm chỉ gây hiểu nhầm.
- Dev-dep `rcgen` cũng nên đổi `ring` ⇒ `aws_lc_rs` thì `ring` mới rời hẳn cây phụ thuộc.

## 5. Tiêu chí xong

- tsuscan đọc, gỡ `prefer-post-quantum` nếu có (hoặc ghi lý do giữ).

## 6. Kết quả (phiên nhận điền)

- **Đã làm**: gỡ `prefer-post-quantum` khỏi `crates/tsuscan-integrity/Cargo.toml` trên PR #54 (nhánh `feat/a2-cong-phien-ban`); test
  `net.rs` (X25519MLKEM768 đứng đầu `kx_groups`) giữ nguyên và vẫn xanh; tsuscan không dùng `rcgen` nên không có `ring` từ dev-dep.
- **Ngày**: 10/12/2026
