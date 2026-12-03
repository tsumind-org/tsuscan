//! Thư viện tài liệu: bọc [`tsuscan_vault::Vault`] cho Dart.
//!
//! `Vault` giữ `rusqlite::Connection` (Send nhưng không Sync) ⇒ bọc trong `Mutex`: flutter_rust_bridge chạy hàm trên
//! nhóm luồng, mỗi lúc chỉ một luồng chạm kết nối. Khóa CSDL đi qua cầu dưới dạng byte, bị xóa khỏi bộ nhớ ngay sau
//! khi mở kho - Dart không giữ khóa lâu hơn một lần gọi (phiếu 20261119-05 mục 2).

use std::io::Cursor;
use std::path::PathBuf;
use std::sync::{Mutex, MutexGuard};

use flutter_rust_bridge::frb;
use image::{DynamicImage, ImageFormat, imageops::FilterType};
use tsuscan_vault::store::{DB_FILE, DocumentFilter, NewPage, TRASH_RETENTION_MS};
use tsuscan_vault::{Key32, Vault};
use zeroize::Zeroizing;

use super::annotate::{Layer, MAX_SIG_SIDE, encode_png, fit_side, sanitize_layer};
use super::error::{ApiError, ApiErrorKind, ApiResult};
use super::ocr::{MAX_PAGE_TEXT, OcrBlob, OcrEngineHandle, PageOcrDto};
use super::scan::{CapturedImage, MAX_SCAN_SIDE, SCAN_JPEG_QUALITY};

/// Chất lượng JPEG khi nhập ảnh (đủ cho OCR, ~1/3 dung lượng PNG).
const IMPORT_JPEG_QUALITY: u8 = 88;
/// Cạnh dài tối đa của ảnh thu nhỏ.
const MAX_THUMB_SIDE: u32 = 1024;
/// Độ dài tối đa tên tài liệu/thư mục/nhãn (ký tự).
pub const MAX_NAME_CHARS: usize = 200;
/// Mốc lớn nhất của bộ chọn số bản ghi (`DATA_TABLE.md` mục 2).
pub const MAX_PAGE_SIZE: u32 = 200;

/// Tài liệu (DTO).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DocumentDto {
    /// Id.
    pub id: String,
    /// Tiêu đề.
    pub title: String,
    /// Thư mục chứa (`None` = gốc).
    pub folder_id: Option<String>,
    /// Lúc tạo (ms Unix).
    pub created_ms: i64,
    /// Lúc sửa (ms Unix).
    pub updated_ms: i64,
    /// Số trang.
    pub page_count: i64,
}

/// Trang (DTO, không gồm ảnh - lấy riêng bằng [`LibraryHandle::page_thumbnail`]).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PageDto {
    /// Id.
    pub id: String,
    /// Thứ tự (0-based).
    pub position: i64,
    /// Rộng (px).
    pub width: u32,
    /// Cao (px).
    pub height: u32,
    /// Chữ OCR.
    pub ocr_text: String,
}

/// Thư mục (DTO).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FolderDto {
    /// Id.
    pub id: String,
    /// Thư mục cha.
    pub parent_id: Option<String>,
    /// Tên.
    pub name: String,
}

/// Nhãn (DTO).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TagDto {
    /// Id.
    pub id: String,
    /// Tên.
    pub name: String,
}

/// Kết quả tìm kiếm (DTO).
#[derive(Debug, Clone, PartialEq)]
pub struct SearchHitDto {
    /// Id tài liệu.
    pub document_id: String,
    /// Tiêu đề.
    pub title: String,
    /// Điểm liên quan.
    pub score: f64,
    /// Khớp đúng cả dấu.
    pub accent_exact: bool,
}

/// Tài liệu trong thùng rác.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TrashedDocumentDto {
    /// Thông tin tài liệu.
    pub document: DocumentDto,
    /// Lúc bỏ vào thùng rác (ms Unix).
    pub trashed_ms: i64,
    /// Lúc sẽ tự xóa hẳn (ms Unix).
    pub purge_at_ms: i64,
}

/// Một trang danh sách tài liệu.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DocumentPage {
    /// Bản ghi của trang.
    pub items: Vec<DocumentDto>,
    /// Tổng số bản ghi khớp bộ lọc.
    pub total: u64,
}

/// Sinh khóa CSDL 32 byte ngẫu nhiên (app cất vào kho bí mật của thiết bị).
///
/// # Errors
/// `Internal` khi hệ điều hành không cấp số ngẫu nhiên.
pub fn generate_db_key() -> ApiResult<Vec<u8>> {
    Ok(Key32::random()?.as_bytes().to_vec())
}

/// Thư mục `root` đã có kho chưa.
#[frb(sync)]
#[must_use]
pub fn library_exists(root: String) -> bool {
    PathBuf::from(root).join(DB_FILE).is_file()
}

fn key_from(bytes: Vec<u8>) -> ApiResult<Key32> {
    let bytes = Zeroizing::new(bytes);
    Key32::from_slice(&bytes).map_err(|_| ApiError::new(ApiErrorKind::InvalidInput, "khóa CSDL phải 32 byte"))
}

fn clean_name(name: &str) -> ApiResult<&str> {
    let t = name.trim();
    if t.is_empty() || t.chars().count() > MAX_NAME_CHARS || t.chars().any(char::is_control) {
        return Err(ApiError::new(ApiErrorKind::InvalidInput, "tên không hợp lệ"));
    }
    Ok(t)
}

/// Chữ ký lưu sẵn (DTO).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SignatureDto {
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
}

/// Kho đã mở khóa. Dart giữ đối tượng này (opaque); hủy ⇒ khóa chủ tự xóa khỏi bộ nhớ.
#[frb(opaque)]
pub struct LibraryHandle {
    inner: Mutex<Vault>,
}

impl LibraryHandle {
    fn wrap(v: Vault) -> Self {
        Self { inner: Mutex::new(v) }
    }

    pub(crate) fn lock(&self) -> MutexGuard<'_, Vault> {
        // Luồng khác panic giữa chừng: giao dịch SQLite đã rollback, dữ liệu vẫn nhất quán ⇒ dùng tiếp.
        self.inner
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner)
    }

    /// Tạo kho mới (lần chạy đầu). Không bao giờ ghi đè kho có sẵn.
    ///
    /// # Errors
    /// `AlreadyExists`, `InvalidInput` (khóa sai độ dài), `Storage`.
    pub fn create(root: String, db_key: Vec<u8>) -> ApiResult<LibraryHandle> {
        let key = key_from(db_key)?;
        Ok(Self::wrap(Vault::create(&PathBuf::from(root), &key)?))
    }

    /// Mở kho có sẵn.
    ///
    /// # Errors
    /// `WrongKey`, `NotFound`, `Storage`.
    pub fn open(root: String, db_key: Vec<u8>) -> ApiResult<LibraryHandle> {
        let key = key_from(db_key)?;
        Ok(Self::wrap(Vault::open(&PathBuf::from(root), &key)?))
    }

    // ------------------------------------------------------------ thư mục

    /// Danh sách thư mục.
    ///
    /// # Errors
    /// `Storage`.
    pub fn list_folders(&self) -> ApiResult<Vec<FolderDto>> {
        Ok(self
            .lock()
            .list_folders()?
            .into_iter()
            .map(|f| FolderDto {
                id: f.id,
                parent_id: f.parent_id,
                name: f.name,
            })
            .collect())
    }

    /// Tạo thư mục, trả id.
    ///
    /// # Errors
    /// `InvalidInput`, `NotFound` (thư mục cha), `Storage`.
    pub fn create_folder(&self, name: String, parent_id: Option<String>) -> ApiResult<String> {
        let name = clean_name(&name)?;
        Ok(self.lock().create_folder(name, parent_id.as_deref())?)
    }

    /// Đổi tên thư mục.
    ///
    /// # Errors
    /// `InvalidInput`, `NotFound`, `Storage`.
    pub fn rename_folder(&self, id: String, name: String) -> ApiResult<()> {
        let name = clean_name(&name)?;
        Ok(self.lock().rename_folder(&id, name)?)
    }

    /// Xóa thư mục (tài liệu bên trong chuyển ra thư mục cha theo quy tắc của kho).
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn delete_folder(&self, id: String) -> ApiResult<()> {
        Ok(self.lock().delete_folder(&id)?)
    }

    // ------------------------------------------------------------ nhãn

    /// Danh sách nhãn.
    ///
    /// # Errors
    /// `Storage`.
    pub fn list_tags(&self) -> ApiResult<Vec<TagDto>> {
        Ok(self
            .lock()
            .list_tags()?
            .into_iter()
            .map(|t| TagDto {
                id: t.id,
                name: t.name,
            })
            .collect())
    }

    /// Tạo nhãn (trùng tên ⇒ trả id nhãn có sẵn theo quy tắc của kho).
    ///
    /// # Errors
    /// `InvalidInput`, `Storage`.
    pub fn create_tag(&self, name: String) -> ApiResult<String> {
        let name = clean_name(&name)?;
        Ok(self.lock().create_tag(name)?)
    }

    /// Xóa nhãn.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn delete_tag(&self, id: String) -> ApiResult<()> {
        Ok(self.lock().delete_tag(&id)?)
    }

    /// Gắn/gỡ nhãn khỏi tài liệu.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn set_tag(&self, document_id: String, tag_id: String, on: bool) -> ApiResult<()> {
        Ok(self.lock().set_tag(&document_id, &tag_id, on)?)
    }

    /// Nhãn của một tài liệu.
    ///
    /// # Errors
    /// `Storage`.
    pub fn document_tags(&self, document_id: String) -> ApiResult<Vec<TagDto>> {
        Ok(self
            .lock()
            .document_tags(&document_id)?
            .into_iter()
            .map(|t| TagDto {
                id: t.id,
                name: t.name,
            })
            .collect())
    }

    // ------------------------------------------------------------ tài liệu

    /// Một trang danh sách tài liệu (mới sửa trước) kèm tổng số - phân trang tại CSDL (`DATA_TABLE.md` mục 4).
    ///
    /// # Errors
    /// `Storage`.
    pub fn list_documents(
        &self,
        folder_id: Option<String>,
        root_only: bool,
        tag_id: Option<String>,
        limit: u32,
        offset: u64,
    ) -> ApiResult<DocumentPage> {
        // Phạm vi thư mục: `folder_id` có giá trị ⇒ thư mục đó; không có + `root_only` ⇒ gốc; còn lại ⇒ mọi thư mục.
        let folder = match (&folder_id, root_only) {
            (Some(id), _) => Some(Some(id.as_str())),
            (None, true) => Some(None),
            (None, false) => None,
        };
        let filter = DocumentFilter {
            folder,
            tag: tag_id.as_deref(),
        };
        let vault = self.lock();
        let total = vault.count_documents(filter)?;
        let items = vault
            .list_documents_page(filter, limit.clamp(1, MAX_PAGE_SIZE), offset)?
            .into_iter()
            .map(doc_dto)
            .collect();
        Ok(DocumentPage { items, total })
    }

    /// Một tài liệu.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn document(&self, id: String) -> ApiResult<DocumentDto> {
        Ok(doc_dto(self.lock().document(&id)?))
    }

    /// Tạo tài liệu rỗng, trả id.
    ///
    /// # Errors
    /// `InvalidInput`, `NotFound` (thư mục), `Storage`.
    pub fn create_document(&self, title: String, folder_id: Option<String>) -> ApiResult<String> {
        let title = clean_name(&title)?;
        Ok(self.lock().create_document(title, folder_id.as_deref())?)
    }

    /// Đổi tên tài liệu.
    ///
    /// # Errors
    /// `InvalidInput`, `NotFound`, `Storage`.
    pub fn rename_document(&self, id: String, title: String) -> ApiResult<()> {
        let title = clean_name(&title)?;
        Ok(self.lock().update_document(&id, Some(title), None)?)
    }

    /// Chuyển tài liệu sang thư mục (`None` = gốc).
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn move_document(&self, id: String, folder_id: Option<String>) -> ApiResult<()> {
        Ok(self
            .lock()
            .update_document(&id, None, Some(folder_id.as_deref()))?)
    }

    /// Xóa hẳn tài liệu (tệp trang, chữ OCR, chỉ mục). Thao tác "Xóa" của người dùng đi qua
    /// [`Self::trash_document`]; hàm này dành cho tài liệu rỗng vừa ghép xong.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn delete_document(&self, id: String) -> ApiResult<()> {
        Ok(self.lock().delete_document(&id)?)
    }

    // ------------------------------------------------------------ thùng rác

    /// Bỏ tài liệu vào thùng rác (tự xóa hẳn sau 30 ngày).
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn trash_document(&self, id: String) -> ApiResult<()> {
        Ok(self.lock().trash_document(&id)?)
    }

    /// Đưa tài liệu khỏi thùng rác.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn restore_document(&self, id: String) -> ApiResult<()> {
        Ok(self.lock().restore_document(&id)?)
    }

    /// Tài liệu trong thùng rác, mới bỏ vào trước.
    ///
    /// # Errors
    /// `Storage`.
    pub fn list_trash(&self) -> ApiResult<Vec<TrashedDocumentDto>> {
        Ok(self
            .lock()
            .list_trash()?
            .into_iter()
            .map(|t| TrashedDocumentDto {
                purge_at_ms: t.trashed_ms.saturating_add(TRASH_RETENTION_MS),
                trashed_ms: t.trashed_ms,
                document: doc_dto(t.info),
            })
            .collect())
    }

    /// Xóa vĩnh viễn một tài liệu trong thùng rác.
    ///
    /// # Errors
    /// `NotFound` (không ở thùng rác), `Storage`.
    pub fn purge_document(&self, id: String) -> ApiResult<()> {
        Ok(self.lock().purge_document(&id)?)
    }

    /// Dọn sạch thùng rác (`expired_only = false`) hoặc chỉ tài liệu đã quá 30 ngày (gọi lúc mở kho). Trả số tài liệu
    /// đã xóa hẳn.
    ///
    /// # Errors
    /// `Storage`.
    pub fn purge_trash(&self, expired_only: bool) -> ApiResult<u32> {
        let older = if expired_only { TRASH_RETENTION_MS } else { 0 };
        let n = self.lock().purge_trash(now_ms(), older)?;
        Ok(u32::try_from(n).unwrap_or(u32::MAX))
    }

    // ------------------------------------------------------------ trang

    /// Trang của tài liệu theo thứ tự.
    ///
    /// # Errors
    /// `Storage`.
    pub fn list_pages(&self, document_id: String) -> ApiResult<Vec<PageDto>> {
        Ok(self
            .lock()
            .list_pages(&document_id)?
            .into_iter()
            .map(|p| PageDto {
                id: p.id,
                position: p.position,
                width: p.width,
                height: p.height,
                ocr_text: p.ocr_text,
            })
            .collect())
    }

    /// Nhập một ảnh (JPEG/PNG/WebP) làm trang cuối: giải mã có giới hạn, xoay theo EXIF rồi mã hóa lại JPEG - siêu
    /// dữ liệu gốc (vị trí GPS, máy chụp) bị bỏ. Trả id trang.
    ///
    /// # Errors
    /// `UnsupportedImage`, `ImageTooLarge`, `NotFound`, `Storage`.
    pub fn import_image_page(&self, document_id: String, image: Vec<u8>) -> ApiResult<String> {
        let img = tsuscan_imaging::decode(&image)?;
        drop(image);
        let (w, h) = (img.width(), img.height());
        let jpeg = encode_jpeg(&img, IMPORT_JPEG_QUALITY)?;
        drop(img);
        let page = NewPage {
            image: &jpeg,
            width: w,
            height: h,
            dpi: 0,
            ocr_text: "",
            ocr_blob: None,
        };
        Ok(self.lock().add_page(&document_id, page)?)
    }

    /// Lưu trang vừa quét làm trang cuối: nắn theo `corners` (8 số chuẩn hóa, rỗng = cả khung), áp bộ lọc `filter`,
    /// cạnh dài ≤ [`MAX_SCAN_SIDE`], mã hóa JPEG một lần rồi ghi mã hóa vào kho. Trả id trang.
    ///
    /// # Errors
    /// `InvalidInput` (góc/bộ lọc sai), `UnsupportedImage`, `NotFound`, `Storage`.
    pub fn add_scanned_page(
        &self,
        document_id: String,
        image: &CapturedImage,
        corners: Vec<f64>,
        filter: String,
    ) -> ApiResult<String> {
        let page = image.process(&corners, &filter, MAX_SCAN_SIDE)?;
        let (w, h) = (page.width(), page.height());
        let jpeg = encode_jpeg(&page, SCAN_JPEG_QUALITY)?;
        drop(page);
        let page = NewPage {
            image: &jpeg,
            width: w,
            height: h,
            dpi: 0,
            ocr_text: "",
            ocr_blob: None,
        };
        Ok(self.lock().add_page(&document_id, page)?)
    }

    /// Ảnh thu nhỏ JPEG của trang, cạnh dài ≤ `max_side` (kẹp 64..=1024). Giải mã trong Rust, Dart chỉ nhận ảnh nhỏ.
    ///
    /// # Errors
    /// `NotFound`, `UnsupportedImage`, `Storage`.
    pub fn page_thumbnail(&self, page_id: String, max_side: u32) -> ApiResult<Vec<u8>> {
        let bytes = self.lock().page_image(&page_id)?;
        let img = tsuscan_imaging::decode(&bytes)?;
        drop(bytes);
        let side = max_side.clamp(64, MAX_THUMB_SIDE);
        let thumb = if img.width().max(img.height()) > side {
            img.resize(side, side, FilterType::Triangle)
        } else {
            img
        };
        encode_jpeg(&thumb, 80)
    }

    /// Ảnh trang đầy đủ (byte đã giải mã khỏi tệp mã hóa) - để xem phóng to/xuất.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn page_image(&self, page_id: String) -> ApiResult<Vec<u8>> {
        Ok(self.lock().page_image(&page_id)?.to_vec())
    }

    /// Xóa hẳn một trang.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn delete_page(&self, page_id: String) -> ApiResult<()> {
        Ok(self.lock().delete_page(&page_id)?)
    }

    /// Xoay trang theo chiều kim đồng hồ `quarter_turns` × 90° (lấy mod 4; 0 ⇒ không làm gì). Ảnh được giải mã, xoay,
    /// mã hóa lại một lần; tệp cũ bị xóa hẳn. Chữ OCR giữ nguyên (hộp chữ cũ không còn đúng ⇒ bỏ blob).
    ///
    /// # Errors
    /// `NotFound`, `UnsupportedImage`, `Storage`.
    pub fn rotate_page(&self, page_id: String, quarter_turns: i32) -> ApiResult<()> {
        let turns = quarter_turns.rem_euclid(4);
        if turns == 0 {
            return Ok(());
        }
        let mut vault = self.lock();
        let text = vault
            .list_pages(&vault_page_document(&vault, &page_id)?)?
            .into_iter()
            .find(|p| p.id == page_id)
            .map(|p| p.ocr_text)
            .unwrap_or_default();
        let bytes = vault.page_image(&page_id)?;
        let img = tsuscan_imaging::decode(&bytes)?;
        drop(bytes);
        let img = match turns {
            1 => img.rotate90(),
            2 => img.rotate180(),
            _ => img.rotate270(),
        };
        let (w, h) = (img.width(), img.height());
        let jpeg = encode_jpeg(&img, SCAN_JPEG_QUALITY)?;
        drop(img);
        // Lớp chú thích xoay theo trang (tọa độ chuẩn hóa). Lớp hỏng không chặn việc xoay ảnh.
        let layer = match vault.page_annotations(&page_id)? {
            Some(raw) => std::str::from_utf8(&raw)
                .ok()
                .and_then(|j| Layer::parse(j).ok())
                .map(|mut l| {
                    l.rotate(turns);
                    l.to_json()
                })
                .transpose()?,
            None => None,
        };
        vault.replace_page_image(&page_id, &jpeg, w, h, Some((&text, None)))?;
        if let Some(j) = layer {
            vault.set_page_annotations(&page_id, Some(j.as_bytes()))?;
        }
        Ok(())
    }

    // ------------------------------------------------------------ OCR (P7c)

    /// Nhận dạng chữ một trang bằng `engine`, lưu chữ + vị trí từng dòng vào kho (cập nhật chỉ mục tìm kiếm). Không giữ
    /// khóa kho trong lúc suy luận (vài giây); ảnh trang bị đổi giữa chừng (xoay, che) ⇒ bỏ kết quả, trả `NotFound`
    /// để app chạy lại.
    ///
    /// # Errors
    /// `NotFound`, `UnsupportedImage`, `Storage`, `Internal`.
    pub fn ocr_page(&self, engine: &OcrEngineHandle, page_id: String) -> ApiResult<PageOcrDto> {
        let bytes = self.lock().page_image(&page_id)?;
        let img = tsuscan_imaging::decode(&bytes)?.to_rgb8();
        let (w, h) = img.dimensions();
        let result = engine
            .engine
            .recognize(&img)
            .map_err(|e| ApiError::new(ApiErrorKind::Internal, e.to_string()))?;
        drop(img);
        let text = result.text();
        let blob = OcrBlob::from_result(&result, w, h);
        let raw = blob.to_bytes()?;
        let mut vault = self.lock();
        if vault.page_image(&page_id)? != bytes {
            return Err(ApiError::new(
                ApiErrorKind::NotFound,
                "ảnh trang đã đổi trong lúc nhận dạng",
            ));
        }
        vault.set_page_ocr(&page_id, &text, Some(&raw))?;
        Ok(blob.into_dto(text))
    }

    /// Chữ OCR của trang + vị trí từng dòng (nếu còn khớp ảnh).
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn page_ocr(&self, page_id: String) -> ApiResult<PageOcrDto> {
        let vault = self.lock();
        let text = page_text(&vault, &page_id)?;
        let blob = vault.page_ocr_blob(&page_id)?;
        drop(vault);
        Ok(match blob.as_deref().and_then(OcrBlob::parse) {
            Some(b) => b.into_dto(text),
            None => PageOcrDto {
                text,
                lines: Vec::new(),
            },
        })
    }

    /// Người dùng sửa chữ OCR: lưu chữ mới (tìm kiếm theo chữ mới), bỏ vị trí dòng cũ vì không còn khớp chữ.
    ///
    /// # Errors
    /// `InvalidInput` (quá dài), `NotFound`, `Storage`.
    pub fn set_page_text(&self, page_id: String, text: String) -> ApiResult<()> {
        if text.chars().count() > MAX_PAGE_TEXT {
            return Err(ApiError::new(ApiErrorKind::InvalidInput, "chữ quá dài"));
        }
        let text: String = text
            .chars()
            .filter(|c| !c.is_control() || matches!(c, '\n' | '\t'))
            .collect();
        self.lock().set_page_ocr(&page_id, &text, None)?;
        Ok(())
    }

    // ------------------------------------------------------------ chú thích + che (P7b)

    /// Lớp chú thích JSON của trang (`None` = chưa có). Định dạng: `api::annotate`.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn page_annotations(&self, page_id: String) -> ApiResult<Option<String>> {
        let raw = self.lock().page_annotations(&page_id)?;
        Ok(match raw {
            Some(b) => Some(
                String::from_utf8(b.to_vec())
                    .map_err(|_| ApiError::new(ApiErrorKind::Storage, "lớp chú thích hỏng"))?,
            ),
            None => None,
        })
    }

    /// Lưu lớp chú thích (kiểm hợp lệ + giới hạn trong Rust; rỗng/`None` = xóa lớp). Ảnh gốc không đổi.
    ///
    /// # Errors
    /// `InvalidInput` (sai định dạng/vượt giới hạn), `NotFound`, `Storage`.
    pub fn set_page_annotations(&self, page_id: String, json: Option<String>) -> ApiResult<()> {
        let clean = match json {
            Some(j) => sanitize_layer(&j)?,
            None => None,
        };
        Ok(self
            .lock()
            .set_page_annotations(&page_id, clean.as_deref().map(str::as_bytes))?)
    }

    /// Làm phẳng: trộn `overlay_png` (lớp chú thích Dart đã vẽ, RGBA, cùng tỉ lệ trang) vào ảnh trang, ghi ảnh mới
    /// (tệp cũ xóa hẳn) và bỏ lớp chú thích. Chữ OCR giữ nguyên. Không hoàn tác được.
    ///
    /// # Errors
    /// `InvalidInput` (lớp sai tỉ lệ), `UnsupportedImage`, `NotFound`, `Storage`.
    pub fn flatten_page(&self, page_id: String, overlay_png: Vec<u8>) -> ApiResult<()> {
        let overlay = tsuscan_imaging::decode(&overlay_png)?.to_rgba8();
        drop(overlay_png);
        let mut vault = self.lock();
        let text = page_text(&vault, &page_id)?;
        let bytes = vault.page_image(&page_id)?;
        let img = tsuscan_imaging::decode(&bytes)?;
        drop(bytes);
        let (w, h) = (img.width(), img.height());
        // Lớp có thể được vẽ ở độ phân giải thấp hơn (giới hạn bộ nhớ GPU) nhưng phải cùng tỉ lệ (sai lệch ≤ 2%).
        let ra = f64::from(overlay.width()) / f64::from(overlay.height());
        let rb = f64::from(w) / f64::from(h);
        if (ra / rb - 1.0).abs() > 0.02 {
            return Err(ApiError::new(
                ApiErrorKind::InvalidInput,
                "lớp chú thích sai tỉ lệ trang",
            ));
        }
        let overlay = if overlay.width() == w {
            overlay
        } else {
            image::imageops::resize(&overlay, w, h, FilterType::Triangle)
        };
        let out = tsuscan_imaging::annotate::composite(&img, &overlay, 0, 0, None)?;
        drop(img);
        let jpeg = encode_jpeg(&out, SCAN_JPEG_QUALITY)?;
        drop(out);
        vault.replace_page_image(&page_id, &jpeg, w, h, Some((&text, None)))?;
        vault.set_page_annotations(&page_id, None)?;
        Ok(())
    }

    /// Che thông tin XÓA HẲN: tô đen các vùng `rects` (mỗi vùng 4 số x, y, rộng, cao chuẩn hóa 0..1 theo trang) ngay
    /// trên điểm ảnh, ghi ảnh mới bằng FK mới, xóa hẳn tệp cũ (FK cũ bị xóa ⇒ bản mã cũ vô dụng) và bỏ toàn bộ chữ OCR
    /// của trang (P7c chạy lại OCR trên ảnh đã che ⇒ chữ vùng che không thể còn). Trả số vùng đã che.
    ///
    /// # Errors
    /// `InvalidInput` (rỗng/sai số lượng/quá nhiều vùng), `NotFound`, `Storage`.
    pub fn redact_page(&self, page_id: String, rects: Vec<f64>) -> ApiResult<u32> {
        use tsuscan_imaging::annotate::{MAX_REDACT_RECTS, Rect};
        if rects.is_empty() || !rects.len().is_multiple_of(4) || rects.len() / 4 > MAX_REDACT_RECTS {
            return Err(ApiError::new(ApiErrorKind::InvalidInput, "vùng che không hợp lệ"));
        }
        let mut vault = self.lock();
        let bytes = vault.page_image(&page_id)?;
        let mut img = tsuscan_imaging::decode(&bytes)?;
        drop(bytes);
        let (w, h) = (img.width(), img.height());
        let (fw, fh) = (f64::from(w), f64::from(h));
        let px: Vec<Rect> = rects
            .as_chunks::<4>()
            .0
            .iter()
            .map(|r| Rect::new(r[0] * fw, r[1] * fh, r[2] * fw, r[3] * fh))
            .collect();
        let n = tsuscan_imaging::annotate::redact(&mut img, &px);
        if n == 0 {
            return Err(ApiError::new(ApiErrorKind::InvalidInput, "vùng che không hợp lệ"));
        }
        let jpeg = encode_jpeg(&img, SCAN_JPEG_QUALITY)?;
        drop(img);
        vault.replace_page_image(&page_id, &jpeg, w, h, Some(("", None)))?;
        Ok(n as u32)
    }

    // ------------------------------------------------------------ chữ ký lưu sẵn (P7b)

    /// Lưu chữ ký: ảnh (PNG vẽ tay hoặc từ `signature_from_photo`) được giải mã có giới hạn, cắt viền trong suốt, co
    /// cạnh dài ≤ 1600 và mã hóa lại PNG (bỏ siêu dữ liệu) trước khi vào kho. Trả id.
    ///
    /// # Errors
    /// `InvalidInput` (tên rỗng/quá dài, ảnh trống, đã đủ 50 chữ ký), `UnsupportedImage`, `Storage`.
    pub fn add_signature(&self, name: String, png: Vec<u8>) -> ApiResult<String> {
        let name = clean_name(&name)?;
        let img = tsuscan_imaging::decode(&png)?.to_rgba8();
        drop(png);
        let img = tsuscan_imaging::annotate::trim_transparent(&img)
            .ok_or_else(|| ApiError::new(ApiErrorKind::InvalidInput, "chữ ký trống"))?;
        let img = fit_side(img, MAX_SIG_SIDE);
        let bytes = encode_png(&img)?;
        Ok(self
            .lock()
            .add_signature(name, &bytes, img.width(), img.height())?)
    }

    /// Chữ ký lưu sẵn, mới nhất trước.
    ///
    /// # Errors
    /// `Storage`.
    pub fn list_signatures(&self) -> ApiResult<Vec<SignatureDto>> {
        Ok(self
            .lock()
            .list_signatures()?
            .into_iter()
            .map(|s| SignatureDto {
                id: s.id,
                name: s.name,
                width: s.width,
                height: s.height,
                created_ms: s.created_ms,
            })
            .collect())
    }

    /// PNG của chữ ký.
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn signature_png(&self, id: String) -> ApiResult<Vec<u8>> {
        Ok(self.lock().signature_image(&id)?.to_vec())
    }

    /// Đổi tên chữ ký.
    ///
    /// # Errors
    /// `InvalidInput`, `NotFound`, `Storage`.
    pub fn rename_signature(&self, id: String, name: String) -> ApiResult<()> {
        let name = clean_name(&name)?;
        Ok(self.lock().rename_signature(&id, name)?)
    }

    /// Xóa hẳn chữ ký lưu sẵn (chữ ký đã chèn vào trang không bị ảnh hưởng - được nhúng trong lớp chú thích).
    ///
    /// # Errors
    /// `NotFound`, `Storage`.
    pub fn delete_signature(&self, id: String) -> ApiResult<()> {
        Ok(self.lock().delete_signature(&id)?)
    }

    /// Sắp lại trang của tài liệu: `order` là hoán vị đúng của mọi trang.
    ///
    /// # Errors
    /// `Storage` (thứ tự không khớp), `NotFound`.
    pub fn reorder_pages(&self, document_id: String, order: Vec<String>) -> ApiResult<()> {
        let refs: Vec<&str> = order.iter().map(String::as_str).collect();
        Ok(self.lock().reorder_pages(&document_id, &refs)?)
    }

    /// Chuyển trang sang tài liệu khác (tách/ghép), chèn tại `at` (`None` = cuối). Ảnh được mã hóa lại bằng khóa của
    /// tài liệu đích.
    ///
    /// # Errors
    /// `InvalidInput` (rỗng/lặp/cùng tài liệu), `NotFound`, `Storage`.
    pub fn move_pages(
        &self,
        page_ids: Vec<String>,
        target_document_id: String,
        at: Option<u32>,
    ) -> ApiResult<()> {
        let refs: Vec<&str> = page_ids.iter().map(String::as_str).collect();
        Ok(self
            .lock()
            .move_pages(&refs, &target_document_id, at.map(|a| a as usize))?)
    }

    // ------------------------------------------------------------ tìm kiếm

    /// Tìm không dấu trên tiêu đề + chữ OCR (truy vấn < 2 ký tự ⇒ rỗng).
    ///
    /// # Errors
    /// `Storage`.
    pub fn search(&self, query: String, limit: u32) -> ApiResult<Vec<SearchHitDto>> {
        let limit = limit.clamp(1, 500) as usize;
        Ok(self
            .lock()
            .search(&query, limit)?
            .into_iter()
            .map(|h| SearchHitDto {
                document_id: h.document_id,
                title: h.title,
                score: h.score,
                accent_exact: h.accent_exact,
            })
            .collect())
    }
}

fn doc_dto(d: tsuscan_vault::store::DocumentInfo) -> DocumentDto {
    DocumentDto {
        id: d.id,
        title: d.title,
        folder_id: d.folder_id,
        created_ms: d.created_ms,
        updated_ms: d.updated_ms,
        page_count: d.page_count,
    }
}

/// Mã hóa JPEG không kèm siêu dữ liệu. Ảnh xám (bộ lọc Xám/Đen trắng) giữ một kênh: nhỏ hơn ~3 lần.
pub(crate) fn encode_jpeg(img: &DynamicImage, quality: u8) -> ApiResult<Vec<u8>> {
    let mut out = Cursor::new(Vec::new());
    let enc = image::codecs::jpeg::JpegEncoder::new_with_quality(&mut out, quality);
    let written = match img {
        DynamicImage::ImageLuma8(g) => g.write_with_encoder(enc),
        DynamicImage::ImageRgb8(rgb) => rgb.write_with_encoder(enc),
        other => other.to_rgb8().write_with_encoder(enc),
    };
    written.map_err(|_| ApiError::new(ApiErrorKind::Internal, "mã hóa JPEG"))?;
    let bytes = out.into_inner();
    debug_assert_eq!(image::guess_format(&bytes).ok(), Some(ImageFormat::Jpeg));
    Ok(bytes)
}

fn page_text(vault: &Vault, page_id: &str) -> ApiResult<String> {
    Ok(vault
        .list_pages(&vault_page_document(vault, page_id)?)?
        .into_iter()
        .find(|p| p.id == page_id)
        .map(|p| p.ocr_text)
        .unwrap_or_default())
}

fn vault_page_document(vault: &Vault, page_id: &str) -> ApiResult<String> {
    vault.page_document_id(page_id).map_err(ApiError::from)
}

fn now_ms() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map_or(0, |d| i64::try_from(d.as_millis()).unwrap_or(i64::MAX))
}
