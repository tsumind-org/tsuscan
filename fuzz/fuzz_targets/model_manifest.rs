//! Manifest mô hình (P7c): không panic; manifest đã nhận thì mọi URL là HTTPS và tên tệp không thoát khỏi thư mục mô hình.
#![no_main]

use libfuzzer_sys::fuzz_target;
use tsuscan_ml::manifest::Manifest;

fuzz_target!(|data: &str| {
    if let Ok(m) = Manifest::parse(data) {
        for s in &m.models {
            assert!(s.url.starts_with("https://"));
            let p = std::path::Path::new(&s.file);
            assert_eq!(p.components().count(), 1, "tên tệp {:?}", s.file);
            assert!(matches!(p.components().next(), Some(std::path::Component::Normal(_))));
        }
    }
});
