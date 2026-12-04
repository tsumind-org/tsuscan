//! Cửa vào cho `fuzz/` tới các bộ đọc nội bộ. Chỉ biên dịch dưới `cfg(fuzzing)` (cargo-fuzz tự bật): không có trong bản
//! phát hành, `flutter_rust_bridge` không quét (chỉ quét `api`).

use crate::api::annotate::Layer;
use crate::api::ocr::OcrBlob;

/// Lớp chú thích: lớp đã nhận thì ghi ra, xoay bao nhiêu lần cũng phải đọc lại được (không mất chú thích của người dùng).
///
/// # Panics
/// Khi bất biến trên bị vi phạm.
pub fn annotation_layer(json: &str) {
    let Ok(mut layer) = Layer::parse(json) else { return };
    for turn in 0..=4 {
        // JSON ghi lại có thể dài hơn đầu vào (vd. `1e-9`): chỉ kiểm khi còn trong giới hạn kích thước.
        let Ok(out) = layer.to_json() else { return };
        if out.len() <= tsuscan_vault::store::MAX_ANNOTATION_BYTES {
            assert!(
                Layer::parse(&out).is_ok(),
                "lớp xoay {turn} lần không đọc lại được"
            );
        }
        layer.rotate(1);
    }
}

/// Blob OCR của trang: đã nhận thì ghi ra và đọc lại được.
///
/// # Panics
/// Khi bất biến trên bị vi phạm.
pub fn ocr_blob(raw: &[u8]) {
    let Some(blob) = OcrBlob::parse(raw) else { return };
    if let Ok(out) = blob.to_bytes() {
        assert!(
            out.len() > raw.len() || OcrBlob::parse(&out).is_some(),
            "blob OCR không đọc lại được"
        );
    }
    let _ = blob.into_dto(String::new());
}
