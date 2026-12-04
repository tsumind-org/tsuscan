//! Lớp chú thích JSON (P7b) từ kho/đồng bộ: không panic; lớp đã nhận thì xoay và ghi lại vẫn đọc được.
#![no_main]

use libfuzzer_sys::fuzz_target;

fuzz_target!(|data: &str| tsuscan_ffi::fuzzing::annotation_layer(data));
