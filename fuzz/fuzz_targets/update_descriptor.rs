//! Mô tả gói cập nhật bất kỳ (APP_INTEGRITY mục 2.7): không panic; mô tả được nhận thì đúng phiên bản, tên tệp, trần cỡ.
#![no_main]

use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD as B64;
use ed25519_dalek::{Signer, SigningKey};
use libfuzzer_sys::fuzz_target;
use tsuscan_integrity::update::{MAX_PACKAGE_BYTES, Target, verify_descriptor};

const CURRENT: &str = "26.12.0201";
const LATEST: &str = "26.12.1001";

fuzz_target!(|data: &[u8]| {
    let key = SigningKey::from_bytes(&[7u8; 32]);
    let keys = [("fuzz", key.verifying_key().to_bytes())];
    let h = B64.encode(r#"{"alg":"EdDSA","kid":"fuzz"}"#);
    let sig = key.sign(format!("{h}.{}", B64.encode(data)).as_bytes());
    let sig = format!("{h}..{}", B64.encode(sig.to_bytes()));
    for t in Target::ALL {
        if let Ok(p) = verify_descriptor(data, sig.as_bytes(), &keys, t, LATEST, CURRENT) {
            assert_eq!(p.version, LATEST);
            assert_eq!(p.asset, t.asset_name(LATEST));
            assert!(p.size > 0 && p.size <= MAX_PACKAGE_BYTES && p.sha256.len() == 64);
        }
    }
    // `latest` lạ (đi vào URL và tên tệp) không bao giờ được nhận cùng mô tả này.
    if let Ok(s) = std::str::from_utf8(data) {
        assert!(verify_descriptor(b"{}", sig.as_bytes(), &keys, Target::AndroidArm64, s, CURRENT).is_err());
    }
});
