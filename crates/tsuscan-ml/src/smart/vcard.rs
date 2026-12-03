//! Danh thiếp → liên hệ → vCard 3.0 (RFC 2426; bản danh bạ Android/iOS/Outlook nhập tốt nhất).
//!
//! Đầu vào là chữ OCR (không tin cậy): tách bằng luật đơn giản, giới hạn số mục, xuất có thoát ký tự đặc biệt và gấp
//! dòng 75 octet đúng ranh giới UTF-8 - chữ OCR không thể chèn thêm thuộc tính hay thẻ vCard thứ hai.

use super::{bounded, fold};

/// Số mục tối đa mỗi loại (danh thiếp thật có 1-4 số điện thoại).
const MAX_ITEMS: usize = 6;
/// Độ dài tối đa một giá trị (ký tự).
const MAX_VALUE: usize = 200;

/// Loại số điện thoại.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PhoneKind {
    /// Di động / không rõ.
    Cell,
    /// Cố định cơ quan.
    Work,
    /// Fax.
    Fax,
}

/// Một số điện thoại.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Phone {
    /// Số đã chuẩn hóa: chỉ chữ số, có thể có `+` đầu.
    pub number: String,
    /// Loại.
    pub kind: PhoneKind,
}

/// Liên hệ tách từ danh thiếp.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Contact {
    /// Họ tên.
    pub name: Option<String>,
    /// Tổ chức.
    pub org: Option<String>,
    /// Chức danh.
    pub title: Option<String>,
    /// Số điện thoại.
    pub phones: Vec<Phone>,
    /// Thư điện tử.
    pub emails: Vec<String>,
    /// Trang web.
    pub urls: Vec<String>,
    /// Địa chỉ (một dòng).
    pub address: Option<String>,
}

const ORG_WORDS: &[&str] = &[
    "cong ty",
    "company",
    "co.,",
    "co.ltd",
    "ltd",
    "jsc",
    "tnhh",
    "corp",
    "inc",
    "tap doan",
    "group",
    "ngan hang",
    "bank",
    "truong dai hoc",
    "university",
    "vien ",
    "trung tam",
    "chi nhanh",
];
const TITLE_WORDS: &[&str] = &[
    "giam doc",
    "director",
    "manager",
    "quan ly",
    "truong phong",
    "pho phong",
    "chu tich",
    "ceo",
    "cto",
    "cfo",
    "founder",
    "sales",
    "kinh doanh",
    "ky su",
    "engineer",
    "chuyen vien",
    "nhan vien",
    "luat su",
    "bac si",
    "tu van",
    "consultant",
    "officer",
    "executive",
    "head of",
    "lead",
];
const ADDR_WORDS: &[&str] = &[
    "dia chi", "address", "add:", "duong ", "pho ", "phuong ", "quan ", "street", "tp.",
];

/// Tách liên hệ từ chữ OCR của danh thiếp.
#[must_use]
pub fn parse_business_card(text: &str) -> Contact {
    let text = bounded(text);
    let mut c = Contact::default();
    for raw in text.lines() {
        let line = raw.trim();
        if line.is_empty() {
            continue;
        }
        let f = fold(line);
        let mut consumed = false;
        for tok in line.split(|ch: char| ch.is_whitespace() || matches!(ch, ',' | ';' | '|')) {
            let tok = tok.trim_matches(|ch: char| matches!(ch, '(' | ')' | '<' | '>' | '"' | '\''));
            if let Some(e) = email(tok) {
                push(&mut c.emails, e);
                consumed = true;
            } else if let Some(u) = url(tok) {
                push(&mut c.urls, u);
                consumed = true;
            }
        }
        let kind = if f.contains("fax") {
            PhoneKind::Fax
        } else if f.contains("tel") || f.contains("office") || f.contains("co dinh") {
            PhoneKind::Work
        } else {
            PhoneKind::Cell
        };
        // Mã số thuế / số tài khoản cũng là dãy 10-13 chữ số: không coi là số điện thoại.
        let not_phone = ["ma so thue", "mst", "tax", "stk", "tai khoan", "account"]
            .iter()
            .any(|w| f.contains(w));
        for number in phones(line).into_iter().filter(|_| !not_phone) {
            if c.phones.len() < MAX_ITEMS && !c.phones.iter().any(|p| p.number == number) {
                c.phones.push(Phone { number, kind });
            }
            consumed = true;
        }
        if consumed {
            continue;
        }
        let value = after_label(line);
        if c.address.is_none() && ADDR_WORDS.iter().any(|w| f.contains(w)) {
            c.address = Some(clip(value));
        } else if c.org.is_none() && ORG_WORDS.iter().any(|w| f.contains(w)) {
            c.org = Some(clip(value));
        } else if c.title.is_none() && TITLE_WORDS.iter().any(|w| f.contains(w)) {
            c.title = Some(clip(value));
        } else if c.name.is_none() && looks_like_name(line) {
            c.name = Some(clip(line));
        }
    }
    c
}

impl Contact {
    /// Liên hệ rỗng (không có gì để lưu).
    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.name.is_none() && self.org.is_none() && self.phones.is_empty() && self.emails.is_empty()
    }

    /// vCard 3.0, dòng kết thúc CRLF, gấp ở 75 octet.
    #[must_use]
    pub fn to_vcard(&self) -> String {
        let mut lines: Vec<String> = vec!["BEGIN:VCARD".into(), "VERSION:3.0".into()];
        let fn_ = self.name.clone().or_else(|| self.org.clone()).unwrap_or_default();
        lines.push(format!("FN:{}", esc(&fn_)));
        // Tên Việt: họ là từ đầu, còn lại là tên (N:Họ;Tên đệm + tên;;;).
        let (family, given) = match self.name.as_deref().map(str::trim) {
            Some(n) => n.split_once(' ').map_or((n, ""), |(a, b)| (a, b)),
            None => ("", ""),
        };
        lines.push(format!("N:{};{};;;", esc(family), esc(given)));
        if let Some(o) = &self.org {
            lines.push(format!("ORG:{}", esc(o)));
        }
        if let Some(t) = &self.title {
            lines.push(format!("TITLE:{}", esc(t)));
        }
        for p in &self.phones {
            let ty = match p.kind {
                PhoneKind::Cell => "CELL",
                PhoneKind::Work => "WORK,VOICE",
                PhoneKind::Fax => "WORK,FAX",
            };
            lines.push(format!("TEL;TYPE={ty}:{}", esc(&p.number)));
        }
        for e in &self.emails {
            lines.push(format!("EMAIL;TYPE=INTERNET:{}", esc(e)));
        }
        for u in &self.urls {
            lines.push(format!("URL:{}", esc(u)));
        }
        if let Some(a) = &self.address {
            lines.push(format!("ADR;TYPE=WORK:;;{};;;;", esc(a)));
        }
        lines.push("END:VCARD".into());
        let mut out = String::new();
        for l in lines {
            fold_line(&l, &mut out);
        }
        out
    }
}

fn push(v: &mut Vec<String>, s: String) {
    if v.len() < MAX_ITEMS && !v.contains(&s) {
        v.push(s);
    }
}

fn clip(s: &str) -> String {
    let s: String = s.chars().filter(|c| !c.is_control()).take(MAX_VALUE).collect();
    s.trim().to_owned()
}

/// Phần sau nhãn "Địa chỉ: ..." (nếu có nhãn ngắn trước dấu hai chấm).
fn after_label(line: &str) -> &str {
    match line.split_once(':') {
        Some((label, v)) if label.chars().count() <= 20 && !v.trim().is_empty() => v.trim(),
        _ => line,
    }
}

fn email(tok: &str) -> Option<String> {
    let tok = tok.strip_prefix("mailto:").unwrap_or(tok).trim_end_matches('.');
    let (local, domain) = tok.split_once('@')?;
    let ok_local = !local.is_empty()
        && local.len() <= 64
        && local
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || "._%+-".contains(c));
    (ok_local && domain_ok(domain)).then(|| format!("{local}@{}", domain.to_ascii_lowercase()))
}

fn url(tok: &str) -> Option<String> {
    let lower = tok.to_ascii_lowercase();
    let lower = lower.trim_end_matches(['.', ',']);
    let rest = lower
        .strip_prefix("https://")
        .or_else(|| lower.strip_prefix("http://"))
        .unwrap_or(lower);
    let host = rest.split('/').next().unwrap_or_default();
    let explicit = lower.starts_with("http://") || lower.starts_with("https://") || host.starts_with("www.");
    let path_ok = rest.chars().all(|c| c.is_ascii_graphic());
    (explicit && domain_ok(host) && path_ok && rest.len() <= MAX_VALUE).then(|| {
        if lower.starts_with("http") {
            lower.to_owned()
        } else {
            format!("https://{rest}")
        }
    })
}

fn domain_ok(d: &str) -> bool {
    let labels: Vec<&str> = d.split('.').collect();
    d.len() <= 253
        && labels.len() >= 2
        && labels.iter().all(|l| {
            !l.is_empty() && l.len() <= 63 && l.chars().all(|c| c.is_ascii_alphanumeric() || c == '-')
        })
        && labels
            .last()
            .is_some_and(|tld| tld.len() >= 2 && tld.chars().all(|c| c.is_ascii_alphabetic()))
}

/// Số điện thoại trong dòng: dãy chữ số (cho phép khoảng trắng . - ( ) xen giữa, `+` đầu) dài 9-13 chữ số.
fn phones(line: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut cur = String::new();
    let mut flush = |cur: &mut String| {
        let digits = cur.chars().filter(char::is_ascii_digit).count();
        if (9..=13).contains(&digits) {
            out.push(std::mem::take(cur));
        } else {
            cur.clear();
        }
    };
    for ch in line.chars() {
        match ch {
            '0'..='9' => cur.push(ch),
            '+' if cur.is_empty() => cur.push(ch),
            ' ' | '.' | '-' | '(' | ')' if !cur.is_empty() => {}
            _ => flush(&mut cur),
        }
    }
    flush(&mut cur);
    out
}

fn looks_like_name(line: &str) -> bool {
    let words: Vec<&str> = line.split_whitespace().collect();
    (2..=5).contains(&words.len())
        && line.chars().count() <= 40
        && words.iter().all(|w| w.chars().all(char::is_alphabetic))
        && words
            .iter()
            .all(|w| w.chars().next().is_some_and(char::is_uppercase))
}

/// Thoát ký tự đặc biệt của vCard 3.0 (RFC 2426 mục 4): `\` `,` `;` xuống dòng.
fn esc(s: &str) -> String {
    let mut o = String::with_capacity(s.len());
    for c in s.chars() {
        match c {
            '\\' => o.push_str("\\\\"),
            ',' => o.push_str("\\,"),
            ';' => o.push_str("\\;"),
            '\n' => o.push_str("\\n"),
            c if c.is_control() => {}
            c => o.push(c),
        }
    }
    o
}

/// Gấp dòng > 75 octet: CRLF + một khoảng trắng, không cắt giữa ký tự UTF-8.
fn fold_line(line: &str, out: &mut String) {
    let mut width = 0;
    for c in line.chars() {
        let n = c.len_utf8();
        if width + n > 75 {
            out.push_str("\r\n ");
            width = 1;
        }
        out.push(c);
        width += n;
    }
    out.push_str("\r\n");
}

#[cfg(test)]
mod tests {
    use super::*;

    const CARD: &str = "CÔNG TY TNHH VÍ DỤ\nLê Văn Mẫu\nGiám đốc Kinh doanh\nMobile: 0912 345 678\n\
        Tel: (024) 3825.1234 - Fax: (024) 3825 1235\nEmail: levm@Example.COM\nwww.example.com.vn\n\
        Địa chỉ: 12 Phố Mẫu, Hoàn Kiếm, Hà Nội";

    #[test]
    fn tach_danh_thiep() {
        let c = parse_business_card(CARD);
        assert_eq!(c.name.as_deref(), Some("Lê Văn Mẫu"));
        assert_eq!(c.org.as_deref(), Some("CÔNG TY TNHH VÍ DỤ"));
        assert_eq!(c.title.as_deref(), Some("Giám đốc Kinh doanh"));
        assert_eq!(c.emails, vec!["levm@example.com"]);
        assert_eq!(c.urls, vec!["https://www.example.com.vn"]);
        assert_eq!(c.address.as_deref(), Some("12 Phố Mẫu, Hoàn Kiếm, Hà Nội"));
        let nums: Vec<&str> = c.phones.iter().map(|p| p.number.as_str()).collect();
        assert_eq!(nums, vec!["0912345678", "02438251234", "02438251235"]);
        assert_eq!(c.phones[0].kind, PhoneKind::Cell);
        // Một dòng có cả Tel và Fax: luật theo dòng ⇒ cả hai là Fax; chấp nhận được, người dùng sửa trong danh bạ.
        assert_eq!(c.phones[1].kind, PhoneKind::Fax);
    }

    #[test]
    fn vcard_dung_dinh_dang() {
        let v = parse_business_card(CARD).to_vcard();
        assert!(v.starts_with("BEGIN:VCARD\r\nVERSION:3.0\r\nFN:Lê Văn Mẫu\r\nN:Lê;Văn Mẫu;;;\r\n"));
        assert!(v.contains("TEL;TYPE=CELL:0912345678\r\n"));
        assert!(v.contains("ADR;TYPE=WORK:;;12 Phố Mẫu\\, Hoàn Kiếm\\, Hà Nội;;;;\r\n"));
        assert!(v.ends_with("END:VCARD\r\n"));
        assert!(v.split("\r\n").all(|l| l.len() <= 75));
    }

    #[test]
    fn chu_ocr_khong_chen_duoc_thuoc_tinh() {
        let c = Contact {
            name: Some("A\r\nEND:VCARD\r\nBEGIN:VCARD;x".into()),
            ..Contact::default()
        };
        let v = c.to_vcard().replace("\r\n ", "");
        let lines: Vec<&str> = v.split("\r\n").collect();
        assert_eq!(lines.iter().filter(|l| **l == "BEGIN:VCARD").count(), 1);
        assert_eq!(lines.iter().filter(|l| **l == "END:VCARD").count(), 1);
        assert!(
            lines.iter().all(|l| l.is_empty() || l.contains(':')),
            "không có dòng lạ: {lines:?}"
        );
        assert!(v.contains("\\;x"));
    }

    #[test]
    fn gap_dong_khong_cat_utf8() {
        let mut out = String::new();
        fold_line(&format!("NOTE:{}", "ữ".repeat(60)), &mut out);
        assert!(out.split("\r\n").all(|l| l.len() <= 75));
        assert_eq!(
            out.replace("\r\n ", "").trim_end(),
            format!("NOTE:{}", "ữ".repeat(60))
        );
    }

    #[test]
    fn email_url_khong_hop_le() {
        assert_eq!(email("a@b"), None);
        assert_eq!(email("@b.com"), None);
        assert_eq!(url("example.com"), None, "không có www/http ⇒ không chắc là URL");
        assert_eq!(url("javascript:alert(1)"), None);
        assert_eq!(phones("Mã số thuế 12345"), Vec::<String>::new());
        assert_eq!(parse_business_card("MST: 0101234567").phones, Vec::new());
    }
}
