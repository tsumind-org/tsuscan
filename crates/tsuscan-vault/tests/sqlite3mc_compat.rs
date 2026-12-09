//! Tương thích ngược định dạng tệp SQLite3MC: CSDL do bản SQLite3MC cũ tạo phải mở được bằng bản đang biên dịch.
//!
//! Tệp mẫu `testdata/sqlite3mc/*.mcdb` (đuôi riêng: `.gitignore` chặn `*.db`) sinh bằng khoá GIẢ cố định (không bảo vệ dữ liệu thật) qua
//! `TSUSCAN_SINH_MAU_MC=<tên tệp> cargo test -p tsuscan-vault --test sqlite3mc_compat -- --ignored sinh_mau`,
//! chạy với bản `sqlite3mc-src` cần lưu mốc. Nâng `sqlite3mc-src` ⇒ giữ mọi tệp cũ, chỉ thêm tệp mới.
#![allow(clippy::unwrap_used)]
use rusqlite::Connection;
use std::path::PathBuf;

/// Khoá GIẢ cố định của tệp mẫu (công khai, chỉ dùng cho test).
const KHOA_MAU: &str = "a0b1c2d3e4f5061728394a5b6c7d8e9fa0b1c2d3e4f5061728394a5b6c7d8e9f";
const CHU_MAU: &str = "hopdongthuenhamauso7";

fn thu_muc_mau() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../testdata/sqlite3mc")
}

fn mo(path: &std::path::Path, khoa: &str) -> Connection {
    let c = Connection::open(path).unwrap();
    c.pragma_update(None, "hexkey", khoa).unwrap();
    c
}

#[test]
#[ignore = "chỉ chạy tay để sinh tệp mẫu"]
fn sinh_mau() {
    let ten = std::env::var("TSUSCAN_SINH_MAU_MC").unwrap();
    std::fs::create_dir_all(thu_muc_mau()).unwrap();
    let path = thu_muc_mau().join(ten);
    assert!(!path.exists(), "không ghi đè tệp mẫu đã có");
    let c = mo(&path, KHOA_MAU);
    assert_eq!(
        c.query_row("PRAGMA cipher", [], |r| r.get::<_, String>(0))
            .unwrap(),
        "chacha20"
    );
    c.execute_batch(&format!(
        "PRAGMA journal_mode = DELETE;
         CREATE TABLE ghi(id INTEGER PRIMARY KEY, noi_dung TEXT NOT NULL, du_lieu BLOB);
         CREATE VIRTUAL TABLE tim USING fts5(x, tokenize = 'unicode61 remove_diacritics 0');
         INSERT INTO tim VALUES ('{CHU_MAU}');"
    ))
    .unwrap();
    for i in 0..200_i64 {
        c.execute(
            "INSERT INTO ghi(id, noi_dung, du_lieu) VALUES (?1, ?2, zeroblob(512))",
            (i, format!("{CHU_MAU}-{i}")),
        )
        .unwrap();
    }
}

#[test]
fn mo_duoc_moi_tep_mau_cu() {
    let mut so_tep = 0;
    for muc in std::fs::read_dir(thu_muc_mau()).unwrap() {
        let path = muc.unwrap().path();
        if path.extension().is_none_or(|e| e != "mcdb") {
            continue;
        }
        so_tep += 1;
        let raw = std::fs::read(&path).unwrap();
        assert!(!raw.starts_with(b"SQLite format 3"), "{path:?} không được mã hoá");
        assert!(!raw.windows(CHU_MAU.len()).any(|w| w == CHU_MAU.as_bytes()));

        // Mở bằng bản sao để test không sửa tệp mẫu trong repo.
        let tam = std::env::temp_dir().join(format!("tsuscan-mc-compat-{}-{so_tep}.db", std::process::id()));
        std::fs::copy(&path, &tam).unwrap();
        {
            let c = mo(&tam, KHOA_MAU);
            assert_eq!(
                c.query_row("PRAGMA cipher", [], |r| r.get::<_, String>(0))
                    .unwrap(),
                "chacha20",
                "{path:?}"
            );
            assert_eq!(
                c.query_row("PRAGMA integrity_check", [], |r| r.get::<_, String>(0))
                    .unwrap(),
                "ok",
                "{path:?}"
            );
            let n: i64 = c.query_row("SELECT count(*) FROM ghi", [], |r| r.get(0)).unwrap();
            assert_eq!(n, 200, "{path:?}");
            let hit: i64 = c
                .query_row("SELECT count(*) FROM tim WHERE tim MATCH ?1", [CHU_MAU], |r| {
                    r.get(0)
                })
                .unwrap();
            assert_eq!(hit, 1, "{path:?}");
            // Ghi tiếp bằng bản mới rồi đọc lại.
            c.execute("INSERT INTO ghi(id, noi_dung) VALUES (1000, 'moi')", [])
                .unwrap();
        }
        let c = mo(&tam, KHOA_MAU);
        let n: i64 = c.query_row("SELECT count(*) FROM ghi", [], |r| r.get(0)).unwrap();
        assert_eq!(n, 201);
        drop(c);
        // Sai khoá ⇒ không đọc được.
        let sai = mo(&tam, &KHOA_MAU.replacen('a', "b", 1));
        assert!(
            sai.query_row("SELECT count(*) FROM ghi", [], |r| r.get::<_, i64>(0))
                .is_err()
        );
        drop(sai);
        std::fs::remove_file(&tam).unwrap();
    }
    assert!(so_tep >= 1, "thiếu tệp mẫu trong testdata/sqlite3mc");
}
