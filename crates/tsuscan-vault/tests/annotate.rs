//! P7b: lớp chú thích (niêm phong bằng DK, theo trang khi chuyển tài liệu) và chữ ký lưu sẵn (FK bọc bằng MK).
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::assert_is_empty)]

use std::path::PathBuf;

use tsuscan_vault::store::{FILES_DIR, MAX_ANNOTATION_BYTES, MAX_SIGNATURES, NewPage, Vault};
use tsuscan_vault::{Key32, VaultError};

struct TempDir(PathBuf);

impl TempDir {
    fn new(name: &str) -> Self {
        let p = std::env::temp_dir().join(format!("tsuscan-ann-{name}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&p);
        Self(p)
    }
}

impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn key() -> Key32 {
    Key32::from_bytes([9; 32])
}

fn page(image: &[u8]) -> NewPage<'_> {
    NewPage {
        image,
        width: 10,
        height: 10,
        dpi: 0,
        ocr_text: "",
        ocr_blob: None,
    }
}

fn tsf_path(root: &std::path::Path, id: &str) -> PathBuf {
    root.join(FILES_DIR).join(&id[..2]).join(format!("{id}.tsf"))
}

#[test]
fn annotations_roundtrip_follow_moves_and_clear() {
    let dir = TempDir::new("layer");
    let mut v = Vault::create(&dir.0, &key()).unwrap();
    let a = v.create_document("A", None).unwrap();
    let b = v.create_document("B", None).unwrap();
    let p = v.add_page(&a, page(b"img-a")).unwrap();
    assert!(v.page_annotations(&p).unwrap().is_none());

    let layer = br#"{"v":1,"items":[]}"#;
    v.set_page_annotations(&p, Some(layer)).unwrap();
    assert_eq!(v.page_annotations(&p).unwrap().unwrap().as_slice(), layer);

    // Chuyển sang B: lớp được niêm phong lại bằng DK của B, vẫn đọc được.
    v.move_pages(&[&p], &b, None).unwrap();
    assert_eq!(v.page_annotations(&p).unwrap().unwrap().as_slice(), layer);

    // Còn sau khi mở lại kho.
    drop(v);
    let mut v = Vault::open(&dir.0, &key()).unwrap();
    assert_eq!(v.page_annotations(&p).unwrap().unwrap().as_slice(), layer);

    // Rỗng ⇒ xóa lớp.
    v.set_page_annotations(&p, Some(b"")).unwrap();
    assert!(v.page_annotations(&p).unwrap().is_none());

    // Quá lớn ⇒ từ chối.
    let big = vec![b'x'; MAX_ANNOTATION_BYTES + 1];
    assert!(matches!(
        v.set_page_annotations(&p, Some(&big)),
        Err(VaultError::Format(_))
    ));

    // Xóa trang ⇒ không còn đọc được.
    v.set_page_annotations(&p, Some(layer)).unwrap();
    v.delete_page(&p).unwrap();
    assert!(matches!(v.page_annotations(&p), Err(VaultError::NotFound(_))));
}

#[test]
fn signatures_are_encrypted_listed_and_shredded() {
    let dir = TempDir::new("sig");
    let mut v = Vault::create(&dir.0, &key()).unwrap();
    let png = b"\x89PNG fake signature bytes that must not appear in clear".to_vec();
    let id = v.add_signature("  Ký tắt ", &png, 120, 40).unwrap();
    let list = v.list_signatures().unwrap();
    assert_eq!(list.len(), 1);
    assert_eq!(list[0].name, "Ký tắt");
    assert_eq!((list[0].width, list[0].height), (120, 40));
    assert_eq!(v.signature_image(&id).unwrap().as_slice(), png.as_slice());

    // Tệp trên đĩa là bản mã: không chứa bản rõ.
    let disk = std::fs::read(tsf_path(&dir.0, &id)).unwrap();
    assert!(!disk.windows(16).any(|w| w == &png[10..26]));

    v.rename_signature(&id, "Chính").unwrap();
    assert_eq!(v.list_signatures().unwrap()[0].name, "Chính");
    assert!(v.rename_signature(&id, "   ").is_err());

    // Tên/ảnh không hợp lệ.
    assert!(v.add_signature(" ", &png, 1, 1).is_err());
    assert!(v.add_signature("x", b"", 1, 1).is_err());
    assert!(v.add_signature("x", &png, 0, 1).is_err());

    drop(v);
    let mut v = Vault::open(&dir.0, &key()).unwrap();
    assert_eq!(v.signature_image(&id).unwrap().as_slice(), png.as_slice());

    v.delete_signature(&id).unwrap();
    assert!(v.list_signatures().unwrap().is_empty());
    assert!(matches!(v.signature_image(&id), Err(VaultError::NotFound(_))));
    assert!(!tsf_path(&dir.0, &id).exists());
    assert!(v.delete_signature(&id).is_err());
}

#[test]
fn signature_limit_and_tamper_detection() {
    let dir = TempDir::new("siglim");
    let mut v = Vault::create(&dir.0, &key()).unwrap();
    let mut first = String::new();
    for i in 0..MAX_SIGNATURES {
        let id = v.add_signature(&format!("s{i}"), b"png", 1, 1).unwrap();
        if i == 0 {
            first = id;
        }
    }
    assert!(matches!(
        v.add_signature("thừa", b"png", 1, 1),
        Err(VaultError::Format(_))
    ));
    // Sửa 1 byte bản mã ⇒ giải mã thất bại, không trả dữ liệu sai.
    let path = tsf_path(&dir.0, &first);
    let mut bytes = std::fs::read(&path).unwrap();
    let last = bytes.len() - 1;
    bytes[last] ^= 1;
    std::fs::write(&path, bytes).unwrap();
    assert!(v.signature_image(&first).is_err());
}
