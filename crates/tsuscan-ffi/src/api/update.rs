//! Cập nhật một chạm Android (A2, DP-0003, `APP_INTEGRITY.md` mục 2.7): tải + kiểm APK có tiến trình/huỷ, kiểm lại ngay
//! trước khi giao cho `PackageInstaller` (Kotlin). Chép từ tsutmylink (`api/update.rs`), bỏ phần NSIS/Scoop (Windows - P10).
//!
//! Luồng giao diện (kênh `github`): [`update_download`] (luồng tiến trình) ⇒ [`update_checked_path`] ⇒ `PackageInstaller`.
//! Kênh `play`: In-App Updates (Kotlin), không qua lõi. Lỗi trả `ApiErrorKind::Update*` để giao diện hiện một câu +
//! **Thử lại** + **Tải thủ công**.

use super::error::{ApiError, ApiErrorKind};
use crate::frb_generated::StreamSink;
use flutter_rust_bridge::frb;
use std::path::Path;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use tsuscan_integrity::install;
use tsuscan_integrity::update::{self, Package, Target, UpdateError};

/// Bước tối thiểu giữa hai sự kiện tiến trình (byte) - tránh dội hàng nghìn sự kiện qua cầu.
const PROGRESS_STEP: u64 = 256 * 1024;

/// Gói của kiến trúc nào (ADR-0016). Bộ cài Windows thêm ở P10.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum UpdateTarget {
    /// APK Android chỉ `arm64-v8a`.
    AndroidArm64,
    /// APK Android nhiều ABI.
    AndroidUniversal,
}

impl From<UpdateTarget> for Target {
    fn from(t: UpdateTarget) -> Self {
        match t {
            UpdateTarget::AndroidArm64 => Self::AndroidArm64,
            UpdateTarget::AndroidUniversal => Self::AndroidUniversal,
        }
    }
}

/// Sự kiện của lượt tải: tiến trình, rồi một sự kiện cuối có [`UpdateEvent::package`]. Lỗi/huỷ là lỗi của luồng.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpdateEvent {
    /// Số byte đã tải.
    pub received: u64,
    /// Tổng số byte (từ mô tả gói đã ký).
    pub total: u64,
    /// Có ở sự kiện cuối: gói đã tải + kiểm xong, chờ cài.
    pub package: Option<UpdatePackage>,
}

/// Gói đã tải + kiểm, chờ cài.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpdatePackage {
    /// Phiên bản gói.
    pub version: String,
    /// Tên tệp gói trong thư mục tạm.
    pub asset: String,
    /// Số byte.
    pub size: u64,
    /// SHA-256 (hex) theo mô tả đã ký - kiểm lại ngay trước khi cài.
    pub sha256: String,
}

impl From<Package> for UpdatePackage {
    fn from(p: Package) -> Self {
        Self {
            version: p.version,
            asset: p.asset,
            size: p.size,
            sha256: p.sha256,
        }
    }
}

impl From<UpdatePackage> for Package {
    fn from(p: UpdatePackage) -> Self {
        Self {
            version: p.version,
            asset: p.asset,
            size: p.size,
            sha256: p.sha256,
        }
    }
}

/// Nút **Huỷ** cho một lượt tải.
#[frb(opaque)]
#[derive(Debug, Clone, Default)]
pub struct UpdateCancel(Arc<AtomicBool>);

impl UpdateCancel {
    /// Nút mới.
    #[frb(sync)]
    #[must_use]
    pub fn new() -> Self {
        Self::default()
    }

    /// Huỷ (gọi nhiều lần không sao): lượt tải dừng ở khối kế tiếp, xoá tệp tạm, trả `Cancelled`.
    #[frb(sync)]
    pub fn cancel(&self) {
        self.0.store(true, Ordering::Relaxed);
    }
}

fn api_err(e: UpdateError) -> ApiError {
    let kind = match e {
        UpdateError::NotNewer => ApiErrorKind::UpdateNotNewer,
        UpdateError::Network => ApiErrorKind::UpdateNetwork,
        UpdateError::TooLarge => ApiErrorKind::UpdateTooLarge,
        UpdateError::BadSignature => ApiErrorKind::UpdateBadSignature,
        UpdateError::Mismatch => ApiErrorKind::UpdateMismatch,
        UpdateError::HashMismatch => ApiErrorKind::UpdateHashMismatch,
        UpdateError::Cancelled => ApiErrorKind::Cancelled,
        UpdateError::Io => ApiErrorKind::Storage,
    };
    ApiError::new(kind, e.to_string())
}

/// Tải + kiểm gói `target` của `latest` vào `temp_dir` (`<cacheDir>/update`), đẩy sự kiện qua `events`: tiến trình (thưa,
/// mỗi 256 KiB) rồi sự kiện cuối kèm gói. Lỗi/huỷ ⇒ lỗi luồng, không còn tệp tạm.
///
/// # Errors
/// `Update*` / `Cancelled` / `Storage` theo lý do dừng; bản đang chạy không bị đụng tới.
pub fn update_download(
    temp_dir: String,
    latest: String,
    current: String,
    target: UpdateTarget,
    cancel: &UpdateCancel,
    events: StreamSink<UpdateEvent>,
) -> Result<(), ApiError> {
    let rt = tokio::runtime::Builder::new_current_thread()
        .enable_all()
        .build()
        .map_err(|_| api_err(UpdateError::Io))?;
    let mut last: Option<u64> = None;
    let mut report = |received: u64, total: u64| {
        if last.is_none_or(|l| received >= l + PROGRESS_STEP || received == total) {
            last = Some(received);
            // Phía Dart đã thôi nghe ⇒ bỏ qua; nút Huỷ mới là đường dừng.
            let _ = events.add(UpdateEvent {
                received,
                total,
                package: None,
            });
        }
    };
    let (_, pkg) = rt
        .block_on(update::fetch_verified(
            Path::new(&temp_dir),
            target.into(),
            &latest,
            &current,
            &cancel.0,
            &mut report,
        ))
        .map_err(api_err)?;
    let _ = events.add(UpdateEvent {
        received: pkg.size,
        total: pkg.size,
        package: Some(pkg.into()),
    });
    Ok(())
}

/// Kiểm lại gói (tên đúng khuôn của `target` + phiên bản, cỡ + SHA-256 trùng mô tả đã ký) ngay trước khi giao cho
/// `PackageInstaller`; trả đường dẫn tệp được phép cài. Sai ⇒ giao diện dọn tệp tạm.
///
/// # Errors
/// `UpdateMismatch` khi tên/phiên bản sai khuôn; `UpdateHashMismatch`/`Storage` khi tệp bị đổi hoặc thiếu.
#[frb(sync)]
pub fn update_checked_path(
    temp_dir: String,
    target: UpdateTarget,
    package: UpdatePackage,
) -> Result<String, ApiError> {
    install::checked_installer(Path::new(&temp_dir), target.into(), &package.into())
        .map(|p| p.to_string_lossy().into_owned())
        .map_err(api_err)
}

/// Dọn tệp tạm cập nhật (sau huỷ/lỗi, và lần mở đầu tiên sau cập nhật).
#[frb(sync)]
pub fn update_clean(temp_dir: String) {
    update::clean(Path::new(&temp_dir));
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used)]

    use super::*;

    #[test]
    fn loai_loi_on_dinh() {
        assert_eq!(api_err(UpdateError::Cancelled).kind, ApiErrorKind::Cancelled);
        assert_eq!(
            api_err(UpdateError::BadSignature).kind,
            ApiErrorKind::UpdateBadSignature
        );
        assert_eq!(
            api_err(UpdateError::HashMismatch).kind,
            ApiErrorKind::UpdateHashMismatch
        );
        assert_eq!(api_err(UpdateError::Io).kind, ApiErrorKind::Storage);
    }

    #[test]
    fn kiem_lai_apk_truoc_khi_cai() {
        use sha2::{Digest, Sha256};
        let dir = tempfile::tempdir().unwrap();
        let body = b"apk thu".repeat(100);
        let v = "26.12.1001";
        let asset = Target::AndroidArm64.asset_name(v);
        std::fs::write(dir.path().join(&asset), &body).unwrap();
        let sha = Sha256::digest(&body).iter().fold(String::new(), |mut s, b| {
            use std::fmt::Write as _;
            let _ = write!(s, "{b:02x}");
            s
        });
        let pkg = UpdatePackage {
            version: v.into(),
            asset: asset.clone(),
            size: body.len() as u64,
            sha256: sha,
        };
        let d = dir.path().to_string_lossy().into_owned();
        let p = update_checked_path(d.clone(), UpdateTarget::AndroidArm64, pkg.clone()).unwrap();
        assert!(p.ends_with(&asset));
        // Tên của đích khác / tên có thành phần đường dẫn / tệp bị sửa sau khi tải ⇒ dừng.
        assert_eq!(
            update_checked_path(d.clone(), UpdateTarget::AndroidUniversal, pkg.clone())
                .unwrap_err()
                .kind,
            ApiErrorKind::UpdateMismatch
        );
        let mut trav = pkg.clone();
        trav.asset = format!("../{asset}");
        assert!(update_checked_path(d.clone(), UpdateTarget::AndroidArm64, trav).is_err());
        std::fs::write(dir.path().join(&asset), b"khac").unwrap();
        assert!(update_checked_path(d.clone(), UpdateTarget::AndroidArm64, pkg).is_err());
        update_clean(d);
    }

    #[test]
    fn huy_dat_co() {
        let c = UpdateCancel::new();
        c.cancel();
        assert!(c.0.load(Ordering::Relaxed));
    }
}
