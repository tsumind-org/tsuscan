//! Mô hình `data/tsuscan.json` trong `.tsubak` (P8): bộ đọc dữ liệu không tin cậy - không panic; mô hình đã nhận thì
//! mọi tệp được tham chiếu đúng một lần và đường dẫn đúng quy ước. Byte đầu chọn danh sách tệp giả.
#![no_main]

use std::collections::HashMap;

use libfuzzer_sys::fuzz_target;
use tsuscan_vault::store::backup::fuzzing::parse_and_validate;

fuzz_target!(|data: &[u8]| {
    let Some((&sel, json)) = data.split_first() else { return };
    let mut files = HashMap::new();
    if sel & 1 == 1 {
        files.insert("files/pages/00000000000000000000000000000001.jpg".to_owned(), usize::from(sel));
    }
    if sel & 2 == 2 {
        files.insert("files/signatures/00000000000000000000000000000003.png".to_owned(), 8);
    }
    if let Ok(m) = parse_and_validate(json, &files) {
        let referenced = m
            .pages
            .iter()
            .flat_map(|p| [&p.image, &p.ocr, &p.annotations])
            .chain(m.signatures.iter().map(|s| &s.image))
            .flatten()
            .count();
        assert_eq!(referenced, files.len());
    }
});
