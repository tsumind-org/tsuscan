//! Fuzz tầng "thông minh" trên chữ OCR (P7c): nhận diện loại, gợi ý tên, danh thiếp → vCard.
//! Bất biến: không panic; vCard luôn đúng một thẻ, mọi dòng <= 75 octet.
#![no_main]

use libfuzzer_sys::fuzz_target;
use tsuscan_ml::smart::{DocKind, classify, parse_business_card, suggest_title};

fuzz_target!(|data: &[u8]| {
    let text = String::from_utf8_lossy(data);
    let c = classify(&text);
    let _ = suggest_title(&text, c.kind);
    let _ = suggest_title(&text, DocKind::Unknown);
    let v = parse_business_card(&text).to_vcard();
    // Chữ OCR không tạo được dòng thuộc tính mới: chỉ đúng một dòng BEGIN/END sau khi mở gấp dòng.
    let unfolded = v.replace("\r\n ", "");
    assert_eq!(unfolded.split("\r\n").filter(|l| *l == "BEGIN:VCARD").count(), 1);
    assert_eq!(unfolded.split("\r\n").filter(|l| *l == "END:VCARD").count(), 1);
    assert!(v.split("\r\n").all(|l| l.len() <= 75));
});
