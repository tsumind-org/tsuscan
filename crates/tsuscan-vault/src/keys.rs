//! Phân cấp khóa (ADR-0009 mục 3.4, ADR-0015).
//!
//! ```text
//! khóa CSDL (kho bí mật thiết bị) ─ mở → CSDL ⊃ MK ─ bọc → DK (mỗi tài liệu) ─ bọc → FK (mỗi tệp trang)
//!                                               └─ bọc → SK (mỗi tệp chữ ký)
//! ```
//!
//! MK không bao giờ rời thiết bị. Sao lưu/chuyển máy dùng `.tsubak` (mật khẩu + KDF riêng của khuôn, ADR-0013 mục 2.3);
//! gói khóa mật khẩu + 24 từ cho máy chủ đã gỡ (ADR-0015).

use crate::envelope::{self, Kind};
use crate::error::Result;
use crate::key::Key32;

/// Ngữ cảnh bọc khóa (AAD). Mỗi loại khóa một ngữ cảnh ⇒ không tráo được bản bọc giữa các chỗ dùng.
pub mod context {
    /// DK của tài liệu `doc_id` bọc bằng MK.
    #[must_use]
    pub fn document(doc_id: &str) -> String {
        format!("dk|{doc_id}")
    }

    /// FK của tệp `file_id` bọc bằng DK.
    #[must_use]
    pub fn file(file_id: &str) -> String {
        format!("fk|{file_id}")
    }

    /// FK của tệp chữ ký `sig_id` bọc bằng MK (chữ ký không thuộc tài liệu nào).
    #[must_use]
    pub fn signature(sig_id: &str) -> String {
        format!("sk|{sig_id}")
    }

    /// Lớp chú thích của trang `page_id`, niêm phong bằng DK của tài liệu chứa trang.
    #[must_use]
    pub fn annotations(page_id: &str) -> String {
        format!("an|{page_id}")
    }

    /// Tệp tạm `name` của một lần nhập `.tsubak` (P8), mã hóa bằng khóa ngẫu nhiên chỉ sống trong RAM của lần nhập đó.
    #[must_use]
    pub fn staging(name: &str) -> String {
        format!("st|{name}")
    }
}

/// Bọc `key` bằng `kek` trong ngữ cảnh `ctx`.
///
/// # Errors
/// [`VaultError::Random`].
pub fn wrap(kek: &Key32, ctx: &str, key: &Key32) -> Result<Vec<u8>> {
    envelope::seal(kek, Kind::Key, ctx.as_bytes(), key.as_bytes())
}

/// Mở khóa đã bọc.
///
/// # Errors
/// [`VaultError::Decrypt`] khi sai KEK/ngữ cảnh; [`VaultError::Format`] khi bản bọc hỏng.
pub fn unwrap(kek: &Key32, ctx: &str, wrapped: &[u8]) -> Result<Key32> {
    let pt = envelope::open(kek, Kind::Key, ctx.as_bytes(), wrapped)?;
    Key32::from_slice(&pt)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn dk_fk_wrapping_is_context_bound() {
        let mk = Key32::from_bytes([1; 32]);
        let dk = Key32::from_bytes([2; 32]);
        let w = wrap(&mk, &context::document("a"), &dk).unwrap_or_default();
        assert!(matches!(unwrap(&mk, &context::document("a"), &w), Ok(k) if k.as_bytes() == dk.as_bytes()));
        assert!(unwrap(&mk, &context::document("b"), &w).is_err());
        assert!(unwrap(&mk, &context::file("a"), &w).is_err());
    }
}
