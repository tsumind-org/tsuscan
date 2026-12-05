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
        let password = password.map(Zeroizing::new);
        let mut on = |p: Progress| {
            let _ = sink.add(event(p));
        };
        let mut opts = Options {
            cancel: Some(cancel.token.clone()),
            progress: Some(&mut on),
        };
        let manifest = self.lock().export_backup(
            &PathBuf::from(path),
            password.as_deref().map(String::as_str),
            &mut opts,
        )?;
        let _ = sink.add(BackupEvent {
            stage: BackupStage::Write,
            done: 1,
            total: 1,
            finished: true,
            files: Some(u32::try_from(manifest.entries.len()).unwrap_or(u32::MAX)),
            merge: None,
        });
        Ok(())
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
        let password = password.map(Zeroizing::new);
        let mut on = |p: Progress| {
            let _ = sink.add(event(p));
        };
        let mut opts = Options {
            cancel: Some(cancel.token.clone()),
            progress: Some(&mut on),
        };
        let r = self.lock().import_backup(
            &PathBuf::from(path),
            password.as_deref().map(String::as_str),
            &mut opts,
        )?;
        let _ = sink.add(BackupEvent {
            stage: BackupStage::Merge,
            done: 1,
            total: 1,
            finished: true,
            files: None,
            merge: Some(BackupMergeDto {
                added: r.added,
                updated: r.updated,
                kept: r.kept,
            }),
        });
        Ok(())
    }
}
