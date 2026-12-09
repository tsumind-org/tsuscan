//! Kiểm lại gói ngay trước khi giao cho trình cài (`APP_INTEGRITY.md` mục 2.7): tệp trong thư mục đệm có thể bị đổi
//! giữa lúc tải xong ([`crate::update`]) và lúc cài. Chạy bộ cài Windows làm ở P10; Android giao cho `PackageInstaller`.

use crate::update::{Package, Target, UpdateError, verify_file};
use std::path::{Path, PathBuf};

/// Kiểm lại gói `pkg` trong `dir` ngay trước khi chạy: tên tệp đúng mẫu của phiên bản (không có thành phần đường dẫn),
/// cỡ + SHA-256 trùng mô tả đã ký. Trả đường dẫn tệp được phép chạy.
///
/// # Errors
/// [`UpdateError::Mismatch`] khi tên/phiên bản sai khuôn; lỗi của [`verify_file`] khi tệp thiếu hoặc bị đổi.
pub fn checked_installer(dir: &Path, target: Target, pkg: &Package) -> Result<PathBuf, UpdateError> {
    let v_ok = !pkg.version.is_empty()
        && pkg.version.len() <= 32
        && pkg
            .version
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'.' || b == b'-');
    if !v_ok || pkg.asset != target.asset_name(&pkg.version) {
        return Err(UpdateError::Mismatch);
    }
    let path = dir.join(&pkg.asset);
    if path.parent() != Some(dir) {
        return Err(UpdateError::Mismatch);
    }
    verify_file(&path, pkg)?;
    Ok(path)
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used)]

    use super::*;
    use sha2::{Digest, Sha256};

    #[test]
    fn kiem_lai_goi_truoc_khi_cai() {
        let dir = tempfile::tempdir().unwrap();
        let body = b"apk thu".repeat(100);
        let t = Target::AndroidArm64;
        let pkg = Package {
            version: "26.12.1001".into(),
            asset: t.asset_name("26.12.1001"),
            size: body.len() as u64,
            sha256: crate::update::to_hex(&Sha256::digest(&body)),
        };
        let path = dir.path().join(&pkg.asset);
        assert_eq!(
            checked_installer(dir.path(), t, &pkg),
            Err(UpdateError::Io),
            "thiếu tệp"
        );
        std::fs::write(&path, &body).unwrap();
        assert_eq!(checked_installer(dir.path(), t, &pkg), Ok(path.clone()));
        assert_eq!(
            checked_installer(dir.path(), Target::AndroidUniversal, &pkg),
            Err(UpdateError::Mismatch),
            "gói của đích khác"
        );
        for (version, asset) in [
            ("26.12.1001", "../x.apk".to_owned()),
            ("../../x", t.asset_name("../../x")),
            ("", t.asset_name("")),
        ] {
            let bad = Package {
                version: version.into(),
                asset,
                ..pkg.clone()
            };
            assert_eq!(
                checked_installer(dir.path(), t, &bad),
                Err(UpdateError::Mismatch),
                "{version}"
            );
        }
        // Tráo tệp cùng cỡ sau khi tải.
        let mut swapped = body;
        swapped[0] ^= 1;
        std::fs::write(&path, swapped).unwrap();
        assert_eq!(
            checked_installer(dir.path(), t, &pkg),
            Err(UpdateError::HashMismatch)
        );
    }
}
