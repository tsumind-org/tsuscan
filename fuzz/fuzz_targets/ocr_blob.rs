//! Blob OCR của trang (P7c) từ kho/đồng bộ: không panic; blob đã nhận thì ghi lại vẫn đọc được.
#![no_main]

use libfuzzer_sys::fuzz_target;

fuzz_target!(|data: &[u8]| tsuscan_ffi::fuzzing::ocr_blob(data));
