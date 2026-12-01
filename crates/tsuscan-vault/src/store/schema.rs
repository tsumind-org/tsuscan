//! Lược đồ CSDL và migration. Migration đã phát hành là BẤT BIẾN: chỉ thêm bước mới, tăng [`VERSION`].

use rusqlite::Connection;

use crate::error::{Result, VaultError};

/// Phiên bản lược đồ hiện tại (`PRAGMA user_version`).
pub const VERSION: i64 = 3;

const V1: &str = r"
CREATE TABLE meta (
    k TEXT PRIMARY KEY NOT NULL,
    v BLOB NOT NULL
) STRICT;

CREATE TABLE folders (
    id TEXT PRIMARY KEY NOT NULL,
    parent_id TEXT REFERENCES folders(id),
    name TEXT NOT NULL,
    hlc TEXT NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0
) STRICT;

CREATE TABLE documents (
    id TEXT PRIMARY KEY NOT NULL,
    folder_id TEXT REFERENCES folders(id),
    title TEXT NOT NULL,
    created_ms INTEGER NOT NULL,
    updated_ms INTEGER NOT NULL,
    wrapped_dk BLOB NOT NULL,
    hlc TEXT NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE INDEX documents_folder ON documents(folder_id, deleted, updated_ms);

CREATE TABLE files (
    id TEXT PRIMARY KEY NOT NULL,
    document_id TEXT NOT NULL REFERENCES documents(id),
    wrapped_fk BLOB NOT NULL,
    plain_len INTEGER NOT NULL,
    cipher_len INTEGER NOT NULL
) STRICT;
CREATE INDEX files_document ON files(document_id);

CREATE TABLE pages (
    id TEXT PRIMARY KEY NOT NULL,
    document_id TEXT NOT NULL REFERENCES documents(id),
    position INTEGER NOT NULL,
    file_id TEXT REFERENCES files(id),
    width INTEGER NOT NULL,
    height INTEGER NOT NULL,
    dpi INTEGER NOT NULL,
    ocr_text TEXT NOT NULL DEFAULT '',
    ocr_blob BLOB,
    hlc TEXT NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE INDEX pages_document ON pages(document_id, deleted, position);

CREATE TABLE tags (
    id TEXT PRIMARY KEY NOT NULL,
    name TEXT NOT NULL,
    hlc TEXT NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0
) STRICT;

CREATE TABLE document_tags (
    document_id TEXT NOT NULL REFERENCES documents(id),
    tag_id TEXT NOT NULL REFERENCES tags(id),
    hlc TEXT NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (document_id, tag_id)
) STRICT;
CREATE INDEX document_tags_tag ON document_tags(tag_id, deleted);

-- Chỉ mục tìm kiếm, một dòng mỗi tài liệu (rowid = documents.rowid). Cột *_norm: không dấu (để khớp), cột *_acc:
-- có dấu chữ thường (để xếp hạng khớp đúng dấu cao hơn). Chuẩn hóa sẵn bằng crate::normalize lúc ghi.
CREATE VIRTUAL TABLE search USING fts5(
    title_norm, body_norm, title_acc, body_acc,
    tokenize = 'unicode61 remove_diacritics 0'
);
";

/// v2 (P7a): thùng rác. `trashed_ms` = lúc bỏ vào thùng rác (NULL = không trong thùng rác). Tài liệu trong thùng rác
/// vẫn giữ trang/tệp nhưng không hiện trong danh sách và không có dòng chỉ mục tìm kiếm.
const V2: &str = r"
ALTER TABLE documents ADD COLUMN trashed_ms INTEGER;
CREATE INDEX documents_trash ON documents(deleted, trashed_ms);
";

/// v3 (P7b): lớp chú thích vector của trang (phong bì niêm phong bằng DK, tách khỏi ảnh gốc để sửa/xóa được) và chữ
/// ký lưu sẵn (ảnh PNG nền trong suốt trong tệp `.tsf` riêng, FK bọc bằng MK - không thuộc tài liệu nào).
const V3: &str = r"
ALTER TABLE pages ADD COLUMN annotations BLOB;
CREATE TABLE signatures (
    id TEXT PRIMARY KEY NOT NULL,
    name TEXT NOT NULL,
    width INTEGER NOT NULL,
    height INTEGER NOT NULL,
    wrapped_fk BLOB,
    plain_len INTEGER NOT NULL,
    created_ms INTEGER NOT NULL,
    hlc TEXT NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE INDEX signatures_live ON signatures(deleted, created_ms);
";

/// Đưa lược đồ lên [`VERSION`].
///
/// # Errors
/// [`VaultError::Format`] khi kho do bản app mới hơn tạo; lỗi SQLite.
pub fn migrate(conn: &mut Connection) -> Result<()> {
    let current: i64 = conn.query_row("PRAGMA user_version", [], |r| r.get(0))?;
    if current > VERSION {
        return Err(VaultError::Format("kho do phiên bản app mới hơn tạo"));
    }
    if current < 1 {
        let tx = conn.transaction()?;
        tx.execute_batch(V1)?;
        tx.pragma_update(None, "user_version", 1)?;
        tx.commit()?;
    }
    if current < 2 {
        let tx = conn.transaction()?;
        tx.execute_batch(V2)?;
        tx.pragma_update(None, "user_version", 2)?;
        tx.commit()?;
    }
    if current < 3 {
        let tx = conn.transaction()?;
        tx.execute_batch(V3)?;
        tx.pragma_update(None, "user_version", 3)?;
        tx.commit()?;
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used)]
    use super::*;

    #[test]
    fn upgrades_v1_and_v2_keeping_rows() {
        for start in [1, 2] {
            let mut conn = Connection::open_in_memory().unwrap();
            conn.execute_batch(V1).unwrap();
            if start == 2 {
                conn.execute_batch(V2).unwrap();
            }
            conn.pragma_update(None, "user_version", start).unwrap();
            conn.execute_batch(
                "INSERT INTO documents(id, title, created_ms, updated_ms, wrapped_dk, hlc)
                 VALUES ('d', 'T', 1, 1, x'00', 'h');
                 INSERT INTO pages(id, document_id, position, width, height, dpi, ocr_text, hlc)
                 VALUES ('p', 'd', 0, 1, 1, 0, 'chữ', 'h');",
            )
            .unwrap();
            migrate(&mut conn).unwrap();
            let v: i64 = conn.query_row("PRAGMA user_version", [], |r| r.get(0)).unwrap();
            assert_eq!(v, VERSION);
            let (text, ann): (String, Option<Vec<u8>>) = conn
                .query_row(
                    "SELECT ocr_text, annotations FROM pages WHERE id = 'p'",
                    [],
                    |r| Ok((r.get(0)?, r.get(1)?)),
                )
                .unwrap();
            assert_eq!(text, "chữ");
            assert!(ann.is_none());
            let n: i64 = conn
                .query_row("SELECT COUNT(*) FROM signatures", [], |r| r.get(0))
                .unwrap();
            assert_eq!(n, 0);
            // Chạy lại không đổi gì.
            migrate(&mut conn).unwrap();
        }
    }

    #[test]
    fn refuses_newer_schema() {
        let mut conn = Connection::open_in_memory().unwrap();
        conn.pragma_update(None, "user_version", VERSION + 1).unwrap();
        assert!(migrate(&mut conn).is_err());
    }
}
