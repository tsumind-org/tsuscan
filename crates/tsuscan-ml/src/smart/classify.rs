//! Nhận diện loại giấy tờ từ chữ OCR + gợi ý tên tài liệu.
//!
//! Luật từ khóa có trọng số trên chữ đã bỏ dấu (OCR hay sai dấu, không hay sai chữ cái) - đủ cho các loại giấy tờ
//! phổ biến ở Việt Nam, giải thích được, không cần mô hình. Ngưỡng chọn bảo thủ: không chắc ⇒ [`DocKind::Unknown`]
//! (đặt tên theo dòng đầu), vì gắn nhầm "CCCD" cho hợp đồng tệ hơn không gắn gì.

use super::{bounded, fold, vcard};

/// Loại giấy tờ nhận diện được.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum DocKind {
    /// Căn cước / căn cước công dân / chứng minh nhân dân.
    CitizenId,
    /// Hộ chiếu.
    Passport,
    /// Giấy phép lái xe.
    DriverLicense,
    /// Hóa đơn (GTGT, bán hàng, biên lai).
    Invoice,
    /// Hợp đồng.
    Contract,
    /// Danh thiếp.
    BusinessCard,
    /// Không đủ chắc chắn.
    Unknown,
}

/// Kết quả nhận diện.
#[derive(Debug, Clone, PartialEq)]
pub struct Classification {
    /// Loại thắng.
    pub kind: DocKind,
    /// Độ tin 0..1 (điểm loại thắng so với ngưỡng chắc chắn).
    pub confidence: f32,
}

/// Gợi ý để app ghép tên tài liệu theo ngôn ngữ giao diện ("<loại> - <chủ thể> - <ngày>").
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct TitleHint {
    /// Chủ thể: họ tên (giấy tờ tùy thân, danh thiếp), bên bán (hóa đơn), tiêu đề (hợp đồng, loại khác).
    pub subject: Option<String>,
    /// Ngày trên giấy tờ, dạng ISO `YYYY-MM-DD`.
    pub date: Option<String>,
}

/// Điểm tối thiểu để nhận một loại; điểm >= `SURE` ⇒ tin cậy 1,0.
const MIN_SCORE: u32 = 4;
const SURE: u32 = 8;
/// Độ dài tối đa của chủ thể trong tên gợi ý (ký tự).
const MAX_SUBJECT: usize = 60;

/// (loại, từ khóa đã bỏ dấu, điểm).
const KEYWORDS: &[(DocKind, &str, u32)] = &[
    (DocKind::CitizenId, "can cuoc", 4),
    (DocKind::CitizenId, "chung minh nhan dan", 5),
    (DocKind::CitizenId, "citizen identity", 4),
    (DocKind::CitizenId, "identity card", 4),
    (DocKind::CitizenId, "so dinh danh", 3),
    (DocKind::CitizenId, "noi thuong tru", 2),
    (DocKind::CitizenId, "place of residence", 2),
    (DocKind::CitizenId, "que quan", 2),
    (DocKind::CitizenId, "dac diem nhan dang", 3),
    (DocKind::Passport, "ho chieu", 5),
    (DocKind::Passport, "passport", 5),
    (DocKind::Passport, "p<vnm", 6),
    (DocKind::DriverLicense, "giay phep lai xe", 6),
    (DocKind::DriverLicense, "driver's license", 6),
    (DocKind::DriverLicense, "driver license", 6),
    (DocKind::Invoice, "hoa don", 4),
    (DocKind::Invoice, "invoice", 4),
    (DocKind::Invoice, "bien lai", 4),
    (DocKind::Invoice, "ma so thue", 2),
    (DocKind::Invoice, "tong cong", 2),
    (DocKind::Invoice, "tong tien", 2),
    (DocKind::Invoice, "thanh tien", 2),
    (DocKind::Invoice, "don gia", 2),
    (DocKind::Invoice, "gtgt", 2),
    (DocKind::Invoice, "thue suat", 2),
    (DocKind::Contract, "hop dong", 4),
    (DocKind::Contract, "contract", 3),
    (DocKind::Contract, "ben a", 2),
    (DocKind::Contract, "ben b", 2),
    (DocKind::Contract, "dieu 1", 2),
    (DocKind::Contract, "can cu", 1),
    (DocKind::Contract, "dai dien", 1),
];

/// Nhận diện loại giấy tờ.
#[must_use]
pub fn classify(text: &str) -> Classification {
    let text = bounded(text);
    let folded = fold(text);
    let mut scores: Vec<(DocKind, u32)> = Vec::new();
    let mut add = |kind: DocKind, s: u32| match scores.iter_mut().find(|(k, _)| *k == kind) {
        Some((_, v)) => *v += s,
        None => scores.push((kind, s)),
    };
    for &(kind, kw, s) in KEYWORDS {
        if folded.contains(kw) {
            add(kind, s);
        }
    }
    // Số định danh 12 chữ số (CCCD) / 9 chữ số (CMND) đứng riêng.
    if digit_runs(&folded).any(|n| n == 12) {
        add(DocKind::CitizenId, 2);
    }
    // Danh thiếp: ngắn, có cách liên lạc, không phải văn bản dài.
    let lines = text.lines().filter(|l| !l.trim().is_empty()).count();
    if text.chars().count() <= 600 && lines <= 16 {
        let c = vcard::parse_business_card(text);
        let mut s = 0;
        if !c.emails.is_empty() {
            s += 3;
        }
        if !c.phones.is_empty() {
            s += 3;
        }
        if !c.urls.is_empty() {
            s += 1;
        }
        if s >= 3 {
            add(DocKind::BusinessCard, s);
        }
    }
    // Loại thắng: điểm cao nhất; hòa ⇒ theo thứ tự KEYWORDS (tùy thân trước) - ổn định, không phụ thuộc HashMap.
    let best = scores
        .iter()
        .copied()
        .fold(None::<(DocKind, u32)>, |acc, cur| match acc {
            Some(a) if a.1 >= cur.1 => Some(a),
            _ => Some(cur),
        });
    match best {
        Some((kind, s)) if s >= MIN_SCORE => Classification {
            kind,
            confidence: (s.min(SURE) as f32) / SURE as f32,
        },
        _ => Classification {
            kind: DocKind::Unknown,
            confidence: 0.0,
        },
    }
}

/// Gợi ý chủ thể + ngày cho tên tài liệu theo `kind` (thường lấy từ [`classify`] hoặc chế độ quét).
#[must_use]
pub fn suggest_title(text: &str, kind: DocKind) -> TitleHint {
    let text = bounded(text);
    let subject = match kind {
        DocKind::CitizenId | DocKind::Passport | DocKind::DriverLicense => {
            labelled_value(text, &["ho va ten", "ho ten", "full name", "name"]).map(|v| v.to_uppercase())
        }
        DocKind::Invoice => labelled_value(text, &["don vi ban hang", "ten don vi", "nguoi ban", "seller"]),
        DocKind::Contract => text
            .lines()
            .map(str::trim)
            .find(|l| fold(l).contains("hop dong") || fold(l).contains("contract"))
            .map(str::to_owned),
        DocKind::BusinessCard => vcard::parse_business_card(text).name,
        DocKind::Unknown => first_title_line(text),
    }
    .map(|s| clip(&s))
    .filter(|s| !s.is_empty());
    let date = match kind {
        DocKind::BusinessCard => None,
        _ => find_date(text),
    };
    TitleHint { subject, date }
}

/// Các dãy chữ số liên tiếp (độ dài) trong chuỗi.
fn digit_runs(s: &str) -> impl Iterator<Item = usize> + '_ {
    s.split(|c: char| !c.is_ascii_digit())
        .map(str::len)
        .filter(|&n| n > 0)
}

/// Giá trị sau nhãn: "Họ và tên / Full name: NGUYỄN VĂN A" hoặc nhãn ở một dòng, giá trị ở dòng kế.
fn labelled_value(text: &str, labels: &[&str]) -> Option<String> {
    let lines: Vec<&str> = text.lines().map(str::trim).collect();
    for (i, line) in lines.iter().enumerate() {
        let f = fold(line);
        if !labels
            .iter()
            .any(|l| f.starts_with(l) || f.contains(&format!("/ {l}")) || f.contains(&format!("/{l}")))
        {
            continue;
        }
        if let Some((_, v)) = line.split_once(':') {
            let v = v.trim();
            if letters(v) >= 2 {
                return Some(v.to_owned());
            }
        }
        if let Some(next) = lines.get(i + 1)
            && letters(next) >= 2
            && !next.contains(':')
        {
            return Some((*next).to_owned());
        }
    }
    None
}

/// Dòng đầu trông như tiêu đề: >= 3 chữ cái, >= 60% là chữ cái/khoảng trắng.
fn first_title_line(text: &str) -> Option<String> {
    text.lines().map(str::trim).find_map(|l| {
        let n = l.chars().count();
        let ok = (4..=120).contains(&n)
            && letters(l) >= 3
            && l.chars()
                .filter(|c| c.is_alphabetic() || c.is_whitespace())
                .count()
                * 10
                >= n * 6;
        ok.then(|| l.to_owned())
    })
}

fn letters(s: &str) -> usize {
    s.chars().filter(|c| c.is_alphabetic()).count()
}

/// Cắt về [`MAX_SUBJECT`] ký tự, bỏ ký tự điều khiển và ký tự cấm trong tên tệp khi xuất.
fn clip(s: &str) -> String {
    let cleaned: String = s
        .chars()
        .filter(|c| !c.is_control() && !matches!(c, '/' | '\\' | ':' | '*' | '?' | '"' | '<' | '>' | '|'))
        .collect();
    let cleaned = cleaned.split_whitespace().collect::<Vec<_>>().join(" ");
    match cleaned.char_indices().nth(MAX_SUBJECT) {
        Some((i, _)) => cleaned[..i].trim_end().to_owned(),
        None => cleaned,
    }
}

/// Ngày đầu tiên hợp lệ: `dd/mm/yyyy`, `dd-mm-yyyy`, `dd.mm.yyyy` hoặc "ngày dd tháng mm năm yyyy".
fn find_date(text: &str) -> Option<String> {
    let f = fold(text);
    let toks: Vec<&str> = f
        .split(|c: char| !(c.is_ascii_alphanumeric() || matches!(c, '/' | '-' | '.')))
        .filter(|t| !t.is_empty())
        .collect();
    for (i, t) in toks.iter().enumerate() {
        let parts: Vec<&str> = t.split(['/', '-', '.']).collect();
        if let [d, m, y] = parts[..]
            && let Some(iso) = iso_date(d, m, y)
        {
            return Some(iso);
        }
        if *t == "ngay"
            && let [d, "thang", m, "nam", y, ..] = toks.get(i + 1..).unwrap_or_default()
            && let Some(iso) = iso_date(d, m, y)
        {
            return Some(iso);
        }
    }
    None
}

fn iso_date(d: &str, m: &str, y: &str) -> Option<String> {
    if d.len() > 2 || m.len() > 2 || y.len() != 4 {
        return None;
    }
    let (d, m, y): (u32, u32, u32) = (d.parse().ok()?, m.parse().ok()?, y.parse().ok()?);
    let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    let days = match m {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 if leap => 29,
        2 => 28,
        _ => return None,
    };
    ((1900..=2200).contains(&y) && (1..=days).contains(&d)).then(|| format!("{y:04}-{m:02}-{d:02}"))
}

#[cfg(test)]
mod tests {
    use super::*;

    const CCCD: &str = "CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM\nCĂN CƯỚC CÔNG DÂN\nCitizen Identity Card\n\
        Số / No.: 001099012345\nHọ và tên / Full name:\nNguyễn Văn Mẫu\nNgày sinh / Date of birth: 01/02/1999";

    #[test]
    fn cccd() {
        let c = classify(CCCD);
        assert_eq!(c.kind, DocKind::CitizenId);
        assert!((c.confidence - 1.0).abs() < f32::EPSILON);
        let t = suggest_title(CCCD, c.kind);
        assert_eq!(t.subject.as_deref(), Some("NGUYỄN VĂN MẪU"));
        assert_eq!(t.date.as_deref(), Some("1999-02-01"));
    }

    #[test]
    fn cccd_ocr_mat_dau() {
        // OCR sai/mất dấu vẫn nhận ra.
        let c = classify("CAN CUOC CONG DAN\nHo va ten: TRAN THI B\n012345678901");
        assert_eq!(c.kind, DocKind::CitizenId);
        let t = suggest_title("CAN CUOC CONG DAN\nHo va ten: TRAN THI B", c.kind);
        assert_eq!(t.subject.as_deref(), Some("TRAN THI B"));
    }

    #[test]
    fn hoa_don() {
        let t = "HÓA ĐƠN GIÁ TRỊ GIA TĂNG\nNgày 15 tháng 3 năm 2026\nĐơn vị bán hàng: CÔNG TY TNHH MẪU\n\
            Mã số thuế: 0101234567\nThành tiền 100.000\nTổng cộng tiền thanh toán: 108.000";
        let c = classify(t);
        assert_eq!(c.kind, DocKind::Invoice);
        let h = suggest_title(t, c.kind);
        assert_eq!(h.subject.as_deref(), Some("CÔNG TY TNHH MẪU"));
        assert_eq!(h.date.as_deref(), Some("2026-03-15"));
    }

    #[test]
    fn hop_dong() {
        let t = "CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM\nĐộc lập - Tự do - Hạnh phúc\nHỢP ĐỒNG THUÊ NHÀ\n\
            Căn cứ Bộ luật Dân sự\nBÊN A (Bên cho thuê): ...\nBÊN B (Bên thuê): ...\nĐiều 1. Đối tượng";
        let c = classify(t);
        assert_eq!(c.kind, DocKind::Contract);
        assert_eq!(
            suggest_title(t, c.kind).subject.as_deref(),
            Some("HỢP ĐỒNG THUÊ NHÀ")
        );
    }

    #[test]
    fn danh_thiep() {
        let t = "Lê Văn Mẫu\nGiám đốc\nCông ty Ví Dụ\nĐT: 0912 345 678\nlevm@example.com\nwww.example.com";
        let c = classify(t);
        assert_eq!(c.kind, DocKind::BusinessCard);
        assert_eq!(suggest_title(t, c.kind).subject.as_deref(), Some("Lê Văn Mẫu"));
    }

    #[test]
    fn khong_chac_thi_unknown() {
        let t = "Ghi chú họp nhóm\n- việc 1\n- việc 2";
        let c = classify(t);
        assert_eq!(c.kind, DocKind::Unknown);
        assert_eq!(
            suggest_title(t, c.kind).subject.as_deref(),
            Some("Ghi chú họp nhóm")
        );
        assert_eq!(classify("").kind, DocKind::Unknown);
    }

    #[test]
    fn ngay_khong_hop_le_bi_bo() {
        assert_eq!(
            find_date("31/02/2026 rồi 29/02/2024"),
            Some("2024-02-29".to_owned())
        );
        assert_eq!(find_date("1/13/2026"), None);
        assert_eq!(
            find_date("ngày 5 tháng 9 năm 2025"),
            Some("2025-09-05".to_owned())
        );
    }

    #[test]
    fn chu_the_bi_cat_va_lam_sach() {
        let long = format!("Họ và tên: {}", "A/B\u{0}".repeat(50));
        let s = suggest_title(&long, DocKind::CitizenId)
            .subject
            .unwrap_or_default();
        assert!(s.chars().count() <= MAX_SUBJECT);
        assert!(!s.contains('/') && !s.contains('\u{0}'));
    }
}
