//! OCR trong app (P7c): quản lý mô hình theo manifest nhúng, engine OCR, định dạng hình học OCR lưu trong kho, và tầng
//! "thông minh" (loại giấy tờ, gợi ý tên, danh thiếp → vCard).
//!
//! - App (Dart) chỉ TẢI byte từ URL ghim trong manifest vào tệp tạm; Rust kiểm kích thước + sha256 (+ chữ ký khi bật)
//!   rồi mới đưa tệp vào chỗ (`ModelStore::install_from`). Mỗi lần nạp engine kiểm lại toàn bộ (tệp có thể bị thay).
//! - Ảnh và chữ không rời máy: suy luận chạy trên máy bằng tract (ADR-0002, ADR-0007).
//! - Hình học OCR lưu trong cột `pages.ocr_blob` (CSDL đã mã hóa) theo [`OcrBlob`] v1; bộ đọc giới hạn kích thước và
//!   kiểm từng trường vì blob sẽ đến từ máy khác khi đồng bộ (dữ liệu không tin cậy).

use std::path::{Path, PathBuf};

use flutter_rust_bridge::frb;
use serde::{Deserialize, Serialize};
use tsuscan_ml::smart::{self, DocKind};
use tsuscan_ml::{Manifest, MlError, ModelStore, OcrEngine, OcrPageResult};

use super::error::{ApiError, ApiErrorKind, ApiResult};

/// Mô hình bắt buộc cho OCR trong app (dò dòng + nhận dạng tiếng Việt).
pub const OCR_MODELS: [&str; 2] = [tsuscan_ml::ocr::DET_MODEL, tsuscan_ml::ocr::REC_MODEL];
/// Phiên bản định dạng [`OcrBlob`].
pub const OCR_BLOB_VERSION: u32 = 1;
/// Tên bộ engine ghi trong blob (đổi mô hình ⇒ đổi tên để biết blob cũ do engine nào sinh).
pub const OCR_ENGINE_NAME: &str = "ppocrv5-mobile-det+asternet-vi";
/// Giới hạn blob khi đọc (một trang thật < 200 KB).
pub const MAX_OCR_BLOB: usize = 4 * 1024 * 1024;
/// Số dòng tối đa mỗi trang.
pub const MAX_OCR_LINES: usize = 5_000;
/// Độ dài tối đa chữ OCR người dùng sửa tay (ký tự).
pub const MAX_PAGE_TEXT: usize = 200_000;

/// Một mô hình trong manifest (DTO).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ModelInfoDto {
    /// Mã ổn định.
    pub id: String,
    /// Tên mô tả.
    pub name: String,
    /// URL tải (HTTPS, ghim theo commit).
    pub url: String,
    /// Kích thước byte.
    pub size: u64,
    /// Giấy phép trọng số (SPDX).
    pub license: String,
    /// Trang nguồn (ghi công).
    pub source: String,
    /// Cần cho OCR trong app.
    pub required: bool,
    /// Đã có tệp đúng kích thước (chưa kiểm sha256 - kiểm khi nạp).
    pub installed: bool,
}

fn ml_err(e: MlError) -> ApiError {
    match e {
        MlError::Integrity { id, .. } => ApiError::new(ApiErrorKind::ModelIntegrity, format!("mô hình {id}")),
        MlError::Io(io) if io.kind() == std::io::ErrorKind::NotFound => {
            ApiError::new(ApiErrorKind::ModelMissing, "thiếu tệp mô hình")
        }
        MlError::Io(io) => ApiError::new(ApiErrorKind::Storage, format!("vào/ra: {:?}", io.kind())),
        MlError::InvalidInput(m) => ApiError::new(ApiErrorKind::InvalidInput, m),
        MlError::Imaging(e) => e.into(),
        other => ApiError::new(ApiErrorKind::Internal, other.to_string()),
    }
}

fn store(models_dir: &str) -> ApiResult<ModelStore> {
    Ok(ModelStore::new(
        PathBuf::from(models_dir),
        Manifest::embedded().map_err(ml_err)?,
    ))
}

/// Danh sách mô hình trong manifest nhúng + trạng thái cài đặt trong `models_dir`.
///
/// # Errors
/// `Internal` (manifest nhúng hỏng - lỗi build).
pub fn ocr_models(models_dir: String) -> ApiResult<Vec<ModelInfoDto>> {
    let st = store(&models_dir)?;
    Ok(st
        .manifest()
        .models
        .iter()
        .map(|m| ModelInfoDto {
            id: m.id.clone(),
            name: m.name.clone(),
            url: m.url.clone(),
            size: m.size,
            license: m.license.clone(),
            source: m.source.clone(),
            required: OCR_MODELS.contains(&m.id.as_str()),
            installed: std::fs::metadata(Path::new(&models_dir).join(&m.file))
                .is_ok_and(|md| md.len() == m.size),
        })
        .collect())
}

/// Đủ mô hình cho OCR chưa (theo kích thước; sha256 kiểm khi nạp engine).
///
/// # Errors
/// `Internal`.
pub fn ocr_ready(models_dir: String) -> ApiResult<bool> {
    Ok(ocr_models(models_dir)?
        .iter()
        .filter(|m| m.required)
        .all(|m| m.installed))
}

/// Cài tệp vừa tải `downloaded_path` làm mô hình `id` (kiểm toàn vẹn trước, tệp sai bị xóa).
///
/// # Errors
/// `ModelIntegrity` (tệp sai/hỏng - tải lại), `InvalidInput` (mã lạ), `Storage`.
pub fn ocr_install_model(
    models_dir: String,
    id: String,
    downloaded_path: String,
    minisig: Option<String>,
) -> ApiResult<()> {
    let st = store(&models_dir)?;
    if st.manifest().get(&id).is_err() {
        let _ = std::fs::remove_file(&downloaded_path);
        return Err(ApiError::new(ApiErrorKind::InvalidInput, "mã mô hình lạ"));
    }
    st.install_from(&id, Path::new(&downloaded_path), minisig.as_deref())
        .map_err(ml_err)
}

/// Xóa mọi mô hình đã tải (Cài đặt › Nhận dạng chữ › Xóa mô hình).
///
/// # Errors
/// `Storage`.
pub fn ocr_remove_models(models_dir: String) -> ApiResult<()> {
    let st = store(&models_dir)?;
    for m in &st.manifest().models {
        st.remove(&m.id).map_err(ml_err)?;
    }
    Ok(())
}

/// Engine OCR đã nạp (opaque; Dart giữ một bản cho cả phiên, nạp ~1-2 giây).
#[frb(opaque)]
pub struct OcrEngineHandle {
    pub(crate) engine: OcrEngine,
}

impl OcrEngineHandle {
    /// Nạp engine từ `models_dir`, kiểm lại kích thước + sha256 (+ chữ ký) từng mô hình.
    ///
    /// # Errors
    /// `ModelMissing`, `ModelIntegrity`, `Internal` (mô hình không dịch được).
    pub fn load(models_dir: String) -> ApiResult<OcrEngineHandle> {
        let st = store(&models_dir)?;
        Ok(Self {
            engine: OcrEngine::from_store(&st).map_err(ml_err)?,
        })
    }
}

/// Một dòng OCR (DTO). Tọa độ chuẩn hóa 0..1 theo kích thước trang (TL, TR, BR, BL: x0,y0,…,x3,y3).
#[derive(Debug, Clone, PartialEq)]
pub struct OcrLineDto {
    /// Chữ.
    pub text: String,
    /// 8 số tọa độ chuẩn hóa.
    pub quad: Vec<f64>,
    /// Tin cậy 0..1.
    pub confidence: f32,
}

/// Kết quả OCR của trang (DTO).
#[derive(Debug, Clone, PartialEq)]
pub struct PageOcrDto {
    /// Chữ thuần (người dùng có thể đã sửa).
    pub text: String,
    /// Các dòng có vị trí; rỗng khi chưa OCR, đã sửa tay, hoặc ảnh đã đổi (xoay/che) sau lần OCR.
    pub lines: Vec<OcrLineDto>,
}

/// Định dạng `pages.ocr_blob` v1 (JSON; phiên bản + tên engine theo `LANGUAGE_SELECTION.md` 5.2 điểm 6).
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(deny_unknown_fields)]
pub(crate) struct OcrBlob {
    pub v: u32,
    pub engine: String,
    pub lines: Vec<BlobLine>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(deny_unknown_fields)]
pub(crate) struct BlobLine {
    pub t: String,
    pub q: [f32; 8],
    pub c: f32,
}

impl OcrBlob {
    pub(crate) fn from_result(r: &OcrPageResult, width: u32, height: u32) -> Self {
        let (w, h) = (f64::from(width.max(1)), f64::from(height.max(1)));
        Self {
            v: OCR_BLOB_VERSION,
            engine: OCR_ENGINE_NAME.to_owned(),
            lines: r
                .lines
                .iter()
                .filter(|l| !l.text.is_empty())
                .take(MAX_OCR_LINES)
                .map(|l| {
                    let mut q = [0f32; 8];
                    for (i, p) in l.quad.pts.iter().enumerate() {
                        q[2 * i] = (p.x / w).clamp(0.0, 1.0) as f32;
                        q[2 * i + 1] = (p.y / h).clamp(0.0, 1.0) as f32;
                    }
                    BlobLine {
                        t: l.text.clone(),
                        q,
                        c: l.confidence.clamp(0.0, 1.0),
                    }
                })
                .collect(),
        }
    }

    pub(crate) fn to_bytes(&self) -> ApiResult<Vec<u8>> {
        serde_json::to_vec(self).map_err(|e| ApiError::new(ApiErrorKind::Internal, e.to_string()))
    }

    /// Đọc blob không tin cậy: giới hạn kích thước, đúng phiên bản, mọi tọa độ/tin cậy hữu hạn trong 0..1.
    pub(crate) fn parse(raw: &[u8]) -> Option<Self> {
        if raw.len() > MAX_OCR_BLOB {
            return None;
        }
        let b: Self = serde_json::from_slice(raw).ok()?;
        let ok = b.v == OCR_BLOB_VERSION
            && b.lines.len() <= MAX_OCR_LINES
            && b.lines.iter().all(|l| {
                l.q.iter()
                    .chain([&l.c])
                    .all(|x| x.is_finite() && (0.0..=1.0).contains(x))
            });
        ok.then_some(b)
    }

    pub(crate) fn into_dto(self, text: String) -> PageOcrDto {
        PageOcrDto {
            text,
            lines: self
                .lines
                .into_iter()
                .map(|l| OcrLineDto {
                    text: l.t,
                    quad: l.q.iter().map(|&x| f64::from(x)).collect(),
                    confidence: l.c,
                })
                .collect(),
        }
    }
}

/// Loại giấy tờ (DTO, Dart dịch tên loại).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DocKindDto {
    /// Căn cước / CCCD / CMND.
    CitizenId,
    /// Hộ chiếu.
    Passport,
    /// Giấy phép lái xe.
    DriverLicense,
    /// Hóa đơn, biên lai.
    Invoice,
    /// Hợp đồng.
    Contract,
    /// Danh thiếp.
    BusinessCard,
    /// Không rõ.
    Unknown,
}

impl From<DocKind> for DocKindDto {
    fn from(k: DocKind) -> Self {
        match k {
            DocKind::CitizenId => Self::CitizenId,
            DocKind::Passport => Self::Passport,
            DocKind::DriverLicense => Self::DriverLicense,
            DocKind::Invoice => Self::Invoice,
            DocKind::Contract => Self::Contract,
            DocKind::BusinessCard => Self::BusinessCard,
            DocKind::Unknown => Self::Unknown,
        }
    }
}

impl From<DocKindDto> for DocKind {
    fn from(k: DocKindDto) -> Self {
        match k {
            DocKindDto::CitizenId => Self::CitizenId,
            DocKindDto::Passport => Self::Passport,
            DocKindDto::DriverLicense => Self::DriverLicense,
            DocKindDto::Invoice => Self::Invoice,
            DocKindDto::Contract => Self::Contract,
            DocKindDto::BusinessCard => Self::BusinessCard,
            DocKindDto::Unknown => Self::Unknown,
        }
    }
}

/// Nhận diện + gợi ý tên (DTO). App ghép "<tên loại đã dịch> - <chủ thể> - <ngày theo ngôn ngữ>".
#[derive(Debug, Clone, PartialEq)]
pub struct SmartInfoDto {
    /// Loại giấy tờ.
    pub kind: DocKindDto,
    /// Độ tin 0..1.
    pub confidence: f32,
    /// Chủ thể (họ tên, bên bán, tiêu đề).
    pub subject: Option<String>,
    /// Ngày trên giấy tờ (ISO `YYYY-MM-DD`).
    pub date: Option<String>,
}

/// Nhận diện loại giấy tờ + gợi ý tên từ chữ OCR. `hint` = chế độ quét đã chọn (vd. Danh thiếp, CCCD) - ưu tiên hơn
/// kết quả đoán từ chữ.
#[frb(sync)]
#[must_use]
pub fn smart_info(text: String, hint: Option<DocKindDto>) -> SmartInfoDto {
    let c = smart::classify(&text);
    let kind = match hint {
        Some(h) if h != DocKindDto::Unknown => DocKind::from(h),
        _ => c.kind,
    };
    let t = smart::suggest_title(&text, kind);
    SmartInfoDto {
        kind: kind.into(),
        confidence: if kind == c.kind { c.confidence } else { 1.0 },
        subject: t.subject,
        date: t.date,
    }
}

/// vCard 3.0 từ chữ OCR của danh thiếp; `None` khi không tách được gì (không tên, không số, không email).
#[frb(sync)]
#[must_use]
pub fn business_card_vcard(text: String) -> Option<String> {
    let c = smart::parse_business_card(&text);
    (!c.is_empty()).then(|| c.to_vcard())
}

#[cfg(test)]
mod tests {
    use super::*;
    use tsuscan_imaging::{Point, Quad};
    use tsuscan_ml::ocr::OcrLine;

    fn result() -> OcrPageResult {
        let p = |x, y| Point { x, y };
        OcrPageResult {
            lines: vec![OcrLine {
                text: "Xin chào".into(),
                quad: Quad {
                    pts: [p(10.0, 20.0), p(110.0, 20.0), p(110.0, 40.0), p(10.0, 40.0)],
                },
                confidence: 0.9,
                row: 0,
            }],
        }
    }

    #[test]
    fn blob_khu_hoi() {
        let b = OcrBlob::from_result(&result(), 200, 100);
        let raw = b.to_bytes().unwrap();
        let back = OcrBlob::parse(&raw).unwrap();
        assert_eq!(back, b);
        let dto = back.into_dto("Xin chào".into());
        assert!((dto.lines[0].quad[0] - 0.05).abs() < 1e-6);
        assert!((dto.lines[0].quad[3] - 0.2).abs() < 1e-6);
    }

    #[test]
    fn blob_khong_tin_cay_bi_tu_choi() {
        assert!(OcrBlob::parse(b"not json").is_none());
        assert!(OcrBlob::parse(br#"{"v":2,"engine":"x","lines":[]}"#).is_none());
        assert!(
            OcrBlob::parse(br#"{"v":1,"engine":"x","lines":[{"t":"a","q":[0,0,2,0,1,1,0,1],"c":0.5}]}"#)
                .is_none()
        );
        assert!(OcrBlob::parse(br#"{"v":1,"engine":"x","lines":[],"extra":1}"#).is_none());
        assert!(OcrBlob::parse(&vec![b' '; MAX_OCR_BLOB + 1]).is_none());
        assert!(OcrBlob::parse(br#"{"v":1,"engine":"x","lines":[]}"#).is_some());
    }

    #[test]
    fn smart_info_uu_tien_che_do_quet() {
        let text = "Lê Văn Mẫu\nĐT: 0912 345 678\nlevm@example.com".to_owned();
        assert_eq!(smart_info(text.clone(), None).kind, DocKindDto::BusinessCard);
        let forced = smart_info("Ghi chú".into(), Some(DocKindDto::Invoice));
        assert_eq!(forced.kind, DocKindDto::Invoice);
        assert!(business_card_vcard(text).is_some_and(|v| v.contains("TEL;TYPE=CELL:0912345678")));
        assert!(business_card_vcard("   ".into()).is_none());
    }

    #[test]
    fn mo_hinh_trong_manifest_va_cai_sai_bi_tu_choi() {
        let dir = std::env::temp_dir().join(format!("tsuscan-ffi-ocr-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let d = dir.to_string_lossy().into_owned();
        let models = ocr_models(d.clone()).unwrap();
        for id in OCR_MODELS {
            assert!(models.iter().any(|m| m.id == id && m.required && !m.installed));
        }
        assert!(!ocr_ready(d.clone()).unwrap());
        let part = dir.join("x.part");
        std::fs::write(&part, b"gia mao").unwrap();
        let e = ocr_install_model(
            d.clone(),
            OCR_MODELS[0].into(),
            part.to_string_lossy().into(),
            None,
        )
        .unwrap_err();
        assert_eq!(e.kind, ApiErrorKind::ModelIntegrity);
        assert!(!part.exists());
        std::fs::write(&part, b"x").unwrap();
        let e =
            ocr_install_model(d.clone(), "khong-co".into(), part.to_string_lossy().into(), None).unwrap_err();
        assert_eq!(e.kind, ApiErrorKind::InvalidInput);
        assert!(!part.exists());
        assert_eq!(
            OcrEngineHandle::load(d.clone()).err().map(|e| e.kind),
            Some(ApiErrorKind::ModelMissing)
        );
        ocr_remove_models(d).unwrap();
        let _ = std::fs::remove_dir_all(&dir);
    }
}
