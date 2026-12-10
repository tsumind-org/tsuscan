//! Lỗi trả về Dart: một mã ổn định để giao diện dịch sang vi/en, không lộ chi tiết nội bộ (đường dẫn, SQL).

use tsuscan_imaging::ImagingError;
use tsuscan_vault::VaultError;
use tsuscan_vault::store::backup::{Fault, TsubakError};

/// Loại lỗi (Dart ánh xạ sang thông báo đã dịch).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ApiErrorKind {
    /// Khóa CSDL sai (kho bí mật của máy trả khóa khác, hoặc tệp bị thay).
    WrongKey,
    /// Không tìm thấy đối tượng (đã xóa ở nơi khác).
    NotFound,
    /// Đầu vào không hợp lệ (tên rỗng, khóa sai độ dài...).
    InvalidInput,
    /// Ảnh không đọc được hoặc định dạng không hỗ trợ.
    UnsupportedImage,
    /// Ảnh vượt giới hạn kích thước.
    ImageTooLarge,
    /// Đã có kho ở thư mục này.
    AlreadyExists,
    /// Lỗi lưu trữ (đầy đĩa, quyền...).
    Storage,
    /// Chưa tải mô hình nhận dạng chữ (OCR).
    ModelMissing,
    /// Tệp mô hình sai kích thước/sha256/chữ ký (tải hỏng hoặc bị thay) - tải lại.
    ModelIntegrity,
    /// Mật khẩu sao lưu sai (hoặc thiếu khi tệp có mã hóa).
    WrongPassword,
    /// Mật khẩu sao lưu quá ngắn.
    WeakPassword,
    /// Người dùng đã hủy thao tác.
    Cancelled,
    /// Tệp sao lưu hỏng, bị sửa hoặc không hợp lệ.
    BackupCorrupt,
    /// Tệp sao lưu của ứng dụng khác.
    BackupWrongApp,
    /// Tệp sao lưu của bản app mới hơn - cần cập nhật app.
    BackupNewerVersion,
    /// Kho/tệp sao lưu vượt trần của bản này.
    BackupTooLarge,
    /// Đồng hồ của máy tạo tệp lệch tương lai quá xa - chỉnh giờ rồi thử lại.
    BackupClockDrift,
    /// Cập nhật: phiên bản không hợp lệ hoặc không mới hơn bản đang chạy.
    UpdateNotNewer,
    /// Cập nhật: lỗi mạng, mã HTTP khác 200, chuyển hướng ra ngoài danh sách máy.
    UpdateNetwork,
    /// Cập nhật: mô tả/gói vượt trần cỡ.
    UpdateTooLarge,
    /// Cập nhật: chữ ký mô tả gói sai, thiếu hoặc khoá chưa ghim.
    UpdateBadSignature,
    /// Cập nhật: mô tả gói không dành cho bản này, hoặc tên tệp gói sai khuôn.
    UpdateMismatch,
    /// Cập nhật: SHA-256/cỡ của gói đã tải khác mô tả đã ký (tệp bị đổi).
    UpdateHashMismatch,
    /// Lỗi khác (lỗi lập trình) - ghi nhận để sửa.
    Internal,
}

/// Lỗi trả về Dart.
#[derive(Debug, Clone)]
pub struct ApiError {
    /// Loại lỗi.
    pub kind: ApiErrorKind,
    /// Mô tả ngắn tiếng Việt cho nhật ký gỡ lỗi; KHÔNG chứa nội dung tài liệu, đường dẫn hay khóa.
    pub detail: String,
}

impl ApiError {
    pub(crate) fn new(kind: ApiErrorKind, detail: impl Into<String>) -> Self {
        Self {
            kind,
            detail: detail.into(),
        }
    }
}

impl std::fmt::Display for ApiError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{:?}: {}", self.kind, self.detail)
    }
}

impl std::error::Error for ApiError {}

impl From<VaultError> for ApiError {
    fn from(e: VaultError) -> Self {
        let kind = match &e {
            VaultError::WrongDbKey => ApiErrorKind::WrongKey,
            VaultError::NotFound(_) => ApiErrorKind::NotFound,
            VaultError::Format("thư mục đã có kho") => ApiErrorKind::AlreadyExists,
            VaultError::Format(_) => ApiErrorKind::InvalidInput,
            VaultError::Io(_) | VaultError::Db(_) => ApiErrorKind::Storage,
            VaultError::Backup(b) => backup_kind(b),
            VaultError::BackupModel(_) => ApiErrorKind::BackupCorrupt,
            VaultError::ClockDrift => ApiErrorKind::BackupClockDrift,
            _ => ApiErrorKind::Internal,
        };
        // Lỗi SQLite/vào-ra có thể kèm đường dẫn ⇒ chỉ giữ loại lỗi.
        let detail = match &e {
            VaultError::Io(io) => format!("vào/ra: {:?}", io.kind()),
            VaultError::Db(_) => "lỗi CSDL".to_owned(),
            other => other.to_string(),
        };
        Self { kind, detail }
    }
}

fn backup_kind(e: &TsubakError) -> ApiErrorKind {
    use TsubakError as E;
    match e {
        E::WrongPassword => ApiErrorKind::WrongPassword,
        E::WeakPassword => ApiErrorKind::WeakPassword,
        E::Cancelled => ApiErrorKind::Cancelled,
        E::Io(_) | E::Backup(Fault::Destination) => ApiErrorKind::Storage,
        E::Backup(Fault::WrongApp) => ApiErrorKind::BackupWrongApp,
        E::Backup(Fault::UnsupportedVersion) => ApiErrorKind::BackupNewerVersion,
        E::Backup(Fault::TooLarge) => ApiErrorKind::BackupTooLarge,
        E::Backup(_) => ApiErrorKind::BackupCorrupt,
        _ => ApiErrorKind::Internal,
    }
}

impl From<ImagingError> for ApiError {
    fn from(e: ImagingError) -> Self {
        let kind = match e {
            ImagingError::TooLarge { .. } => ApiErrorKind::ImageTooLarge,
            ImagingError::InvalidQuad(_) | ImagingError::InvalidArgument(_) => ApiErrorKind::InvalidInput,
            _ => ApiErrorKind::UnsupportedImage,
        };
        Self::new(kind, e.to_string())
    }
}

/// Kết quả API.
pub type ApiResult<T> = Result<T, ApiError>;
