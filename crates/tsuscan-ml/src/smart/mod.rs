//! Tầng "thông minh" trên chữ OCR (P7c): nhận diện loại giấy tờ, gợi ý tên tài liệu, danh thiếp → vCard.
//!
//! Chỉ xử lý **chữ** đã nhận dạng trên máy, thuần Rust, không mạng, không mô hình: chạy được cả khi chưa tải mô hình
//! (chữ người dùng gõ/sửa tay). Đầu vào là dữ liệu không tin cậy (chữ OCR từ ảnh bất kỳ) ⇒ mọi hàm giới hạn độ dài,
//! không panic, có đích fuzz `fuzz/fuzz_targets/smart_text.rs`.

pub mod classify;
pub mod vcard;

pub use classify::{Classification, DocKind, TitleHint, classify, suggest_title};
pub use vcard::{Contact, Phone, PhoneKind, parse_business_card};

/// Số ký tự tối đa được xét (chữ OCR một trang thường < 5 000 ký tự; phần thừa bỏ qua để chặn chi phí bậc hai).
pub const MAX_INPUT_CHARS: usize = 20_000;

/// Cắt `text` về tối đa [`MAX_INPUT_CHARS`] ký tự, đúng ranh giới ký tự UTF-8.
#[must_use]
pub(crate) fn bounded(text: &str) -> &str {
    match text.char_indices().nth(MAX_INPUT_CHARS) {
        Some((i, _)) => &text[..i],
        None => text,
    }
}

/// Bỏ dấu tiếng Việt + chữ thường (so khớp từ khóa không phụ thuộc OCR có nhận đúng dấu hay không).
#[must_use]
pub(crate) fn fold(text: &str) -> String {
    use unicode_normalization::UnicodeNormalization;
    text.nfd()
        .filter(|c| !('\u{300}'..='\u{36f}').contains(c))
        .map(|c| match c {
            'đ' | 'Đ' => 'd',
            c => c,
        })
        .flat_map(char::to_lowercase)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fold_bo_dau_va_d() {
        assert_eq!(fold("CĂN CƯỚC Công Dân Đà Nẵng"), "can cuoc cong dan da nang");
    }

    #[test]
    fn bounded_cat_dung_ranh_gioi() {
        let s = "ă".repeat(MAX_INPUT_CHARS + 5);
        assert_eq!(bounded(&s).chars().count(), MAX_INPUT_CHARS);
        assert_eq!(bounded("abc"), "abc");
    }
}
