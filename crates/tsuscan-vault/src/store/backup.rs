//! Sao lưu và mang dữ liệu đi bằng tệp `.tsubak` (P8, ADR-0013 mục 2.3; khuôn `LOCAL_SYNC.md` mục 9 qua crate
//! `tsubak`).
//!
//! Nội dung là định dạng MỞ, mở được bằng trình giải nén khi tắt mã hóa:
//!
//! ```text
//! data/tsuscan.json              mô hình (thư mục, tài liệu kèm thùng rác, trang, nhãn, gán nhãn, chữ ký) - đủ bia mộ + HLC
//! files/pages/<id trang>.<đuôi>  ảnh trang (định dạng gốc trong kho: jpg/png/webp/tif, lạ ⇒ bin)
//! files/ocr/<id trang>.bin       kết quả OCR đầy đủ đã tuần tự hóa
//! files/annotations/<id>.bin     lớp chú thích của trang (khuôn lớp v1, ADR-0014)
//! files/signatures/<id>.png      chữ ký lưu sẵn
//! ```
//!
//! Không chứa khóa kho, khóa CSDL, MK/DK/FK. Mọi bảng xếp theo id ⇒ cùng kho cho cùng nội dung từng byte.
//!
//! Nhập = gộp theo id + HLC trong MỘT giao dịch (cùng quy tắc đồng bộ TsuLink, ADR-0013 mục 2.4): chưa có thì thêm, đã có
//! thì giữ bản HLC lớn hơn; bia mộ cục bộ không bao giờ bị hồi sinh. Tệp mã hóa mới ghi TRƯỚC khi commit và bị xóa nếu
//! lỗi; tệp cũ chỉ xóa SAU commit ⇒ sai mật khẩu, tệp hỏng, tham chiếu hỏng, hủy giữa chừng ⇒ kho không đổi.
//!
//! Bản đầu nạp ảnh bản rõ vào RAM (không ghi bản rõ tạm ra đĩa) nên có trần [`MAX_BACKUP_PLAIN_BYTES`]; bỏ trần khi
//! `tsubak` có nguồn/đích theo hàm (phiếu XD-0014 ở tsulink).

// Bảng băm chỉ dùng nội bộ một lần nhập; tổng quát hóa theo bộ băm không có lợi.
#![allow(clippy::implicit_hasher)]

use std::collections::{BTreeSet, HashMap, HashSet};
use std::path::Path;

use rusqlite::{OptionalExtension, Transaction, params};
use serde::{Deserialize, Serialize};
use unicode_normalization::UnicodeNormalization;
use zeroize::{Zeroize, Zeroizing};

pub use tsubak::{CancelToken, Error as TsubakError, Fault, Info, MIN_PASSWORD_LENGTH};

use super::{
    MAX_ANNOTATION_BYTES, MAX_FILE_BYTES, MAX_SIGNATURE_BYTES, Vault, insert_file_row, new_id,
    remove_if_exists, search, write_file_at,
};
use crate::envelope::{self, Kind};
use crate::error::{Result, VaultError};
use crate::hlc::{Clock, Hlc, wall_now_ms};
use crate::key::Key32;
use crate::keys::{self, context};

/// Mã sản phẩm ghi trong `.tsubak` (tệp của app khác bị từ chối).
pub const APP: &str = "tsuscan";
/// Trường `format` của `data/tsuscan.json`.
pub const MODEL_FORMAT: &str = "tsuscan-backup";
/// Phiên bản mô hình JSON (cũng là `schema_version` của bản kê `.tsubak`). Đổi trường ⇒ tăng số, giữ bộ đọc cũ.
pub const MODEL_VERSION: u32 = 1;
/// Đường dẫn mô hình trong `.tsubak`.
pub const DATA_PATH: &str = "data/tsuscan.json";
/// Trần bản rõ của một lần xuất/nhập ở bản đầu (512 MiB) - xem ghi chú đầu mô-đun.
pub const MAX_BACKUP_PLAIN_BYTES: u64 = 512 * 1024 * 1024;

/// Trần số dòng mỗi bảng khi nhập (chống tệp độc làm đầy bộ nhớ/CSDL).
const MAX_ROWS: usize = 1_000_000;
/// Trần độ dài tiêu đề/tên (byte UTF-8).
const MAX_NAME_BYTES: usize = 4096;
/// Trần chữ OCR thuần của một trang.
const MAX_OCR_TEXT_BYTES: usize = 4 * 1024 * 1024;
/// Trần kết quả OCR đầy đủ của một trang.
const MAX_OCR_BLOB_BYTES: usize = 32 * 1024 * 1024;

// ---------------------------------------------------------------- mô hình

/// Thư mục.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FolderRow {
    /// Id.
    pub id: String,
    /// Thư mục cha.
    pub parent_id: Option<String>,
    /// Tên.
    pub name: String,
    /// HLC lần sửa cuối.
    pub hlc: String,
    /// Bia mộ.
    pub deleted: bool,
}

/// Tài liệu (kể cả trong thùng rác và bia mộ).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DocumentRow {
    /// Id.
    pub id: String,
    /// Thư mục chứa.
    pub folder_id: Option<String>,
    /// Tiêu đề.
    pub title: String,
    /// Lúc tạo (ms Unix).
    pub created_ms: i64,
    /// Lúc sửa (ms Unix).
    pub updated_ms: i64,
    /// Lúc bỏ vào thùng rác.
    pub trashed_ms: Option<i64>,
    /// HLC.
    pub hlc: String,
    /// Bia mộ.
    pub deleted: bool,
}

/// Trang.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PageRow {
    /// Id.
    pub id: String,
    /// Tài liệu chứa.
    pub document_id: String,
    /// Thứ tự.
    pub position: i64,
    /// Rộng (px).
    pub width: u32,
    /// Cao (px).
    pub height: u32,
    /// DPI.
    pub dpi: u32,
    /// Chữ OCR thuần.
    pub ocr_text: String,
    /// Đường dẫn ảnh trang trong `.tsubak`.
    pub image: Option<String>,
    /// Đường dẫn kết quả OCR đầy đủ.
    pub ocr: Option<String>,
    /// Đường dẫn lớp chú thích.
    pub annotations: Option<String>,
    /// HLC.
    pub hlc: String,
    /// Bia mộ.
    pub deleted: bool,
}

/// Nhãn.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct TagRow {
    /// Id.
    pub id: String,
    /// Tên.
    pub name: String,
    /// HLC.
    pub hlc: String,
    /// Bia mộ.
    pub deleted: bool,
}

/// Gán nhãn cho tài liệu.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct DocumentTagRow {
    /// Tài liệu.
    pub document_id: String,
    /// Nhãn.
    pub tag_id: String,
    /// HLC.
    pub hlc: String,
    /// Đã gỡ nhãn.
    pub deleted: bool,
}

/// Chữ ký lưu sẵn.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SignatureRow {
    /// Id.
    pub id: String,
    /// Tên.
    pub name: String,
    /// Rộng (px).
    pub width: u32,
    /// Cao (px).
    pub height: u32,
    /// Lúc tạo (ms Unix).
    pub created_ms: i64,
    /// Đường dẫn ảnh PNG.
    pub image: Option<String>,
    /// HLC.
    pub hlc: String,
    /// Bia mộ.
    pub deleted: bool,
}

/// Mô hình `data/tsuscan.json`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Model {
    /// Luôn [`MODEL_FORMAT`].
    pub format: String,
    /// Luôn [`MODEL_VERSION`].
    pub v: u32,
    /// Thư mục.
    pub folders: Vec<FolderRow>,
    /// Tài liệu.
    pub documents: Vec<DocumentRow>,
    /// Trang.
    pub pages: Vec<PageRow>,
    /// Nhãn.
    pub tags: Vec<TagRow>,
    /// Gán nhãn.
    pub document_tags: Vec<DocumentTagRow>,
    /// Chữ ký.
    pub signatures: Vec<SignatureRow>,
}

/// Đọc mô hình từ byte JSON (chưa kiểm hợp lệ - xem [`Model::validate`]).
///
/// # Errors
/// [`VaultError::BackupModel`] khi JSON hỏng hoặc có trường lạ.
pub fn parse_model(bytes: &[u8]) -> Result<Model> {
    serde_json::from_slice(bytes).map_err(|_| VaultError::BackupModel("JSON mô hình hỏng"))
}

fn bad(why: &'static str) -> VaultError {
    VaultError::BackupModel(why)
}

fn valid_id(s: &str) -> bool {
    s.len() == 32 && s.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f'))
}

fn check_id(s: &str) -> Result<()> {
    if valid_id(s) {
        Ok(())
    } else {
        Err(bad("id không hợp lệ"))
    }
}

fn check_hlc(s: &str) -> Result<Hlc> {
    Hlc::decode(s).map_err(|_| bad("HLC không hợp lệ"))
}

fn check_name(s: &str) -> Result<()> {
    if s.len() > MAX_NAME_BYTES {
        return Err(bad("tên không hợp lệ"));
    }
    Ok(())
}

/// Đuôi tệp ảnh trang theo chữ ký đầu tệp.
fn image_ext(data: &[u8]) -> &'static str {
    match data {
        [0xFF, 0xD8, 0xFF, ..] => "jpg",
        [0x89, b'P', b'N', b'G', ..] => "png",
        [b'R', b'I', b'F', b'F', _, _, _, _, b'W', b'E', b'B', b'P', ..] => "webp",
        [b'I', b'I', 0x2A, 0x00, ..] | [b'M', b'M', 0x00, 0x2A, ..] => "tif",
        _ => "bin",
    }
}

fn page_image_path(id: &str, data: &[u8]) -> String {
    format!("files/pages/{id}.{}", image_ext(data))
}

fn ocr_path(id: &str) -> String {
    format!("files/ocr/{id}.bin")
}

fn annotations_path(id: &str) -> String {
    format!("files/annotations/{id}.bin")
}

fn signature_path(id: &str) -> String {
    format!("files/signatures/{id}.png")
}

/// Kiểm một tham chiếu tệp: đúng đường dẫn quy ước, có trong `.tsubak`, chưa bị tham chiếu, không quá trần.
fn claim<'a>(
    path: Option<&'a str>,
    ok: impl Fn(&str) -> bool,
    files: &HashMap<String, usize>,
    used: &mut HashSet<&'a str>,
    max: u64,
) -> Result<()> {
    let Some(p) = path else { return Ok(()) };
    if !ok(p) {
        return Err(bad("đường dẫn tệp sai quy ước"));
    }
    let len = files.get(p).ok_or(bad("thiếu tệp được tham chiếu"))?;
    if *len as u64 > max {
        return Err(bad("tệp quá lớn"));
    }
    if !used.insert(p) {
        return Err(bad("tệp bị tham chiếu hai lần"));
    }
    Ok(())
}

fn unique<'a>(ids: impl Iterator<Item = &'a str>, n: usize) -> Result<HashSet<&'a str>> {
    let set: HashSet<&str> = ids.collect();
    if set.len() != n {
        return Err(bad("id trùng"));
    }
    Ok(set)
}

impl Model {
    /// Kiểm hợp lệ trước khi gộp: phiên bản, id/HLC đúng dạng, id không trùng, tham chiếu nội bộ đủ (bản sao lưu là
    /// toàn kho), bia mộ không mang tệp, mỗi tệp được tham chiếu đúng một lần, không thừa tệp, trần kích thước.
    /// `files` = đường dẫn → kích thước các tệp trong `.tsubak` (trừ [`DATA_PATH`]).
    ///
    /// # Errors
    /// [`VaultError::BackupModel`] nêu lý do đầu tiên gặp.
    pub fn validate(&self, files: &HashMap<String, usize>) -> Result<()> {
        if self.format != MODEL_FORMAT || self.v != MODEL_VERSION {
            return Err(bad("phiên bản mô hình không hỗ trợ"));
        }
        let counts = [
            self.folders.len(),
            self.documents.len(),
            self.pages.len(),
            self.tags.len(),
            self.document_tags.len(),
            self.signatures.len(),
        ];
        if counts.iter().any(|&n| n > MAX_ROWS) {
            return Err(bad("quá nhiều bản ghi"));
        }
        let folders = unique(self.folders.iter().map(|f| f.id.as_str()), self.folders.len())?;
        let docs = unique(self.documents.iter().map(|d| d.id.as_str()), self.documents.len())?;
        let tags = unique(self.tags.iter().map(|t| t.id.as_str()), self.tags.len())?;
        unique(self.pages.iter().map(|p| p.id.as_str()), self.pages.len())?;
        unique(
            self.signatures.iter().map(|s| s.id.as_str()),
            self.signatures.len(),
        )?;
        let pairs: HashSet<(&str, &str)> = self
            .document_tags
            .iter()
            .map(|t| (t.document_id.as_str(), t.tag_id.as_str()))
            .collect();
        if pairs.len() != self.document_tags.len() {
            return Err(bad("gán nhãn trùng"));
        }
        for f in &self.folders {
            check_id(&f.id)?;
            check_hlc(&f.hlc)?;
            check_name(&f.name)?;
            if f.parent_id
                .as_deref()
                .is_some_and(|p| !folders.contains(p) || p == f.id)
            {
                return Err(bad("thư mục cha không có"));
            }
        }
        for t in &self.tags {
            check_id(&t.id)?;
            check_hlc(&t.hlc)?;
            check_name(&t.name)?;
        }
        for d in &self.documents {
            check_id(&d.id)?;
            check_hlc(&d.hlc)?;
            check_name(&d.title)?;
            if d.folder_id.as_deref().is_some_and(|f| !folders.contains(f)) {
                return Err(bad("thư mục của tài liệu không có"));
            }
        }
        for t in &self.document_tags {
            check_hlc(&t.hlc)?;
            if !docs.contains(t.document_id.as_str()) || !tags.contains(t.tag_id.as_str()) {
                return Err(bad("gán nhãn tham chiếu hỏng"));
            }
        }
        self.validate_files(&docs, files)
    }

    fn validate_files(&self, docs: &HashSet<&str>, files: &HashMap<String, usize>) -> Result<()> {
        let mut used: HashSet<&str> = HashSet::new();
        for p in &self.pages {
            check_id(&p.id)?;
            check_hlc(&p.hlc)?;
            if !docs.contains(p.document_id.as_str()) {
                return Err(bad("tài liệu của trang không có"));
            }
            if p.position < 0 || p.ocr_text.len() > MAX_OCR_TEXT_BYTES {
                return Err(bad("trang không hợp lệ"));
            }
            if p.deleted && (p.image.is_some() || p.ocr.is_some() || p.annotations.is_some()) {
                return Err(bad("bia mộ mang tệp"));
            }
            let prefix = format!("files/pages/{}.", p.id);
            let img_ok = |s: &str| {
                s.strip_prefix(&prefix)
                    .is_some_and(|e| matches!(e, "jpg" | "png" | "webp" | "tif" | "bin"))
            };
            claim(p.image.as_deref(), img_ok, files, &mut used, MAX_FILE_BYTES)?;
            let ocr = ocr_path(&p.id);
            claim(
                p.ocr.as_deref(),
                |s| s == ocr,
                files,
                &mut used,
                MAX_OCR_BLOB_BYTES as u64,
            )?;
            let ann = annotations_path(&p.id);
            claim(
                p.annotations.as_deref(),
                |s| s == ann,
                files,
                &mut used,
                MAX_ANNOTATION_BYTES as u64,
            )?;
        }
        for s in &self.signatures {
            check_id(&s.id)?;
            check_hlc(&s.hlc)?;
            check_name(&s.name)?;
            if s.deleted == s.image.is_some() {
                return Err(bad("chữ ký không hợp lệ"));
            }
            if !s.deleted && (s.width == 0 || s.height == 0 || s.name.trim().is_empty()) {
                return Err(bad("chữ ký không hợp lệ"));
            }
            let sig = signature_path(&s.id);
            claim(
                s.image.as_deref(),
                |x| x == sig,
                files,
                &mut used,
                MAX_SIGNATURE_BYTES as u64,
            )?;
        }
        if used.len() != files.len() {
            return Err(bad("thừa tệp không được tham chiếu"));
        }
        Ok(())
    }

    /// HLC lớn nhất trong mô hình (`None` khi rỗng).
    fn max_hlc(&self) -> Result<Option<Hlc>> {
        let all = self
            .folders
            .iter()
            .map(|r| &r.hlc)
            .chain(self.documents.iter().map(|r| &r.hlc))
            .chain(self.pages.iter().map(|r| &r.hlc))
            .chain(self.tags.iter().map(|r| &r.hlc))
            .chain(self.document_tags.iter().map(|r| &r.hlc))
            .chain(self.signatures.iter().map(|r| &r.hlc));
        let mut max = None;
        for h in all {
            let h = check_hlc(h)?;
            if max.is_none_or(|m| h > m) {
                max = Some(h);
            }
        }
        Ok(max)
    }

    fn row_count(&self) -> u64 {
        (self.folders.len()
            + self.documents.len()
            + self.pages.len()
            + self.tags.len()
            + self.document_tags.len()
            + self.signatures.len()) as u64
    }
}

// ---------------------------------------------------------------- điều khiển

/// Giai đoạn của một thao tác sao lưu.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Stage {
    /// Đọc + giải mã kho (xuất).
    Collect,
    /// Ghi tệp `.tsubak` (xuất).
    Write,
    /// Đọc + kiểm tệp `.tsubak` (nhập).
    Read,
    /// Gộp vào kho (nhập).
    Merge,
}

/// Tiến độ: `done` / `total` trong giai đoạn `stage` (byte với Write/Read, mục với Collect/Merge).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Progress {
    /// Giai đoạn.
    pub stage: Stage,
    /// Đã xong.
    pub done: u64,
    /// Tổng.
    pub total: u64,
}

/// Thẻ hủy + hàm nhận tiến độ (gọi trên luồng đang chạy thao tác).
#[derive(Default)]
pub struct Options<'a> {
    /// Hủy ⇒ [`tsubak::Error::Cancelled`], không để lại tệp dở, kho không đổi.
    pub cancel: Option<CancelToken>,
    /// Nhận tiến độ.
    pub progress: Option<&'a mut dyn FnMut(Progress)>,
}

impl std::fmt::Debug for Options<'_> {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Options")
            .field("cancel", &self.cancel)
            .field("progress", &self.progress.is_some())
            .finish()
    }
}

impl Options<'_> {
    fn report(&mut self, stage: Stage, done: u64, total: u64) {
        if let Some(f) = self.progress.as_mut() {
            f(Progress { stage, done, total });
        }
    }

    fn check(&self) -> Result<()> {
        if self.cancel.as_ref().is_some_and(CancelToken::is_cancelled) {
            return Err(VaultError::Backup(tsubak::Error::Cancelled));
        }
        Ok(())
    }

    /// Chạy `f` với `tsubak::Control` chuyển tiến độ sang giai đoạn `stage`.
    fn with_control<T>(&mut self, stage: Stage, f: impl FnOnce(&mut tsubak::Control<'_>) -> T) -> T {
        let cancel = self.cancel.clone();
        let progress = self.progress.as_mut().map(|p| {
            Box::new(move |x: tsubak::Progress| {
                p(Progress {
                    stage,
                    done: x.done,
                    total: x.total,
                });
            }) as Box<dyn FnMut(tsubak::Progress) + '_>
        });
        let mut ctl = tsubak::Control { cancel, progress };
        f(&mut ctl)
    }
}

/// Kết quả gộp: số bản ghi thêm mới, cập nhật (bản nhập thắng), giữ nguyên (bản cục bộ thắng hoặc bia mộ cục bộ).
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct MergeReport {
    /// Thêm mới.
    pub added: u64,
    /// Cập nhật.
    pub updated: u64,
    /// Giữ nguyên.
    pub kept: u64,
}

/// Đọc phần công khai của `.tsubak` (có mã hóa không) để biết có cần hỏi mật khẩu.
///
/// # Errors
/// [`VaultError::Backup`]: không phải `.tsubak`, của app khác ([`Fault::WrongApp`]), lỗi đọc tệp.
pub fn inspect(path: &Path) -> Result<Info> {
    let info = tsubak::inspect_file(path)?;
    if info.app != APP {
        return Err(VaultError::Backup(tsubak::Error::Backup(Fault::WrongApp)));
    }
    Ok(info)
}

// ---------------------------------------------------------------- xuất

type Files = Vec<(String, Zeroizing<Vec<u8>>)>;

impl Vault {
    /// Xuất toàn kho ra `.tsubak` tại `out` (ghi nguyên tử). `password = None` ⇒ không mã hóa (chỉ khi người dùng đã
    /// xác nhận tắt). Trả bản kê (đường dẫn, kích thước, SHA-256 từng tệp).
    ///
    /// # Errors
    /// [`VaultError::Backup`] (mật khẩu yếu, hủy, lỗi ghi; [`Fault::TooLarge`] khi vượt [`MAX_BACKUP_PLAIN_BYTES`]);
    /// lỗi giải mã/CSDL của kho.
    pub fn export_backup(
        &self,
        out: &Path,
        password: Option<&str>,
        opts: &mut Options<'_>,
    ) -> Result<tsubak::Manifest> {
        // Kiểm mật khẩu trước khi giải mã cả kho (cùng quy tắc `tsubak`: đếm ký tự sau NFKC).
        if password.is_some_and(|pw| pw.nfkc().count() < MIN_PASSWORD_LENGTH) {
            return Err(VaultError::Backup(tsubak::Error::WeakPassword));
        }
        if self.backup_plain_bytes()? > MAX_BACKUP_PLAIN_BYTES {
            return Err(VaultError::Backup(tsubak::Error::Backup(Fault::TooLarge)));
        }
        let (model, files) = self.backup_snapshot(opts)?;
        let json = serde_json::to_vec_pretty(&model).map_err(|_| bad("không tuần tự hóa được mô hình"))?;
        let mut sources: Vec<(String, tsubak::Source)> = Vec::with_capacity(files.len() + 1);
        sources.push((DATA_PATH.to_owned(), tsubak::Source::Bytes(json)));
        for (p, mut d) in files {
            // Chuyển bộ đệm (không sao chép) ⇒ đỉnh RAM không gấp đôi; bản trong `sources` được xóa sau khi ghi.
            sources.push((p, tsubak::Source::Bytes(std::mem::take(&mut *d))));
        }
        let now = wall_now_ms() / 1000;
        let res = opts.with_control(Stage::Write, |ctl| {
            tsubak::write_file_with(out, APP, MODEL_VERSION, &sources, password, now, ctl)
        });
        for (_, s) in &mut sources {
            if let tsubak::Source::Bytes(b) = s {
                b.zeroize();
            }
        }
        Ok(res?)
    }

    /// Tổng bản rõ sẽ nạp vào RAM khi xuất (ảnh trang, chữ ký, OCR, chú thích của bản ghi còn sống).
    fn backup_plain_bytes(&self) -> Result<u64> {
        let n: i64 = self.conn.query_row(
            "SELECT
               (SELECT COALESCE(SUM(f.plain_len), 0) FROM pages p JOIN files f ON f.id = p.file_id WHERE p.deleted = 0)
             + (SELECT COALESCE(SUM(plain_len), 0) FROM signatures WHERE deleted = 0)
             + (SELECT COALESCE(SUM(LENGTH(ocr_blob)), 0) + COALESCE(SUM(LENGTH(annotations)), 0) FROM pages WHERE deleted = 0)",
            [],
            |r| r.get(0),
        )?;
        Ok(u64::try_from(n).unwrap_or(0))
    }

    /// Đọc toàn kho thành mô hình + tệp bản rõ (xếp theo đường dẫn).
    ///
    /// # Errors
    /// [`VaultError::Decrypt`] khi tệp trong kho bị sửa; hủy; lỗi CSDL/vào ra.
    pub fn backup_snapshot(&self, opts: &mut Options<'_>) -> Result<(Model, Files)> {
        let mut model = Model {
            format: MODEL_FORMAT.to_owned(),
            v: MODEL_VERSION,
            folders: self.rows_folders()?,
            documents: self.rows_documents()?,
            pages: Vec::new(),
            tags: self.rows_tags()?,
            document_tags: self.rows_document_tags()?,
            signatures: Vec::new(),
        };
        let mut files: Files = Vec::new();
        model.pages = self.rows_pages(&mut files, opts)?;
        model.signatures = self.rows_signatures(&mut files, opts)?;
        files.sort_by(|a, b| a.0.cmp(&b.0));
        Ok((model, files))
    }

    fn rows_folders(&self) -> Result<Vec<FolderRow>> {
        let mut st = self
            .conn
            .prepare("SELECT id, parent_id, name, hlc, deleted FROM folders ORDER BY id")?;
        let rows = st.query_map([], |r| {
            Ok(FolderRow {
                id: r.get(0)?,
                parent_id: r.get(1)?,
                name: r.get(2)?,
                hlc: r.get(3)?,
                deleted: r.get(4)?,
            })
        })?;
        Ok(rows.collect::<std::result::Result<_, _>>()?)
    }

    fn rows_documents(&self) -> Result<Vec<DocumentRow>> {
        let mut st = self.conn.prepare(
            "SELECT id, folder_id, title, created_ms, updated_ms, trashed_ms, hlc, deleted FROM documents ORDER BY id",
        )?;
        let rows = st.query_map([], |r| {
            Ok(DocumentRow {
                id: r.get(0)?,
                folder_id: r.get(1)?,
                title: r.get(2)?,
                created_ms: r.get(3)?,
                updated_ms: r.get(4)?,
                trashed_ms: r.get(5)?,
                hlc: r.get(6)?,
                deleted: r.get(7)?,
            })
        })?;
        Ok(rows.collect::<std::result::Result<_, _>>()?)
    }

    fn rows_tags(&self) -> Result<Vec<TagRow>> {
        let mut st = self
            .conn
            .prepare("SELECT id, name, hlc, deleted FROM tags ORDER BY id")?;
        let rows = st.query_map([], |r| {
            Ok(TagRow {
                id: r.get(0)?,
                name: r.get(1)?,
                hlc: r.get(2)?,
                deleted: r.get(3)?,
            })
        })?;
        Ok(rows.collect::<std::result::Result<_, _>>()?)
    }

    fn rows_document_tags(&self) -> Result<Vec<DocumentTagRow>> {
        let mut st = self.conn.prepare(
            "SELECT document_id, tag_id, hlc, deleted FROM document_tags ORDER BY document_id, tag_id",
        )?;
        let rows = st.query_map([], |r| {
            Ok(DocumentTagRow {
                document_id: r.get(0)?,
                tag_id: r.get(1)?,
                hlc: r.get(2)?,
                deleted: r.get(3)?,
            })
        })?;
        Ok(rows.collect::<std::result::Result<_, _>>()?)
    }

    fn rows_pages(&self, files: &mut Files, opts: &mut Options<'_>) -> Result<Vec<PageRow>> {
        type Raw = (PageRow, Option<String>, Option<Vec<u8>>, Option<Vec<u8>>);
        let raw: Vec<Raw> = {
            let mut st = self.conn.prepare(
                "SELECT id, document_id, position, width, height, dpi, ocr_text, hlc, deleted, file_id, ocr_blob,
                        annotations
                 FROM pages ORDER BY id",
            )?;
            st.query_map([], |r| {
                let row = PageRow {
                    id: r.get(0)?,
                    document_id: r.get(1)?,
                    position: r.get(2)?,
                    width: r.get(3)?,
                    height: r.get(4)?,
                    dpi: r.get(5)?,
                    ocr_text: r.get(6)?,
                    image: None,
                    ocr: None,
                    annotations: None,
                    hlc: r.get(7)?,
                    deleted: r.get(8)?,
                };
                Ok((row, r.get(9)?, r.get(10)?, r.get(11)?))
            })?
            .collect::<std::result::Result<_, _>>()?
        };
        let total = raw.len() as u64;
        let mut dks: HashMap<String, Key32> = HashMap::new();
        let mut out = Vec::with_capacity(raw.len());
        for (i, (mut row, file_id, ocr_blob, sealed)) in raw.into_iter().enumerate() {
            opts.check()?;
            opts.report(Stage::Collect, i as u64, total);
            if !row.deleted {
                if !dks.contains_key(&row.document_id) {
                    let dk = self.document_key(&row.document_id)?;
                    dks.insert(row.document_id.clone(), dk);
                }
                let dk = dks
                    .get(&row.document_id)
                    .ok_or(VaultError::NotFound("tài liệu"))?;
                if let Some(f) = file_id {
                    let img = self.read_file(dk, &f)?;
                    let p = page_image_path(&row.id, &img);
                    row.image = Some(p.clone());
                    files.push((p, img));
                }
                if let Some(b) = ocr_blob {
                    let p = ocr_path(&row.id);
                    row.ocr = Some(p.clone());
                    files.push((p, Zeroizing::new(b)));
                }
                if let Some(s) = sealed {
                    let plain =
                        envelope::open(dk, Kind::Record, context::annotations(&row.id).as_bytes(), &s)?;
                    let p = annotations_path(&row.id);
                    row.annotations = Some(p.clone());
                    files.push((p, plain));
                }
            }
            out.push(row);
        }
        opts.report(Stage::Collect, total, total);
        Ok(out)
    }

    fn rows_signatures(&self, files: &mut Files, opts: &mut Options<'_>) -> Result<Vec<SignatureRow>> {
        type Raw = (SignatureRow, Option<Vec<u8>>, i64);
        let raw: Vec<Raw> = {
            let mut st = self.conn.prepare(
                "SELECT id, name, width, height, created_ms, hlc, deleted, wrapped_fk, plain_len
                 FROM signatures ORDER BY id",
            )?;
            st.query_map([], |r| {
                let row = SignatureRow {
                    id: r.get(0)?,
                    name: r.get(1)?,
                    width: r.get(2)?,
                    height: r.get(3)?,
                    created_ms: r.get(4)?,
                    image: None,
                    hlc: r.get(5)?,
                    deleted: r.get(6)?,
                };
                Ok((row, r.get(7)?, r.get(8)?))
            })?
            .collect::<std::result::Result<_, _>>()?
        };
        let mut out = Vec::with_capacity(raw.len());
        for (mut row, wrapped, plain_len) in raw {
            opts.check()?;
            if let (false, Some(w)) = (row.deleted, wrapped) {
                let png = self.read_file_ctx(&self.mk, &row.id, &w, plain_len, context::signature)?;
                let p = signature_path(&row.id);
                row.image = Some(p.clone());
                files.push((p, png));
            }
            out.push(row);
        }
        Ok(out)
    }
}

// ---------------------------------------------------------------- nhập

/// So hai HLC dạng chuỗi: bản nhập `remote` thắng khi lớn hơn bản cục bộ `local`.
fn wins(remote: &str, local: &str) -> Result<bool> {
    let l = Hlc::decode(local).map_err(|_| VaultError::Format("HLC trong kho hỏng"))?;
    Ok(check_hlc(remote)? > l)
}

/// Trạng thái một lần gộp: tệp mới (xóa nếu lỗi), tệp cũ (xóa sau commit), tài liệu cần đánh lại thứ tự + chỉ mục.
struct Merge<'m> {
    root: &'m Path,
    mk: &'m Key32,
    files: &'m HashMap<String, Zeroizing<Vec<u8>>>,
    new_files: Vec<String>,
    old_files: Vec<String>,
    touched: BTreeSet<String>,
    dks: HashMap<String, Key32>,
    report: MergeReport,
    done: u64,
    total: u64,
}

impl<'m> Merge<'m> {
    fn file(&self, path: Option<&str>) -> Result<Option<&'m [u8]>> {
        let files: &'m HashMap<String, Zeroizing<Vec<u8>>> = self.files;
        match path {
            None => Ok(None),
            Some(p) => Ok(Some(
                files.get(p).ok_or(bad("thiếu tệp được tham chiếu"))?.as_slice(),
            )),
        }
    }

    fn step(&mut self, opts: &mut Options<'_>) -> Result<()> {
        opts.check()?;
        self.done += 1;
        if self.done.is_multiple_of(64) || self.done == self.total {
            opts.report(Stage::Merge, self.done, self.total);
        }
        Ok(())
    }

    /// DK của tài liệu còn sống trong giao dịch (`None` khi tài liệu là bia mộ).
    fn dk(&mut self, tx: &Transaction<'_>, doc: &str) -> Result<Option<Key32>> {
        if let Some(k) = self.dks.get(doc) {
            return Ok(Some(k.clone()));
        }
        let wrapped: Option<Vec<u8>> = tx
            .query_row(
                "SELECT wrapped_dk FROM documents WHERE id = ?1 AND deleted = 0",
                [doc],
                |r| r.get(0),
            )
            .optional()?;
        let Some(w) = wrapped else { return Ok(None) };
        let k = keys::unwrap(self.mk, &context::document(doc), &w)?;
        self.dks.insert(doc.to_owned(), k.clone());
        Ok(Some(k))
    }

    fn folders(&mut self, tx: &Transaction<'_>, rows: &[FolderRow], opts: &mut Options<'_>) -> Result<()> {
        for r in rows {
            self.step(opts)?;
            let local: Option<(String, bool)> = tx
                .query_row("SELECT hlc, deleted FROM folders WHERE id = ?1", [&r.id], |x| {
                    Ok((x.get(0)?, x.get(1)?))
                })
                .optional()?;
            match local {
                None => {
                    tx.execute(
                        "INSERT INTO folders(id, parent_id, name, hlc, deleted) VALUES (?1, ?2, ?3, ?4, ?5)",
                        params![r.id, r.parent_id, r.name, r.hlc, r.deleted],
                    )?;
                    self.report.added += 1;
                }
                Some((lh, false)) if wins(&r.hlc, &lh)? => {
                    tx.execute(
                        "UPDATE folders SET parent_id = ?2, name = ?3, hlc = ?4, deleted = ?5 WHERE id = ?1",
                        params![r.id, r.parent_id, r.name, r.hlc, r.deleted],
                    )?;
                    self.report.updated += 1;
                }
                Some(_) => self.report.kept += 1,
            }
        }
        Ok(())
    }

    fn tags(&mut self, tx: &Transaction<'_>, rows: &[TagRow], opts: &mut Options<'_>) -> Result<()> {
        for r in rows {
            self.step(opts)?;
            let local: Option<(String, bool)> = tx
                .query_row("SELECT hlc, deleted FROM tags WHERE id = ?1", [&r.id], |x| {
                    Ok((x.get(0)?, x.get(1)?))
                })
                .optional()?;
            match local {
                None => {
                    tx.execute(
                        "INSERT INTO tags(id, name, hlc, deleted) VALUES (?1, ?2, ?3, ?4)",
                        params![r.id, r.name, r.hlc, r.deleted],
                    )?;
                    self.report.added += 1;
                }
                Some((lh, false)) if wins(&r.hlc, &lh)? => {
                    tx.execute(
                        "UPDATE tags SET name = ?2, hlc = ?3, deleted = ?4 WHERE id = ?1",
                        params![r.id, r.name, r.hlc, r.deleted],
                    )?;
                    self.report.updated += 1;
                }
                Some(_) => self.report.kept += 1,
            }
        }
        Ok(())
    }

    fn documents(
        &mut self,
        tx: &Transaction<'_>,
        rows: &[DocumentRow],
        opts: &mut Options<'_>,
    ) -> Result<()> {
        for r in rows {
            self.step(opts)?;
            let local: Option<(String, bool)> = tx
                .query_row("SELECT hlc, deleted FROM documents WHERE id = ?1", [&r.id], |x| {
                    Ok((x.get(0)?, x.get(1)?))
                })
                .optional()?;
            match local {
                None => {
                    let dk = Key32::random()?;
                    let wrapped = keys::wrap(self.mk, &context::document(&r.id), &dk)?;
                    tx.execute(
                        "INSERT INTO documents(id, folder_id, title, created_ms, updated_ms, trashed_ms, wrapped_dk,
                                               hlc, deleted)
                         VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)",
                        params![
                            r.id, r.folder_id, r.title, r.created_ms, r.updated_ms, r.trashed_ms, wrapped, r.hlc,
                            r.deleted
                        ],
                    )?;
                    self.touched.insert(r.id.clone());
                    self.report.added += 1;
                }
                Some((lh, false)) if wins(&r.hlc, &lh)? => {
                    tx.execute(
                        "UPDATE documents SET folder_id = ?2, title = ?3, created_ms = ?4, updated_ms = ?5,
                                              trashed_ms = ?6, hlc = ?7, deleted = ?8
                         WHERE id = ?1",
                        params![
                            r.id,
                            r.folder_id,
                            r.title,
                            r.created_ms,
                            r.updated_ms,
                            r.trashed_ms,
                            r.hlc,
                            r.deleted
                        ],
                    )?;
                    if r.deleted {
                        self.bury_document(tx, &r.id, &r.hlc)?;
                    }
                    self.touched.insert(r.id.clone());
                    self.report.updated += 1;
                }
                Some(_) => self.report.kept += 1,
            }
        }
        Ok(())
    }

    /// Bia mộ tài liệu thắng: như `Vault::delete_document` (trang thành bia mộ, tệp xóa sau commit, gỡ nhãn).
    fn bury_document(&mut self, tx: &Transaction<'_>, id: &str, hlc: &str) -> Result<()> {
        {
            let mut st = tx.prepare("SELECT id FROM files WHERE document_id = ?1")?;
            let ids = st.query_map([id], |r| r.get::<_, String>(0))?;
            for f in ids {
                self.old_files.push(f?);
            }
        }
        tx.execute(
            "UPDATE pages SET deleted = 1, file_id = NULL, ocr_text = '', ocr_blob = NULL, annotations = NULL, hlc = ?2
             WHERE document_id = ?1 AND deleted = 0",
            params![id, hlc],
        )?;
        tx.execute("DELETE FROM files WHERE document_id = ?1", [id])?;
        tx.execute(
            "UPDATE document_tags SET deleted = 1, hlc = ?2 WHERE document_id = ?1 AND deleted = 0",
            params![id, hlc],
        )?;
        tx.execute("UPDATE documents SET title = '' WHERE id = ?1", [id])?;
        self.dks.remove(id);
        Ok(())
    }

    /// Ghi ảnh + niêm phong chú thích của trang bằng DK tài liệu đích. Trả (id tệp, chú thích đã niêm phong).
    fn page_blobs(
        &mut self,
        tx: &Transaction<'_>,
        r: &PageRow,
        dk: &Key32,
    ) -> Result<(Option<String>, Option<Vec<u8>>)> {
        let file_id = match self.file(r.image.as_deref())? {
            Some(img) => {
                let id = new_id()?;
                let wrapped = write_file_at(self.root, dk, &id, img, context::file)?;
                self.new_files.push(id.clone());
                insert_file_row(tx, &id, &r.document_id, &wrapped, img.len())?;
                Some(id)
            }
            None => None,
        };
        let sealed = match self.file(r.annotations.as_deref())? {
            Some(a) if !a.is_empty() => Some(envelope::seal(
                dk,
                Kind::Record,
                context::annotations(&r.id).as_bytes(),
                a,
            )?),
            _ => None,
        };
        Ok((file_id, sealed))
    }

    fn pages(&mut self, tx: &Transaction<'_>, rows: &[PageRow], opts: &mut Options<'_>) -> Result<()> {
        for r in rows {
            self.step(opts)?;
            let local: Option<(String, Option<String>, String, bool)> = tx
                .query_row(
                    "SELECT document_id, file_id, hlc, deleted FROM pages WHERE id = ?1",
                    [&r.id],
                    |x| Ok((x.get(0)?, x.get(1)?, x.get(2)?, x.get(3)?)),
                )
                .optional()?;
            let old = match local {
                Some((_, _, _, true)) => {
                    self.report.kept += 1;
                    continue;
                }
                Some((doc, file, lh, false)) => {
                    if !wins(&r.hlc, &lh)? {
                        self.report.kept += 1;
                        continue;
                    }
                    Some((doc, file))
                }
                None => None,
            };
            let dk = if r.deleted {
                None
            } else {
                self.dk(tx, &r.document_id)?
            };
            let (file_id, sealed, ocr) = match &dk {
                Some(k) => {
                    let (f, s) = self.page_blobs(tx, r, k)?;
                    (f, s, self.file(r.ocr.as_deref())?.map(<[u8]>::to_vec))
                }
                None => (None, None, None),
            };
            let live = dk.is_some();
            let text = if live { r.ocr_text.as_str() } else { "" };
            tx.execute(
                "INSERT INTO pages(id, document_id, position, file_id, width, height, dpi, ocr_text, ocr_blob,
                                   annotations, hlc, deleted)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12)
                 ON CONFLICT(id) DO UPDATE SET document_id = excluded.document_id, position = excluded.position,
                    file_id = excluded.file_id, width = excluded.width, height = excluded.height, dpi = excluded.dpi,
                    ocr_text = excluded.ocr_text, ocr_blob = excluded.ocr_blob, annotations = excluded.annotations,
                    hlc = excluded.hlc, deleted = excluded.deleted",
                params![
                    r.id, r.document_id, r.position, file_id, r.width, r.height, r.dpi, text, ocr, sealed, r.hlc, !live
                ],
            )?;
            self.touched.insert(r.document_id.clone());
            if let Some((doc, file)) = old {
                if let Some(f) = file {
                    tx.execute("DELETE FROM files WHERE id = ?1", [&f])?;
                    self.old_files.push(f);
                }
                self.touched.insert(doc);
                self.report.updated += 1;
            } else {
                self.report.added += 1;
            }
        }
        Ok(())
    }

    fn document_tags(
        &mut self,
        tx: &Transaction<'_>,
        rows: &[DocumentTagRow],
        opts: &mut Options<'_>,
    ) -> Result<()> {
        for r in rows {
            self.step(opts)?;
            let local: Option<String> = tx
                .query_row(
                    "SELECT hlc FROM document_tags WHERE document_id = ?1 AND tag_id = ?2",
                    [&r.document_id, &r.tag_id],
                    |x| x.get(0),
                )
                .optional()?;
            if let Some(lh) = &local
                && !wins(&r.hlc, lh)?
            {
                self.report.kept += 1;
                continue;
            }
            // Gán nhãn bật/tắt được (không phải bia mộ cứng), nhưng không gắn vào tài liệu/nhãn đã xóa.
            let alive: bool = tx.query_row(
                "SELECT EXISTS(SELECT 1 FROM documents WHERE id = ?1 AND deleted = 0)
                    AND EXISTS(SELECT 1 FROM tags WHERE id = ?2 AND deleted = 0)",
                [&r.document_id, &r.tag_id],
                |x| x.get(0),
            )?;
            tx.execute(
                "INSERT INTO document_tags(document_id, tag_id, hlc, deleted) VALUES (?1, ?2, ?3, ?4)
                 ON CONFLICT(document_id, tag_id) DO UPDATE SET hlc = excluded.hlc, deleted = excluded.deleted",
                params![r.document_id, r.tag_id, r.hlc, r.deleted || !alive],
            )?;
            self.touched.insert(r.document_id.clone());
            if local.is_some() {
                self.report.updated += 1;
            } else {
                self.report.added += 1;
            }
        }
        Ok(())
    }

    fn signatures(
        &mut self,
        tx: &Transaction<'_>,
        rows: &[SignatureRow],
        opts: &mut Options<'_>,
    ) -> Result<()> {
        for r in rows {
            self.step(opts)?;
            let local: Option<(String, bool)> = tx
                .query_row(
                    "SELECT hlc, deleted FROM signatures WHERE id = ?1",
                    [&r.id],
                    |x| Ok((x.get(0)?, x.get(1)?)),
                )
                .optional()?;
            match local {
                None => {
                    let (wrapped, len) = match self.file(r.image.as_deref())? {
                        Some(png) if !r.deleted => {
                            let w = write_file_at(self.root, self.mk, &r.id, png, context::signature)?;
                            self.new_files.push(r.id.clone());
                            (Some(w), png.len() as i64)
                        }
                        _ => (None, 0),
                    };
                    tx.execute(
                        "INSERT INTO signatures(id, name, width, height, wrapped_fk, plain_len, created_ms, hlc,
                                                deleted)
                         VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)",
                        params![r.id, r.name, r.width, r.height, wrapped, len, r.created_ms, r.hlc, r.deleted],
                    )?;
                    self.report.added += 1;
                }
                Some((lh, false)) if wins(&r.hlc, &lh)? => {
                    // Ảnh chữ ký bất biến sau khi lưu: chỉ tên/kích thước/bia mộ đổi.
                    if r.deleted {
                        tx.execute(
                            "UPDATE signatures SET deleted = 1, name = '', wrapped_fk = NULL, hlc = ?2 WHERE id = ?1",
                            params![r.id, r.hlc],
                        )?;
                        self.old_files.push(r.id.clone());
                    } else {
                        tx.execute(
                            "UPDATE signatures SET name = ?2, width = ?3, height = ?4, created_ms = ?5, hlc = ?6
                             WHERE id = ?1",
                            params![r.id, r.name, r.width, r.height, r.created_ms, r.hlc],
                        )?;
                    }
                    self.report.updated += 1;
                }
                Some(_) => self.report.kept += 1,
            }
        }
        Ok(())
    }

    /// Phá chu trình thư mục sinh ra khi gộp LWW từng dòng (máy A chuyển X vào Y, máy B chuyển Y vào X - cả hai hợp lệ
    /// riêng lẻ). Mỗi vòng: thư mục có HLC lớn nhất (lần chuyển muộn nhất) lên gốc với HLC MỚI để thiết bị khác nhận cùng
    /// kết quả. Duyệt tô màu O(n), kiểm hủy định kỳ. Trả dấu HLC mới nhất đã cấp (nếu có vòng).
    fn break_folder_cycles(
        tx: &Transaction<'_>,
        clock: &mut Clock,
        opts: &mut Options<'_>,
    ) -> Result<Option<Hlc>> {
        let rows: Vec<(String, Option<String>, String)> = {
            let mut st =
                tx.prepare("SELECT id, parent_id, hlc FROM folders WHERE deleted = 0 ORDER BY id")?;
            st.query_map([], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)))?
                .collect::<std::result::Result<_, _>>()?
        };
        let index: HashMap<&str, usize> = rows.iter().enumerate().map(|(i, r)| (r.0.as_str(), i)).collect();
        let parent: Vec<Option<usize>> = rows
            .iter()
            .map(|r| r.1.as_deref().and_then(|p| index.get(p).copied()))
            .collect();
        // 0 = chưa thăm, 1 = trên đường đang đi, 2 = xong.
        let mut color = vec![0u8; rows.len()];
        let mut broken: Vec<usize> = Vec::new();
        let mut path: Vec<usize> = Vec::new();
        let mut visited = 0usize;
        for start in 0..rows.len() {
            path.clear();
            let mut cur = Some(start);
            while let Some(i) = cur {
                match color[i] {
                    2 => break,
                    1 => {
                        let from = path.iter().position(|&x| x == i).unwrap_or(0);
                        let loser = path[from..]
                            .iter()
                            .copied()
                            .max_by(|&a, &b| {
                                rows[a].2.cmp(&rows[b].2).then_with(|| rows[a].0.cmp(&rows[b].0))
                            })
                            .unwrap_or(i);
                        broken.push(loser);
                        break;
                    }
                    _ => {
                        color[i] = 1;
                        path.push(i);
                        visited += 1;
                        if visited.is_multiple_of(4096) {
                            opts.check()?;
                        }
                        cur = parent[i];
                    }
                }
            }
            for &i in &path {
                color[i] = 2;
            }
        }
        let mut last = None;
        for &i in &broken {
            let h = clock.tick(wall_now_ms())?;
            tx.execute(
                "UPDATE folders SET parent_id = NULL, hlc = ?2 WHERE id = ?1",
                params![rows[i].0, h.encode()],
            )?;
            last = Some(h);
        }
        Ok(last)
    }

    /// Sau gộp: tài liệu/thư mục con của thư mục đã xóa lên gốc, phá chu trình thư mục, đánh lại thứ tự trang liên
    /// tục (không đổi HLC - thứ tự là dữ liệu suy ra) và lập lại chỉ mục tìm kiếm của tài liệu bị đụng tới.
    fn finish(&self, tx: &Transaction<'_>, clock: &mut Clock, opts: &mut Options<'_>) -> Result<Option<Hlc>> {
        tx.execute(
            "UPDATE folders SET parent_id = NULL
             WHERE parent_id IN (SELECT id FROM folders WHERE deleted = 1)",
            [],
        )?;
        tx.execute(
            "UPDATE documents SET folder_id = NULL
             WHERE folder_id IN (SELECT id FROM folders WHERE deleted = 1)",
            [],
        )?;
        let stamped = Self::break_folder_cycles(tx, clock, opts)?;
        for doc in &self.touched {
            let ids: Vec<String> = {
                let mut st = tx.prepare(
                    "SELECT id FROM pages WHERE document_id = ?1 AND deleted = 0 ORDER BY position, id",
                )?;
                st.query_map([doc], |r| r.get(0))?
                    .collect::<std::result::Result<_, _>>()?
            };
            for (i, id) in ids.iter().enumerate() {
                tx.execute(
                    "UPDATE pages SET position = ?2 WHERE id = ?1 AND position IS NOT ?2",
                    params![id, i as i64],
                )?;
            }
            search::reindex(tx, doc)?;
        }
        Ok(stamped)
    }
}

impl Vault {
    /// Nhập `.tsubak` tại `path` và gộp vào kho (xem đầu mô-đun). Có mã hóa mà `password = None` ⇒ sai mật khẩu.
    ///
    /// # Errors
    /// [`VaultError::Backup`] (sai mật khẩu, tệp hỏng/bị sửa, app khác, hủy, quá lớn), [`VaultError::BackupModel`]
    /// (mô hình không hợp lệ), [`VaultError::ClockDrift`] (HLC tương lai quá xa); mọi lỗi ⇒ kho không đổi.
    pub fn import_backup(
        &mut self,
        path: &Path,
        password: Option<&str>,
        opts: &mut Options<'_>,
    ) -> Result<MergeReport> {
        // Chặn trước khi nạp bản rõ vào RAM: tệp lớn hơn trần thì bản rõ (≥ bản mã, ảnh không nén thêm được) cũng vượt.
        // Mục nén Deflate có thể bung lớn hơn tệp (tới trần 2 GiB của `tsubak`) - chặn tận gốc cần đích theo hàm (XD-0014).
        let len = std::fs::metadata(path)
            .map_err(|e| VaultError::Backup(tsubak::Error::Io(e.kind())))?
            .len();
        if len > MAX_BACKUP_PLAIN_BYTES {
            return Err(VaultError::Backup(tsubak::Error::Backup(Fault::TooLarge)));
        }
        let backup = opts.with_control(Stage::Read, |ctl| {
            tsubak::read_file_with(path, APP, password, ctl)
        })?;
        let version = backup.manifest.schema_version;
        if version > MODEL_VERSION {
            return Err(VaultError::Backup(tsubak::Error::Backup(
                Fault::UnsupportedVersion,
            )));
        }
        let mut files: HashMap<String, Zeroizing<Vec<u8>>> = HashMap::with_capacity(backup.entries.len());
        let mut plain = 0u64;
        for e in backup.entries {
            plain += e.data.len() as u64;
            files.insert(e.path, Zeroizing::new(e.data));
        }
        if plain > MAX_BACKUP_PLAIN_BYTES {
            return Err(VaultError::Backup(tsubak::Error::Backup(Fault::TooLarge)));
        }
        let json = files.remove(DATA_PATH).ok_or(bad("thiếu data/tsuscan.json"))?;
        let model = parse_model(&json)?;
        if version != model.v {
            return Err(bad("phiên bản mô hình không khớp bản kê"));
        }
        self.merge_model(&model, &files, opts)
    }

    /// Gộp mô hình đã đọc (`files` = đường dẫn → bản rõ, không gồm [`DATA_PATH`]) vào kho trong một giao dịch.
    ///
    /// # Errors
    /// Như [`Self::import_backup`].
    pub fn merge_model(
        &mut self,
        model: &Model,
        files: &HashMap<String, Zeroizing<Vec<u8>>>,
        opts: &mut Options<'_>,
    ) -> Result<MergeReport> {
        let lens: HashMap<String, usize> = files.iter().map(|(k, v)| (k.clone(), v.len())).collect();
        model.validate(&lens)?;
        let mut clock = self.clock.clone();
        let max = model.max_hlc()?;
        if let Some(h) = max {
            clock.observe(h, wall_now_ms())?;
        }
        let Self { conn, root, mk, .. } = self;
        let mut m = Merge {
            root,
            mk,
            files,
            new_files: Vec::new(),
            old_files: Vec::new(),
            touched: BTreeSet::new(),
            dks: HashMap::new(),
            report: MergeReport::default(),
            done: 0,
            total: model.row_count(),
        };
        let res = (|| -> Result<()> {
            let tx = conn.transaction()?;
            tx.pragma_update(None, "defer_foreign_keys", "ON")?;
            m.folders(&tx, &model.folders, opts)?;
            m.tags(&tx, &model.tags, opts)?;
            m.documents(&tx, &model.documents, opts)?;
            m.pages(&tx, &model.pages, opts)?;
            m.document_tags(&tx, &model.document_tags, opts)?;
            m.signatures(&tx, &model.signatures, opts)?;
            let stamped = m.finish(&tx, &mut clock, opts)?;
            // Dấu lớn nhất phải lưu: của tệp nhập hoặc dấu mới cấp khi phá vòng thư mục (luôn lớn hơn).
            if let Some(h) = stamped.or(max) {
                let stored: Option<Vec<u8>> = tx
                    .query_row("SELECT v FROM meta WHERE k = 'hlc'", [], |r| r.get(0))
                    .optional()?;
                let stored = stored
                    .and_then(|v| String::from_utf8(v).ok())
                    .and_then(|s| Hlc::decode(&s).ok());
                if stored.is_none_or(|s| h > s) {
                    tx.execute(
                        "INSERT OR REPLACE INTO meta(k, v) VALUES ('hlc', ?1)",
                        [h.encode().as_bytes()],
                    )?;
                }
            }
            opts.check()?;
            tx.commit()?;
            Ok(())
        })();
        if let Err(e) = res {
            for f in &m.new_files {
                let _ = remove_if_exists(&super::file_path_in(m.root, f));
            }
            return Err(e);
        }
        let report = m.report;
        let old = std::mem::take(&mut m.old_files);
        self.clock = clock;
        // Đã commit: kho đã đổi. Tệp cũ xóa không được (khóa tạm của HĐH) chỉ tốn chỗ, không được biến thành lỗi nhập.
        for f in &old {
            let _ = remove_if_exists(&self.file_path(f));
        }
        Ok(report)
    }
}

/// Móc cho fuzz: đọc + kiểm mô hình như khi nhập (không đụng kho).
#[doc(hidden)]
pub mod fuzzing {
    use std::collections::HashMap;

    /// Đọc `json` rồi kiểm với danh sách tệp `files` (đường dẫn → kích thước).
    ///
    /// # Errors
    /// Như [`super::Model::validate`].
    pub fn parse_and_validate(json: &[u8], files: &HashMap<String, usize>) -> crate::Result<super::Model> {
        let m = super::parse_model(json)?;
        m.validate(files)?;
        Ok(m)
    }
}
