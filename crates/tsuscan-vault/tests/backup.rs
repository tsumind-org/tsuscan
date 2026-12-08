//! P8: sao lưu `.tsubak` - xuất ⇒ nhập máy khác khớp từng byte, gộp LWW-HLC, bia mộ, sai mật khẩu/tệp hỏng/mô hình
//! hỏng/hủy ⇒ kho không đổi (`LOCAL_SYNC.md` mục 10).
#![allow(
    clippy::unwrap_used,
    clippy::expect_used,
    clippy::assert_is_empty,
    clippy::case_sensitive_file_extension_comparisons
)]

use std::collections::HashMap;
use std::path::{Path, PathBuf};

use tsuscan_vault::store::backup::{self, CancelToken, Options, Stage};
use tsuscan_vault::store::{DocumentFilter, FILES_DIR, NewPage, Vault};
use tsuscan_vault::{Key32, VaultError};

const PW: &str = "mật khẩu sao lưu 2026";

struct TempDir(PathBuf);

impl TempDir {
    fn new(name: &str) -> Self {
        let p = std::env::temp_dir().join(format!("tsuscan-bak-{name}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&p);
        std::fs::create_dir_all(&p).unwrap();
        Self(p)
    }
    fn path(&self, s: &str) -> PathBuf {
        self.0.join(s)
    }
}

impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn key(b: u8) -> Key32 {
    Key32::from_bytes([b; 32])
}

fn jpeg(seed: u8) -> Vec<u8> {
    let mut v = vec![0xFF, 0xD8, 0xFF, 0xE0];
    v.extend((0..2000u32).map(|i| (i as u8).wrapping_mul(seed)));
    v
}

fn page<'a>(image: &'a [u8], text: &'a str, blob: Option<&'a [u8]>) -> NewPage<'a> {
    NewPage {
        image,
        width: 100,
        height: 140,
        dpi: 300,
        ocr_text: text,
        ocr_blob: blob,
    }
}

fn file_count(root: &Path) -> usize {
    let mut n = 0;
    let mut stack = vec![root.join(FILES_DIR)];
    while let Some(d) = stack.pop() {
        let Ok(rd) = std::fs::read_dir(d) else { continue };
        for e in rd {
            let p = e.unwrap().path();
            if p.is_dir() {
                stack.push(p);
            } else {
                n += 1;
            }
        }
    }
    n
}

/// Chờ qua mili giây hiện tại ⇒ HLC của thiết bị khác chắc chắn lớn hơn.
fn tick() {
    std::thread::sleep(std::time::Duration::from_millis(3));
}

fn opts() -> Options<'static> {
    Options::default()
}

/// Kho mẫu đủ loại bản ghi: thư mục lồng, nhãn, tài liệu nhiều trang (OCR, chú thích), thùng rác, bia mộ tài liệu,
/// bia mộ trang, chữ ký còn + đã xóa.
fn sample(root: &Path) -> (Vault, String) {
    let mut v = Vault::create(root, &key(1)).unwrap();
    let f1 = v.create_folder("Giấy tờ", None).unwrap();
    let f2 = v.create_folder("Nhà đất", Some(&f1)).unwrap();
    let t = v.create_tag("Quan trọng").unwrap();
    let d = v.create_document("Hợp đồng thuê nhà", Some(&f2)).unwrap();
    let (a, b, c) = (jpeg(3), jpeg(5), jpeg(7));
    let p1 = v
        .add_page(&d, page(&a, "Bên A cho thuê", Some(b"{\"boxes\":[]}")))
        .unwrap();
    let p2 = v.add_page(&d, page(&b, "Điều 2", None)).unwrap();
    let p3 = v.add_page(&d, page(&c, "bỏ", None)).unwrap();
    v.delete_page(&p3).unwrap();
    v.set_page_annotations(&p1, Some(b"TSAN-layer-bytes")).unwrap();
    v.set_tag(&d, &t, true).unwrap();
    let _ = p2;
    let trashed = v.create_document("Hóa đơn cũ", None).unwrap();
    v.add_page(&trashed, page(&jpeg(9), "", None)).unwrap();
    v.trash_document(&trashed).unwrap();
    let gone = v.create_document("Đã xóa", None).unwrap();
    v.add_page(&gone, page(&jpeg(11), "x", None)).unwrap();
    v.delete_document(&gone).unwrap();
    v.add_signature("Ký tắt", b"\x89PNG-sig-1", 40, 20).unwrap();
    let s2 = v.add_signature("Ký cũ", b"\x89PNG-sig-2", 40, 20).unwrap();
    v.delete_signature(&s2).unwrap();
    (v, d)
}

fn read_entries(path: &Path, password: Option<&str>) -> Vec<(String, Vec<u8>)> {
    let b = tsubak::read_file(path, backup::APP, password).unwrap();
    b.entries.into_iter().map(|e| (e.path, e.data)).collect()
}

#[test]
fn export_import_reexport_matches_byte_for_byte() {
    let t = TempDir::new("roundtrip");
    let (a, d) = sample(&t.path("a"));
    let out = t.path("a.tsubak");
    let mut seen = Vec::new();
    let mut cb = |p: backup::Progress| seen.push(p.stage);
    let mut o = Options {
        cancel: None,
        progress: Some(&mut cb),
    };
    let m = a.export_backup(&out, Some(PW), &mut o).unwrap();
    assert!(m.encrypted);
    assert!(seen.contains(&Stage::Collect) && seen.contains(&Stage::Write));
    let info = backup::inspect(&out).unwrap();
    assert!(info.encrypted);

    let mut b = Vault::create(&t.path("b"), &key(2)).unwrap();
    let r = b.import_backup(&out, Some(PW), &mut opts()).unwrap();
    assert!(r.added > 0 && r.updated == 0);

    let (ea, eb) = (t.path("a-plain.tsubak"), t.path("b-plain.tsubak"));
    a.export_backup(&ea, None, &mut opts()).unwrap();
    b.export_backup(&eb, None, &mut opts()).unwrap();
    let (xa, xb) = (read_entries(&ea, None), read_entries(&eb, None));
    assert_eq!(xa, xb, "xuất lại từ máy nhập phải khớp từng byte");
    assert!(
        xa.iter()
            .any(|(p, _)| p.starts_with("files/pages/") && p.ends_with(".jpg"))
    );
    assert!(xa.iter().any(|(p, _)| p.starts_with("files/annotations/")));
    assert!(xa.iter().any(|(p, _)| p.starts_with("files/signatures/")));

    // Kho đích đọc được ảnh, chú thích, tìm kiếm, thùng rác, chữ ký.
    let pages = b.list_pages(&d).unwrap();
    assert_eq!(pages.len(), 2);
    assert_eq!(&*b.page_image(&pages[0].id).unwrap(), &jpeg(3)[..]);
    assert_eq!(
        &**b.page_annotations(&pages[0].id).unwrap().unwrap(),
        b"TSAN-layer-bytes"
    );
    assert_eq!(b.page_ocr_blob(&pages[0].id).unwrap().unwrap(), b"{\"boxes\":[]}");
    assert_eq!(b.search("ben a cho thue", 10).unwrap().len(), 1);
    assert_eq!(b.list_trash().unwrap().len(), 1);
    assert_eq!(b.list_signatures().unwrap().len(), 1);
    assert_eq!(b.document_tags(&d).unwrap().len(), 1);
    assert_eq!(file_count(&t.path("b")), file_count(&t.path("a")));

    // Nhập lại lần nữa: không đổi gì.
    let r2 = b.import_backup(&out, Some(PW), &mut opts()).unwrap();
    assert_eq!((r2.added, r2.updated), (0, 0));
}

#[test]
fn wrong_password_corrupt_file_and_bad_model_leave_vault_unchanged() {
    let t = TempDir::new("reject");
    let (a, _) = sample(&t.path("a"));
    let out = t.path("a.tsubak");
    a.export_backup(&out, Some(PW), &mut opts()).unwrap();
    let mut b = Vault::create(&t.path("b"), &key(2)).unwrap();
    b.create_document("Của B", None).unwrap();
    let before = b.count_documents(DocumentFilter::default()).unwrap();

    let e = b
        .import_backup(&out, Some("sai mật khẩu rồi"), &mut opts())
        .unwrap_err();
    assert!(
        matches!(e, VaultError::Backup(tsubak::Error::WrongPassword)),
        "{e:?}"
    );
    let e = b.import_backup(&out, None, &mut opts()).unwrap_err();
    assert!(
        matches!(e, VaultError::Backup(tsubak::Error::WrongPassword)),
        "{e:?}"
    );

    let mut bytes = std::fs::read(&out).unwrap();
    let mid = bytes.len() / 2;
    bytes[mid] ^= 0x55;
    let bad = t.path("hong.tsubak");
    std::fs::write(&bad, &bytes).unwrap();
    assert!(b.import_backup(&bad, Some(PW), &mut opts()).is_err());

    // Mô hình tham chiếu tài liệu không có ⇒ từ chối trước khi đụng kho.
    let json = br#"{"format":"tsuscan-backup","v":1,"folders":[],"documents":[],"tags":[],"document_tags":[],
        "signatures":[],"pages":[{"id":"00000000000000000000000000000001","document_id":"00000000000000000000000000000002",
        "position":0,"width":1,"height":1,"dpi":0,"ocr_text":"","image":null,"ocr":null,"annotations":null,
        "hlc":"0000000000010000000000000000000a","deleted":false}]}"#;
    let raw = tsubak::export(
        backup::APP,
        backup::MODEL_VERSION,
        &[tsubak::Entry {
            path: backup::DATA_PATH.into(),
            data: json.to_vec(),
        }],
        None,
        0,
    )
    .unwrap();
    let crafted = t.path("ref.tsubak");
    std::fs::write(&crafted, raw).unwrap();
    let e = b.import_backup(&crafted, None, &mut opts()).unwrap_err();
    assert!(matches!(e, VaultError::BackupModel(_)), "{e:?}");

    // Tệp của app khác.
    let other = tsubak::export("app-khac", 1, &[], None, 0).unwrap();
    let op = t.path("khac.tsubak");
    std::fs::write(&op, other).unwrap();
    assert!(matches!(
        backup::inspect(&op),
        Err(VaultError::Backup(tsubak::Error::Backup(backup::Fault::WrongApp)))
    ));

    assert_eq!(b.count_documents(DocumentFilter::default()).unwrap(), before);
    assert_eq!(file_count(&t.path("b")), 0);
}

#[test]
fn weak_password_and_cancel_write_nothing() {
    let t = TempDir::new("cancel");
    let (a, _) = sample(&t.path("a"));
    let out = t.path("a.tsubak");
    let e = a.export_backup(&out, Some("ngan"), &mut opts()).unwrap_err();
    assert!(matches!(e, VaultError::Backup(tsubak::Error::WeakPassword)));
    let c = CancelToken::new();
    c.cancel();
    let mut o = Options {
        cancel: Some(c.clone()),
        progress: None,
    };
    let e = a.export_backup(&out, Some(PW), &mut o).unwrap_err();
    assert!(matches!(e, VaultError::Backup(tsubak::Error::Cancelled)));
    assert!(!out.exists());

    a.export_backup(&out, None, &mut opts()).unwrap();
    let mut b = Vault::create(&t.path("b"), &key(2)).unwrap();
    let e = b.import_backup(&out, None, &mut o).unwrap_err();
    assert!(matches!(e, VaultError::Backup(tsubak::Error::Cancelled)));
    assert_eq!(b.count_documents(DocumentFilter::default()).unwrap(), 0);
    assert_eq!(file_count(&t.path("b")), 0);
}

#[test]
fn merge_keeps_larger_hlc_in_both_directions() {
    let t = TempDir::new("lww");
    let (mut a, d) = sample(&t.path("a"));
    let ab = t.path("a1.tsubak");
    a.export_backup(&ab, None, &mut opts()).unwrap();
    let mut b = Vault::create(&t.path("b"), &key(2)).unwrap();
    b.import_backup(&ab, None, &mut opts()).unwrap();

    // A sửa trước, B sửa sau ⇒ B thắng ở cả hai máy.
    a.update_document(&d, Some("Tên A"), None).unwrap();
    tick();
    b.update_document(&d, Some("Tên B"), None).unwrap();
    a.export_backup(&ab, None, &mut opts()).unwrap();
    let r = b.import_backup(&ab, None, &mut opts()).unwrap();
    assert!(r.kept > 0);
    assert_eq!(b.document(&d).unwrap().title, "Tên B");
    let bb = t.path("b1.tsubak");
    b.export_backup(&bb, None, &mut opts()).unwrap();
    let r = a.import_backup(&bb, None, &mut opts()).unwrap();
    assert!(r.updated > 0);
    assert_eq!(a.document(&d).unwrap().title, "Tên B");

    // Trang chuyển sang tài liệu mới ở B ⇒ A nhận đúng tài liệu và đọc được ảnh (mã hóa lại bằng DK đích).
    tick();
    let d2 = b.create_document("Phụ lục", None).unwrap();
    let pid = b.list_pages(&d).unwrap()[1].id.clone();
    b.move_pages(&[&pid], &d2, None).unwrap();
    b.export_backup(&bb, None, &mut opts()).unwrap();
    a.import_backup(&bb, None, &mut opts()).unwrap();
    assert_eq!(a.list_pages(&d).unwrap().len(), 1);
    let moved = a.list_pages(&d2).unwrap();
    assert_eq!(moved.len(), 1);
    assert_eq!(&*a.page_image(&moved[0].id).unwrap(), &jpeg(5)[..]);
    assert_eq!(file_count(&t.path("a")), file_count(&t.path("b")));

    // Ghi cục bộ sau khi nhập luôn có HLC lớn hơn mọi HLC đã thấy.
    a.update_document(&d, Some("Sau nhập"), None).unwrap();
    a.export_backup(&ab, None, &mut opts()).unwrap();
    b.import_backup(&ab, None, &mut opts()).unwrap();
    assert_eq!(b.document(&d).unwrap().title, "Sau nhập");
}

#[test]
fn tombstones_win_newer_and_are_never_resurrected() {
    let t = TempDir::new("tomb");
    let (mut a, d) = sample(&t.path("a"));
    let ab = t.path("a.tsubak");
    a.export_backup(&ab, None, &mut opts()).unwrap();
    let mut b = Vault::create(&t.path("b"), &key(2)).unwrap();
    b.import_backup(&ab, None, &mut opts()).unwrap();

    // B xóa hẳn; A sửa SAU đó ⇒ nhập A vào B không hồi sinh.
    b.delete_document(&d).unwrap();
    tick();
    a.update_document(&d, Some("Sửa muộn"), None).unwrap();
    a.export_backup(&ab, None, &mut opts()).unwrap();
    b.import_backup(&ab, None, &mut opts()).unwrap();
    assert!(b.document(&d).is_err());
    assert!(b.list_pages(&d).unwrap().is_empty());

    // Bia mộ tài liệu của B cũ hơn bản đổi tên của A ⇒ A giữ tài liệu (LWW theo từng bản ghi). Bia mộ TRANG của B mới
    // hơn mọi lần sửa trang ở A ⇒ trang bị xóa hẳn ở A, kể cả tệp ảnh trên đĩa (ý định xóa giấy tờ D3 được ưu tiên).
    let bb = t.path("b.tsubak");
    b.export_backup(&bb, None, &mut opts()).unwrap();
    let before = file_count(&t.path("a"));
    a.import_backup(&bb, None, &mut opts()).unwrap();
    assert_eq!(a.document(&d).unwrap().title, "Sửa muộn");
    assert_eq!(a.list_pages(&d).unwrap().len(), 0);
    assert_eq!(
        file_count(&t.path("a")),
        before - 2,
        "2 ảnh trang bị xóa hẳn khỏi đĩa"
    );

    // Máy C nhận A rồi xóa tài liệu SAU bản đổi tên ⇒ A nhận bia mộ tài liệu.
    let mut c = Vault::create(&t.path("c"), &key(3)).unwrap();
    a.export_backup(&ab, None, &mut opts()).unwrap();
    c.import_backup(&ab, None, &mut opts()).unwrap();
    tick();
    c.delete_document(&d).unwrap();
    let cb = t.path("c.tsubak");
    c.export_backup(&cb, None, &mut opts()).unwrap();
    a.import_backup(&cb, None, &mut opts()).unwrap();
    assert!(a.document(&d).is_err());
    assert_eq!(a.search("sua muon", 10).unwrap().len(), 0);
}

#[test]
fn fuzz_hook_rejects_extra_and_aliased_files() {
    let json = br#"{"format":"tsuscan-backup","v":1,"folders":[],"documents":[{"id":"00000000000000000000000000000002",
        "folder_id":null,"title":"t","created_ms":0,"updated_ms":0,"trashed_ms":null,
        "hlc":"0000000000010000000000000000000a","deleted":false}],"tags":[],"document_tags":[],"signatures":[],
        "pages":[{"id":"00000000000000000000000000000001","document_id":"00000000000000000000000000000002",
        "position":0,"width":1,"height":1,"dpi":0,"ocr_text":"","image":"files/pages/00000000000000000000000000000001.jpg",
        "ocr":null,"annotations":null,"hlc":"0000000000010000000000000000000a","deleted":false}]}"#;
    let mut files = HashMap::from([(
        "files/pages/00000000000000000000000000000001.jpg".to_owned(),
        10usize,
    )]);
    assert!(backup::fuzzing::parse_and_validate(json, &files).is_ok());
    files.insert("files/thua.bin".into(), 1);
    assert!(backup::fuzzing::parse_and_validate(json, &files).is_err());
    let alias = String::from_utf8_lossy(json).replace(".jpg\"", ".png\"");
    files.remove("files/thua.bin");
    assert!(backup::fuzzing::parse_and_validate(alias.as_bytes(), &files).is_err());
    let path_escape = String::from_utf8_lossy(json).replace("files/pages/0", "../pages/0");
    assert!(backup::fuzzing::parse_and_validate(path_escape.as_bytes(), &files).is_err());
}

fn h(millis: u64, node: u64) -> String {
    tsuscan_vault::hlc::Hlc {
        millis,
        counter: 0,
        node,
    }
    .encode()
}

fn folder(id: usize, parent: Option<usize>, hlc: &str) -> backup::FolderRow {
    backup::FolderRow {
        id: format!("{id:032x}"),
        parent_id: parent.map(|p| format!("{p:032x}")),
        name: format!("t{id}"),
        hlc: hlc.to_owned(),
        deleted: false,
    }
}

fn model(folders: Vec<backup::FolderRow>) -> backup::Model {
    backup::Model {
        format: backup::MODEL_FORMAT.to_owned(),
        v: backup::MODEL_VERSION,
        folders,
        documents: Vec::new(),
        pages: Vec::new(),
        tags: Vec::new(),
        document_tags: Vec::new(),
        signatures: Vec::new(),
    }
}

fn now_ms() -> u64 {
    tsuscan_vault::hlc::wall_now_ms()
}

#[test]
fn folder_cycle_from_lww_is_broken_not_rejected() {
    let t = TempDir::new("cycle");
    let mut v = Vault::create(&t.path("v"), &key(1)).unwrap();
    let base = now_ms() - 60_000;
    // Máy này: Y (1) nằm trong X (2), bản sửa của Y mới hơn.
    v.merge_model(
        &model(vec![
            folder(2, None, &h(base, 9)),
            folder(1, Some(2), &h(base + 20, 9)),
        ]),
        &HashMap::new(),
        &mut opts(),
    )
    .unwrap();
    // Tệp từ máy khác: X chuyển vào Y (mới hơn bản X ở đây), Y ở gốc (cũ hơn bản Y ở đây) ⇒ gộp từng dòng tạo vòng.
    let r = v
        .merge_model(
            &model(vec![
                folder(2, Some(1), &h(base + 30, 7)),
                folder(1, None, &h(base + 10, 7)),
            ]),
            &HashMap::new(),
            &mut opts(),
        )
        .unwrap();
    assert_eq!((r.updated, r.kept), (1, 1));
    assert_eq!(r.cycles_broken, 1, "đúng một thư mục bị tách để phá vòng");
    let fs: HashMap<String, Option<String>> = v
        .list_folders()
        .unwrap()
        .into_iter()
        .map(|f| (f.id, f.parent_id))
        .collect();
    // Lần chuyển muộn nhất (X vào Y) thua: X lên gốc, Y vẫn trong X.
    assert_eq!(fs[&format!("{:032x}", 2)], None);
    assert_eq!(fs[&format!("{:032x}", 1)], Some(format!("{:032x}", 2)));
    // X mang HLC mới ⇒ thiết bị khác nhận cùng kết quả; ghi sau đó vẫn lớn hơn.
    let out = t.path("v.tsubak");
    v.export_backup(&out, None, &mut opts()).unwrap();
    let json = read_entries(&out, None)
        .into_iter()
        .find(|e| e.0 == backup::DATA_PATH)
        .unwrap()
        .1;
    let m = backup::parse_model(&json).unwrap();
    let x = m.folders.iter().find(|f| f.id == format!("{:032x}", 2)).unwrap();
    assert!(x.hlc > h(base + 30, 7));
}

#[test]
fn deep_folder_chain_merges_in_linear_time() {
    let t = TempDir::new("chain");
    let mut v = Vault::create(&t.path("v"), &key(1)).unwrap();
    let stamp = h(now_ms() - 1000, 7);
    let n = 30_000;
    let rows = (0..n).map(|i| folder(i, i.checked_sub(1), &stamp)).collect();
    let started = std::time::Instant::now();
    let r = v.merge_model(&model(rows), &HashMap::new(), &mut opts()).unwrap();
    assert_eq!(r.added, n as u64);
    // Cách cũ (đi lại chuỗi cha từ mọi thư mục) cần ~4,5·10⁸ bước ở đây.
    assert!(started.elapsed() < std::time::Duration::from_secs(60));
}

#[test]
fn future_hlc_and_oversized_file_are_rejected_before_touching_vault() {
    let t = TempDir::new("limits");
    let mut v = Vault::create(&t.path("v"), &key(1)).unwrap();
    let far = h(now_ms() + 3_600_000, 7);
    let e = v
        .merge_model(&model(vec![folder(1, None, &far)]), &HashMap::new(), &mut opts())
        .unwrap_err();
    assert!(matches!(e, VaultError::ClockDrift));
    assert!(v.list_folders().unwrap().is_empty());

    // Mục khai lớn hơn trần của loại tệp ⇒ từ chối ở `begin`, trước byte đầu (chặn bom nén), không để lại tệp tạm.
    let big = t.path("big.tsubak");
    let raw = tsubak::export(
        backup::APP,
        backup::MODEL_VERSION,
        &[tsubak::Entry {
            path: "files/signatures/00000000000000000000000000000001.png".into(),
            data: vec![0u8; tsuscan_vault::store::MAX_SIGNATURE_BYTES + 1],
        }],
        None,
        0,
    )
    .unwrap();
    std::fs::write(&big, raw).unwrap();
    let e = v.import_backup(&big, None, &mut opts()).unwrap_err();
    assert!(
        matches!(
            e,
            VaultError::Backup(tsubak::Error::Backup(tsubak::Fault::TooLarge))
        ),
        "{e:?}"
    );

    // Đường dẫn lạ ⇒ lỗi mô hình (không phải lỗi vào/ra chung).
    let odd = t.path("odd.tsubak");
    let raw = tsubak::export(
        backup::APP,
        backup::MODEL_VERSION,
        &[tsubak::Entry {
            path: "khac/x.bin".into(),
            data: vec![1, 2, 3],
        }],
        None,
        0,
    )
    .unwrap();
    std::fs::write(&odd, raw).unwrap();
    let e = v.import_backup(&odd, None, &mut opts()).unwrap_err();
    assert!(matches!(e, VaultError::BackupModel(_)), "{e:?}");
    assert_eq!(staging_count(&t.path("v")), 0, "thư mục tạm phải được xóa");
}

/// Số thư mục tạm của lần nhập còn sót.
fn staging_count(root: &Path) -> usize {
    std::fs::read_dir(root.join(backup::STAGING_DIR)).map_or(0, Iterator::count)
}

#[test]
fn import_leaves_no_staging_and_reports_cycles() {
    let t = TempDir::new("staging");
    let (a, _) = sample(&t.path("a"));
    let out = t.path("a.tsubak");
    a.export_backup(&out, Some(PW), &mut opts()).unwrap();
    let mut b = Vault::create(&t.path("b"), &key(2)).unwrap();
    let r = b.import_backup(&out, Some(PW), &mut opts()).unwrap();
    assert_eq!(r.cycles_broken, 0);
    assert_eq!(staging_count(&t.path("b")), 0);
    // Sai mật khẩu giữa chừng cũng không để lại thư mục tạm.
    let mut c = Vault::create(&t.path("c"), &key(3)).unwrap();
    assert!(
        c.import_backup(&out, Some("mat-khau-sai-hoan-toan"), &mut opts())
            .is_err()
    );
    assert_eq!(staging_count(&t.path("c")), 0);
}

#[test]
fn sweep_removes_only_unreferenced_old_files() {
    let t = TempDir::new("sweep");
    let (v, _) = sample(&t.path("v"));
    let before = file_count(&t.path("v"));
    assert!(before > 0);
    // Tệp mồ côi giả (không có bản ghi) + thư mục tạm sót của lần nhập bị cắt ngang.
    let orphan = t
        .path("v")
        .join(FILES_DIR)
        .join("ff")
        .join("ffffffffffffffffffffffffffffffff.tsf");
    std::fs::create_dir_all(orphan.parent().unwrap()).unwrap();
    std::fs::write(&orphan, b"rac").unwrap();
    std::fs::create_dir_all(t.path("v").join(backup::STAGING_DIR).join("cu")).unwrap();
    // Tuổi tối thiểu chưa tới ⇒ không xóa gì (tệp có thể thuộc giao dịch đang chạy).
    assert_eq!(v.sweep_orphans(std::time::Duration::from_secs(3600)).unwrap(), 0);
    assert!(orphan.exists());
    // Đủ tuổi ⇒ chỉ xóa rác, mọi tệp đang dùng còn nguyên và đọc được.
    assert_eq!(v.sweep_orphans(std::time::Duration::ZERO).unwrap(), 2);
    assert!(!orphan.exists());
    assert_eq!(file_count(&t.path("v")), before);
    let out = t.path("v.tsubak");
    v.export_backup(&out, Some(PW), &mut opts()).unwrap();
}

#[test]
fn vault_refuses_values_a_backup_could_not_restore() {
    // "Kho xuất được thì nhập lại được": mọi trần của bộ nhập cũng áp khi ghi vào kho.
    let t = TempDir::new("caps");
    let (mut v, d) = sample(&t.path("v"));
    let long = "a".repeat(tsuscan_vault::store::MAX_NAME_BYTES + 1);
    assert!(v.create_folder(&long, None).is_err());
    assert!(v.create_tag(&long).is_err());
    assert!(v.create_document(&long, None).is_err());
    let big = vec![0u8; tsuscan_vault::store::MAX_OCR_BLOB_BYTES + 1];
    assert!(v.add_page(&d, page(&jpeg(11), "", Some(&big))).is_err());
    let p = v.list_pages(&d).unwrap()[0].id.clone();
    assert!(v.set_page_ocr(&p, "", Some(&big)).is_err());
    let text = "x".repeat(tsuscan_vault::store::MAX_OCR_TEXT_BYTES + 1);
    assert!(v.set_page_ocr(&p, &text, None).is_err());
    // Kho vẫn xuất + nhập lại được.
    let out = t.path("v.tsubak");
    v.export_backup(&out, Some(PW), &mut opts()).unwrap();
    let mut b = Vault::create(&t.path("b"), &key(2)).unwrap();
    b.import_backup(&out, Some(PW), &mut opts()).unwrap();
}
