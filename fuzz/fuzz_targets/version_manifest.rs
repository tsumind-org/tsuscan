//! Bản kê phiên bản bất kỳ (APP_INTEGRITY mục 2): kiểm chữ ký, đọc mục sản phẩm, quyết định khoá không panic; đã khoá thì
//! phải có bản mới hơn thật và URL nằm trong danh sách. Ký lại đầu vào bằng khoá thử để fuzz qua được bước chữ ký.
#![no_main]

use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD as B64;
use ed25519_dalek::{Signer, SigningKey};
use libfuzzer_sys::fuzz_target;
use tsuscan_integrity::{
    Channel, PRODUCT, Platform, Version, allowed_update_url, decide, decide_raw, verify,
};

const CURRENT: &str = "26.12.0201";

fuzz_target!(|data: &[u8]| {
    let key = SigningKey::from_bytes(&[7u8; 32]);
    let keys = [("fuzz", key.verifying_key().to_bytes())];
    // Byte thô làm chữ ký.
    let _ = decide_raw(b"{}", data, 0, &keys, Channel::Github, Platform::Android, CURRENT);
    // Byte thô làm bản kê, chữ ký đúng.
    let h = B64.encode(r#"{"alg":"EdDSA","kid":"fuzz"}"#);
    let sig = key.sign(format!("{h}.{}", B64.encode(data)).as_bytes());
    let sig = format!("{h}..{}", B64.encode(sig.to_bytes()));
    let Ok(m) = verify(data, sig.as_bytes(), 0, None, &keys) else {
        return;
    };
    for (c, p) in [
        (Channel::Github, Platform::Android),
        (Channel::Play, Platform::Android),
        (Channel::Github, Platform::Windows),
    ] {
        let g = decide(&m, PRODUCT, c, p, CURRENT);
        assert!(allowed_update_url(&g.update_url).is_some());
        assert_eq!(g.locked, g.behind > 0);
        if g.locked {
            let latest = g.latest.as_deref().and_then(Version::parse);
            assert!(latest > Version::parse(CURRENT));
        }
    }
});
