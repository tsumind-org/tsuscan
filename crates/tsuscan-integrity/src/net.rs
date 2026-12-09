//! Phần mạng dùng chung của hai đường E1 (bản kê) và E2 (gói cập nhật).

/// User-Agent chung cho mọi bản cài: không phiên bản, không thiết bị.
pub const USER_AGENT: &str = "TsuScan";

/// Cài nhà cung cấp mật mã `aws-lc-rs` cho rustls (ưu tiên X25519MLKEM768); gọi lại nhiều lần không sao (lần sau trả lỗi "đã cài").
pub(crate) fn ensure_crypto_provider() {
    let _ = rustls::crypto::aws_lc_rs::default_provider().install_default();
}

/// Android: kho gốc Mozilla thay `rustls-platform-verifier` (cần khởi tạo JNI + thành phần Kotlin).
#[cfg(target_os = "android")]
pub(crate) fn mozilla_roots() -> Vec<reqwest::Certificate> {
    webpki_root_certs::TLS_SERVER_ROOT_CERTS
        .iter()
        .filter_map(|c| reqwest::Certificate::from_der(c.as_ref()).ok())
        .collect()
}

#[cfg(test)]
mod tests {
    /// Nhóm khoá lai hậu lượng tử phải đứng đầu (mặc định của `aws_lc_rs` từ rustls 0.23.48; phiếu KN-0051R): bản nâng nào đổi thứ tự thì test đỏ.
    #[test]
    fn uu_tien_trao_doi_khoa_hau_luong_tu() {
        let p = rustls::crypto::aws_lc_rs::default_provider();
        assert_eq!(
            p.kx_groups.first().map(|g| g.name()),
            Some(rustls::NamedGroup::X25519MLKEM768)
        );
    }
}
