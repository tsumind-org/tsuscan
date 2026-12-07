//! Sao lưu `.tsubak` (P8, ADR-0013 mục 2.3): xuất toàn kho, xem tệp có cần mật khẩu không, nhập + gộp.
//!
//! Hàm dài chạy trên luồng nền của flutter_rust_bridge; tiến độ và kết quả cuối đi qua một luồng sự kiện
//! ([`BackupEvent`]), lỗi đi qua lỗi của luồng ([`ApiError`]). Hủy bằng [`BackupCancelHandle`] ⇒ lỗi `Cancelled`,
//! không để lại tệp dở, kho không đổi.

use std::path::PathBuf;

use flutter_rust_bridge::frb;
use tsuscan_vault::store::backup::{self, CancelToken, Options, Progress, Stage};
use zeroize::Zeroizing;

use super::error::ApiResult;
use super::library::LibraryHandle;
use crate::frb_generated::StreamSink;

/// Thẻ hủy một thao tác sao lưu (Dart tạo trước, gọi [`BackupCancelHandle::cancel`] khi người dùng bấm Hủy).
#[frb(opaque)]
pub struct BackupCancelHandle {
    token: CancelToken,
}

impl BackupCancelHandle {
    /// Thẻ mới (chưa hủy).
    #[frb(sync)]
    #[must_use]
    pub fn new() -> Self {
        Self {
            token: CancelToken::new(),
        }
    }

    /// Yêu cầu hủy: thao tác dừng ở khối kế (≤ 64 KiB) hoặc bản ghi kế; Argon2id (vài giây) không ngắt giữa chừng.
    #[frb(sync)]
    pub fn cancel(&self) {
        self.token.cancel();
    }
}

impl Default for BackupCancelHandle {
    fn default() -> Self {
        Self::new()
    }
}

/// Giai đoạn.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum BackupStage {
    /// Đọc + giải mã kho (xuất).
    Collect,
    /// Ghi tệp (xuất).
    Write,
    /// Đọc + kiểm tệp (nhập).
    Read,
    /// Gộp vào kho (nhập).
    Merge,
}

/// Kết quả gộp khi nhập.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct BackupMergeDto {
    /// Bản ghi thêm mới.
    pub added: u64,
    /// Bản ghi cập nhật (bản trong tệp mới hơn).
    pub updated: u64,
    /// Bản ghi giữ nguyên (bản trên máy mới hơn hoặc đã xóa hẳn).
    pub kept: u64,
    /// Thư mục bị đưa lên cấp gốc để phá vòng cha-con sau gộp.
    pub cycles_broken: u64,
}

/// Sự kiện của luồng sao lưu: tiến độ, rồi đúng một sự kiện cuối `finished = true`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BackupEvent {
    /// Giai đoạn.
    pub stage: BackupStage,
    /// Đã xong (byte với Write/Read, mục với Collect/Merge).
    pub done: u64,
    /// Tổng.
    pub total: u64,
    /// Sự kiện cuối.
    pub finished: bool,
    /// Số tệp trong bản sao lưu (sự kiện cuối của xuất).
    pub files: Option<u32>,
    /// Kết quả gộp (sự kiện cuối của nhập).
    pub merge: Option<BackupMergeDto>,
}

/// Thông tin đọc được trước khi hỏi mật khẩu.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct BackupInfoDto {
    /// Cần mật khẩu.
    pub encrypted: bool,
}

fn stage(s: Stage) -> BackupStage {
    match s {
        Stage::Collect => BackupStage::Collect,
        Stage::Write => BackupStage::Write,
        Stage::Read => BackupStage::Read,
        Stage::Merge => BackupStage::Merge,
    }
}

fn event(p: Progress) -> BackupEvent {
    BackupEvent {
        stage: stage(p.stage),
        done: p.done,
        total: p.total,
        finished: false,
        files: None,
        merge: None,
    }
}

/// Số ký tự tối thiểu của mật khẩu sao lưu (đếm sau NFKC).
#[frb(sync)]
#[must_use]
pub fn backup_min_password_length() -> u32 {
    backup::MIN_PASSWORD_LENGTH as u32
}

/// Đọc phần công khai của tệp `.tsubak` (có mã hóa không).
///
/// # Errors
/// `BackupCorrupt` (không phải `.tsubak`), `BackupWrongApp`, `Storage`.
pub fn backup_inspect(path: String) -> ApiResult<BackupInfoDto> {
    let info = backup::inspect(&PathBuf::from(path))?;
    Ok(BackupInfoDto {
        encrypted: info.encrypted,
    })
}

impl LibraryHandle {
    /// Xuất toàn kho ra `path` (ghi nguyên tử). `password = None` ⇒ KHÔNG mã hóa - Dart chỉ truyền `None` sau hộp xác
    /// nhận "ai có tệp sẽ đọc được giấy tờ".
    ///
    /// # Errors
    /// Qua luồng: `WeakPassword`, `Cancelled`, `BackupTooLarge`, `Storage`.
    pub fn backup_export(
        &self,
        path: String,
        password: Option<String>,
        cancel: &BackupCancelHandle,
        sink: StreamSink<BackupEvent>,
    ) -> ApiResult<()> {
        self.export_with(path, password, cancel, &mut |e| {
            let _ = sink.add(e);
        })
    }

    /// Nhập `path` và gộp vào kho (bản HLC lớn hơn thắng; đã xóa hẳn trên máy thì không hồi sinh). Lỗi ⇒ kho không đổi.
    ///
    /// # Errors
    /// Qua luồng: `WrongPassword`, `BackupCorrupt`, `BackupWrongApp`, `BackupNewerVersion`, `BackupTooLarge`,
    /// `BackupClockDrift`, `Cancelled`, `Storage`.
    pub fn backup_import(
        &self,
        path: String,
        password: Option<String>,
        cancel: &BackupCancelHandle,
        sink: StreamSink<BackupEvent>,
    ) -> ApiResult<()> {
        self.import_with(path, password, cancel, &mut |e| {
            let _ = sink.add(e);
        })
    }

    /// Thân của [`Self::backup_export`], tách khỏi `StreamSink` để test được.
    #[frb(ignore)]
    pub(crate) fn export_with(
        &self,
        path: String,
        password: Option<String>,
        cancel: &BackupCancelHandle,
        emit: &mut dyn FnMut(BackupEvent),
    ) -> ApiResult<()> {
        let password = password.map(Zeroizing::new);
        let manifest = {
            let mut on = |p: Progress| emit(event(p));
            let mut opts = Options {
                cancel: Some(cancel.token.clone()),
                progress: Some(&mut on),
            };
            self.lock().export_backup(
                &PathBuf::from(path),
                password.as_deref().map(String::as_str),
                &mut opts,
            )?
        };
        emit(BackupEvent {
            stage: BackupStage::Write,
            done: 1,
            total: 1,
            finished: true,
            files: Some(u32::try_from(manifest.entries.len()).unwrap_or(u32::MAX)),
            merge: None,
        });
        Ok(())
    }

    /// Thân của [`Self::backup_import`], tách khỏi `StreamSink` để test được.
    #[frb(ignore)]
    pub(crate) fn import_with(
        &self,
        path: String,
        password: Option<String>,
        cancel: &BackupCancelHandle,
        emit: &mut dyn FnMut(BackupEvent),
    ) -> ApiResult<()> {
        let password = password.map(Zeroizing::new);
        let r = {
            let mut on = |p: Progress| emit(event(p));
            let mut opts = Options {
                cancel: Some(cancel.token.clone()),
                progress: Some(&mut on),
            };
            self.lock().import_backup(
                &PathBuf::from(path),
                password.as_deref().map(String::as_str),
                &mut opts,
            )?
        };
        emit(BackupEvent {
            stage: BackupStage::Merge,
            done: 1,
            total: 1,
            finished: true,
            files: None,
            merge: Some(BackupMergeDto {
                added: r.added,
                updated: r.updated,
                kept: r.kept,
                cycles_broken: r.cycles_broken,
            }),
        });
        Ok(())
    }
}

#[cfg(test)]
#[allow(clippy::unwrap_used, clippy::expect_used)]
mod tests {
    use std::path::PathBuf;

    use super::*;
    use crate::api::error::{ApiError, ApiErrorKind};
    use crate::api::library::generate_db_key;
    use tsuscan_vault::VaultError;
    use tsuscan_vault::store::backup::{Fault, TsubakError};

    /// Cụm mở GIẢ chỉ dùng trong test (không phải bí mật thật).
    const PHRASE: &str = "test-only-not-real-01";

    struct Dir(PathBuf);

    impl Dir {
        fn new(name: &str) -> Self {
            let p = std::env::temp_dir().join(format!("tsuscan-ffi-bk-{name}-{}", std::process::id()));
            let _ = std::fs::remove_dir_all(&p);
            std::fs::create_dir_all(&p).unwrap();
            Self(p)
        }
        fn join(&self, s: &str) -> String {
            self.0.join(s).to_string_lossy().into_owned()
        }
    }

    impl Drop for Dir {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.0);
        }
    }

    fn library(dir: &Dir, name: &str) -> LibraryHandle {
        LibraryHandle::create(dir.join(name), generate_db_key().unwrap()).unwrap()
    }

    fn kind(r: ApiResult<()>) -> ApiErrorKind {
        r.err().map(|e| e.kind).unwrap()
    }

    #[test]
    fn xuat_roi_nhap_vao_kho_rong_co_tien_do_va_su_kien_cuoi() {
        let dir = Dir::new("roundtrip");
        let a = library(&dir, "a");
        a.create_document("Hợp đồng".to_owned(), None).unwrap();
        a.create_document("CCCD".to_owned(), None).unwrap();
        let file = dir.join("a.tsubak");

        let mut events = Vec::new();
        a.export_with(
            file.clone(),
            Some(PHRASE.to_owned()),
            &BackupCancelHandle::new(),
            &mut |e| {
                events.push(e);
            },
        )
        .unwrap();
        let last = events.last().unwrap();
        assert!(last.finished && last.files.is_some() && last.merge.is_none());
        assert!(
            events
                .iter()
                .any(|e| !e.finished && e.stage == BackupStage::Collect)
        );
        assert_eq!(events.iter().filter(|e| e.finished).count(), 1);

        assert!(backup_inspect(file.clone()).unwrap().encrypted);
        assert_eq!(backup_min_password_length(), 10);

        let b = library(&dir, "b");
        let mut events = Vec::new();
        b.import_with(
            file,
            Some(PHRASE.to_owned()),
            &BackupCancelHandle::default(),
            &mut |e| {
                events.push(e);
            },
        )
        .unwrap();
        let last = events.last().unwrap();
        assert!(last.finished && last.stage == BackupStage::Merge);
        assert!(last.merge.unwrap().added >= 2);
        assert!(events.iter().any(|e| !e.finished && e.stage == BackupStage::Read));
        assert_eq!(b.list_documents(None, false, None, 50, 0).unwrap().total, 2);
    }

    #[test]
    fn loi_co_ma_on_dinh_va_kho_khong_doi() {
        let dir = Dir::new("errors");
        let a = library(&dir, "a");
        a.create_document("Hồ sơ".to_owned(), None).unwrap();
        let file = dir.join("a.tsubak");
        let none = &mut |_: BackupEvent| {};

        // Mật khẩu quá ngắn.
        assert_eq!(
            kind(a.export_with(
                file.clone(),
                Some("ngan".to_owned()),
                &BackupCancelHandle::new(),
                none
            )),
            ApiErrorKind::WeakPassword
        );
        // Hủy trước khi chạy ⇒ Cancelled, không để lại tệp.
        let c = BackupCancelHandle::new();
        c.cancel();
        assert_eq!(
            kind(a.export_with(file.clone(), Some(PHRASE.to_owned()), &c, none)),
            ApiErrorKind::Cancelled
        );
        assert!(!std::path::Path::new(&file).exists());

        a.export_with(
            file.clone(),
            Some(PHRASE.to_owned()),
            &BackupCancelHandle::new(),
            none,
        )
        .unwrap();
        let b = library(&dir, "b");
        assert_eq!(
            kind(b.import_with(
                file.clone(),
                Some("sai-mat-khau-test-99".to_owned()),
                &BackupCancelHandle::new(),
                none
            )),
            ApiErrorKind::WrongPassword
        );
        assert_eq!(b.list_documents(None, false, None, 50, 0).unwrap().total, 0);

        // Không mã hóa (Dart chỉ cho sau hộp xác nhận) ⇒ inspect báo không cần mật khẩu.
        let plain = dir.join("plain.tsubak");
        a.export_with(plain.clone(), None, &BackupCancelHandle::new(), none)
            .unwrap();
        assert!(!backup_inspect(plain).unwrap().encrypted);

        // Không phải `.tsubak`.
        let junk = dir.join("junk.tsubak");
        std::fs::write(&junk, b"khong phai tsubak").unwrap();
        assert_eq!(
            backup_inspect(junk.clone()).err().unwrap().kind,
            ApiErrorKind::BackupCorrupt
        );
        assert_eq!(
            kind(b.import_with(junk, None, &BackupCancelHandle::new(), none)),
            ApiErrorKind::BackupCorrupt
        );
        // Không tồn tại.
        assert_eq!(
            backup_inspect(dir.join("khong-co.tsubak")).err().unwrap().kind,
            ApiErrorKind::Storage
        );
    }

    #[test]
    fn anh_xa_loi_sao_luu() {
        let k = |e: VaultError| ApiError::from(e).kind;
        let b = |f: Fault| k(VaultError::Backup(TsubakError::Backup(f)));
        assert_eq!(b(Fault::WrongApp), ApiErrorKind::BackupWrongApp);
        assert_eq!(b(Fault::UnsupportedVersion), ApiErrorKind::BackupNewerVersion);
        assert_eq!(b(Fault::TooLarge), ApiErrorKind::BackupTooLarge);
        assert_eq!(b(Fault::Destination), ApiErrorKind::Storage);
        assert_eq!(b(Fault::Corrupt), ApiErrorKind::BackupCorrupt);
        assert_eq!(k(VaultError::BackupModel("x")), ApiErrorKind::BackupCorrupt);
        assert_eq!(k(VaultError::ClockDrift), ApiErrorKind::BackupClockDrift);
        assert_eq!(k(VaultError::Format("x")), ApiErrorKind::InvalidInput);
        assert_eq!(k(VaultError::NotFound("x")), ApiErrorKind::NotFound);
        assert_eq!(k(VaultError::Random), ApiErrorKind::Internal);
        let io = ApiError::from(VaultError::Io(std::io::Error::other("/duong/dan/bi/mat")));
        assert_eq!(io.kind, ApiErrorKind::Storage);
        assert!(!io.detail.contains("/duong"));
    }
}
