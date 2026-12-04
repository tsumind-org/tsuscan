//! P7b: lớp chú thích (bút, đánh dấu, văn bản, chữ ký), chữ ký lưu sẵn và che thông tin.
//!
//! Lớp chú thích là JSON vector, tọa độ chuẩn hóa 0..1 theo rộng/cao trang, nét và cỡ chữ chuẩn hóa theo cạnh ngắn
//! (không đổi khi xoay trang). Dart vẽ lớp (cùng một bộ vẽ cho xem và làm phẳng), Rust kiểm hợp lệ + giới hạn trước khi
//! niêm phong vào kho (dữ liệu từ đồng bộ sau này cũng đi qua đây - không tin dữ liệu vào).
//!
//! ```json
//! {"v":1,"items":[
//!   {"t":"pen","c":4278190080,"w":0.004,"pts":[0.1,0.1,0.2,0.2]},
//!   {"t":"hl","c":1442840320,"w":0.03,"pts":[...]},
//!   {"t":"text","c":4278190080,"x":0.1,"y":0.1,"s":0.03,"r":0,"text":"Đã duyệt"},
//!   {"t":"sig","x":0.6,"y":0.8,"w":0.3,"h":0.08,"r":0,"png":"<base64>"}
//! ]}
//! ```

use flutter_rust_bridge::frb;
use serde::{Deserialize, Serialize};

use super::error::{ApiError, ApiErrorKind, ApiResult};

/// Phiên bản định dạng lớp chú thích.
pub const LAYER_VERSION: u32 = 1;
/// Số đối tượng tối đa trên một trang.
pub const MAX_ITEMS: usize = 2_000;
/// Tổng số điểm nét tối đa trên một trang.
pub const MAX_POINTS: usize = 200_000;
/// Độ dài tối đa một ô văn bản (ký tự).
pub const MAX_TEXT_CHARS: usize = 2_000;
/// Ảnh chữ ký nhúng tối đa (byte PNG).
pub const MAX_SIG_PNG: usize = 1024 * 1024;
/// Cạnh dài tối đa của ảnh chữ ký lưu sẵn.
pub const MAX_SIG_SIDE: u32 = 1600;

/// Một đối tượng chú thích.
#[frb(ignore)]
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "t", deny_unknown_fields)]
pub(crate) enum Item {
    /// Nét bút.
    #[serde(rename = "pen")]
    Pen { c: u32, w: f64, pts: Vec<f64> },
    /// Bút đánh dấu (trong suốt, vẽ dưới chữ).
    #[serde(rename = "hl")]
    Highlight { c: u32, w: f64, pts: Vec<f64> },
    /// Ô văn bản: góc trên-trái (x, y), cỡ chữ `s`, xoay `r` × 90°.
    #[serde(rename = "text")]
    Text {
        c: u32,
        x: f64,
        y: f64,
        s: f64,
        r: u8,
        text: String,
    },
    /// Chữ ký nhúng (PNG nền trong suốt, base64) trong khung (x, y, w, h), xoay `r` × 90°.
    #[serde(rename = "sig")]
    Signature {
        x: f64,
        y: f64,
        w: f64,
        h: f64,
        r: u8,
        png: String,
    },
}

/// Lớp chú thích của một trang.
#[frb(ignore)]
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct Layer {
    pub v: u32,
    pub items: Vec<Item>,
}

fn bad(msg: &'static str) -> ApiError {
    ApiError::new(ApiErrorKind::InvalidInput, msg)
}

fn coord_ok(v: f64) -> bool {
    v.is_finite() && (COORD_MIN..=COORD_MAX).contains(&v)
}

/// Miền tọa độ cho phép (chữ ký được lấn ra ngoài trang).
const COORD_MIN: f64 = -0.5;
const COORD_MAX: f64 = 1.5;

/// Một cạnh khung chữ ký: khung phải chạm miền cho phép. Điều kiện này giữ nguyên khi xoay trang (kiểm riêng góc
/// trên-trái thì không: xoay đổi góc nào là góc trên-trái). Dung sai cho làm tròn số thực.
fn span_ok(start: f64, len: f64) -> bool {
    start.is_finite() && start <= COORD_MAX && start + len >= COORD_MIN - 1e-9
}

fn size_ok(v: f64, max: f64) -> bool {
    v.is_finite() && v > 0.0 && v <= max
}

impl Layer {
    /// Đọc + kiểm hợp lệ. Lớp rỗng hợp lệ.
    pub(crate) fn parse(json: &str) -> ApiResult<Self> {
        if json.len() > tsuscan_vault::store::MAX_ANNOTATION_BYTES {
            return Err(bad("lớp chú thích quá lớn"));
        }
        let layer: Self = serde_json::from_str(json).map_err(|_| bad("lớp chú thích sai định dạng"))?;
        layer.validate()?;
        Ok(layer)
    }

    fn validate(&self) -> ApiResult<()> {
        if self.v != LAYER_VERSION {
            return Err(bad("phiên bản lớp chú thích không hỗ trợ"));
        }
        if self.items.len() > MAX_ITEMS {
            return Err(bad("quá nhiều đối tượng chú thích"));
        }
        let mut points = 0usize;
        for it in &self.items {
            match it {
                Item::Pen { w, pts, .. } | Item::Highlight { w, pts, .. } => {
                    if pts.len() < 2 || !pts.len().is_multiple_of(2) || !pts.iter().all(|v| coord_ok(*v)) {
                        return Err(bad("nét vẽ không hợp lệ"));
                    }
                    if !size_ok(*w, 0.2) {
                        return Err(bad("độ dày nét không hợp lệ"));
                    }
                    points += pts.len() / 2;
                }
                Item::Text { x, y, s, r, text, .. } => {
                    if !coord_ok(*x) || !coord_ok(*y) || !size_ok(*s, 0.5) || *r > 3 {
                        return Err(bad("ô văn bản không hợp lệ"));
                    }
                    let n = text.chars().count();
                    if n == 0 || n > MAX_TEXT_CHARS {
                        return Err(bad("ô văn bản không hợp lệ"));
                    }
                }
                Item::Signature { x, y, w, h, r, png } => {
                    if !size_ok(*w, 2.0)
                        || !size_ok(*h, 2.0)
                        || !span_ok(*x, *w)
                        || !span_ok(*y, *h)
                        || *r > 3
                    {
                        return Err(bad("khung chữ ký không hợp lệ"));
                    }
                    let bytes = b64_decode(png).ok_or_else(|| bad("ảnh chữ ký sai định dạng"))?;
                    if bytes.len() > MAX_SIG_PNG || !bytes.starts_with(b"\x89PNG\r\n\x1a\n") {
                        return Err(bad("ảnh chữ ký không hợp lệ"));
                    }
                }
            }
        }
        if points > MAX_POINTS {
            return Err(bad("quá nhiều điểm nét"));
        }
        Ok(())
    }

    pub(crate) fn to_json(&self) -> ApiResult<String> {
        serde_json::to_string(self).map_err(|_| ApiError::new(ApiErrorKind::Internal, "ghi lớp chú thích"))
    }

    /// Xoay lớp theo trang: `turns` × 90° chiều kim đồng hồ (tọa độ chuẩn hóa nên chỉ cần hoán đổi trục).
    pub(crate) fn rotate(&mut self, turns: i32) {
        for _ in 0..turns.rem_euclid(4) {
            for it in &mut self.items {
                match it {
                    Item::Pen { pts, .. } | Item::Highlight { pts, .. } => {
                        for p in pts.as_chunks_mut::<2>().0 {
                            let (x, y) = (p[0], p[1]);
                            p[0] = 1.0 - y;
                            p[1] = x;
                        }
                    }
                    Item::Text { x, y, r, .. } => {
                        let (ox, oy) = (*x, *y);
                        *x = 1.0 - oy;
                        *y = ox;
                        *r = (*r + 1) % 4;
                    }
                    Item::Signature { x, y, w, h, r, .. } => {
                        let (ox, oy, ow, oh) = (*x, *y, *w, *h);
                        // `min`: làm tròn có thể vượt biên một đơn vị cuối.
                        *x = (1.0 - oy - oh).min(COORD_MAX);
                        *y = ox;
                        *w = oh;
                        *h = ow;
                        *r = (*r + 1) % 4;
                    }
                }
            }
        }
    }
}

/// Chuẩn hóa lớp chú thích do Dart gửi (kiểm hợp lệ, bỏ trường lạ, ghi gọn). Rỗng ⇒ `None` (xóa lớp).
pub(crate) fn sanitize_layer(json: &str) -> ApiResult<Option<String>> {
    let layer = Layer::parse(json)?;
    if layer.items.is_empty() {
        return Ok(None);
    }
    layer.to_json().map(Some)
}

const B64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

/// Giải mã base64 chuẩn (RFC 4648, có đệm `=`). `None` khi sai định dạng.
pub(crate) fn b64_decode(s: &str) -> Option<Vec<u8>> {
    let b = s.as_bytes();
    if b.is_empty() || !b.len().is_multiple_of(4) {
        return None;
    }
    let val = |c: u8| -> Option<u32> { B64.iter().position(|&x| x == c).map(|p| p as u32) };
    let mut out = Vec::with_capacity(b.len() / 4 * 3);
    let chunks = b.len() / 4;
    for (i, q) in b.as_chunks::<4>().0.iter().enumerate() {
        let last = i + 1 == chunks;
        let pad = q.iter().rev().take_while(|&&c| c == b'=').count();
        if pad > 2 || (pad > 0 && !last) {
            return None;
        }
        let mut n = 0u32;
        for (j, &c) in q.iter().enumerate() {
            let v = if j >= 4 - pad { 0 } else { val(c)? };
            n = (n << 6) | v;
        }
        let bytes = [(n >> 16) as u8, (n >> 8) as u8, n as u8];
        out.extend_from_slice(&bytes[..3 - pad]);
    }
    Some(out)
}

/// Mã hóa base64 chuẩn có đệm.
#[cfg(test)]
pub(crate) fn b64_encode(data: &[u8]) -> String {
    let mut s = String::with_capacity(data.len().div_ceil(3) * 4);
    for c in data.chunks(3) {
        let n = (u32::from(c[0]) << 16)
            | (u32::from(*c.get(1).unwrap_or(&0)) << 8)
            | u32::from(*c.get(2).unwrap_or(&0));
        for j in 0..4 {
            if j <= c.len() {
                s.push(B64[((n >> (18 - 6 * j)) & 63) as usize] as char);
            } else {
                s.push('=');
            }
        }
    }
    s
}

/// Tách chữ ký từ ảnh chụp chữ ký trên giấy (nền → trong suốt). `ink` = màu mực ARGB (`None` = giữ màu gốc). Trả PNG
/// đã cắt sát nét, cạnh dài ≤ [`MAX_SIG_SIDE`] - để xem trước rồi lưu bằng `LibraryHandle::add_signature`.
///
/// # Errors
/// `UnsupportedImage`, `ImageTooLarge`, `InvalidInput` (không thấy nét mực).
pub fn signature_from_photo(image: Vec<u8>, ink: Option<u32>) -> ApiResult<Vec<u8>> {
    let img = tsuscan_imaging::decode(&image)?;
    drop(image);
    let ink = ink.map(|c| [(c >> 16) as u8, (c >> 8) as u8, c as u8]);
    let sig = tsuscan_imaging::annotate::extract_signature(&img, ink)
        .map_err(|_| bad("không thấy nét chữ ký trong ảnh"))?;
    encode_png(&fit_side(sig, MAX_SIG_SIDE))
}

/// Co ảnh RGBA để cạnh dài ≤ `max`.
pub(crate) fn fit_side(img: image::RgbaImage, max: u32) -> image::RgbaImage {
    let (w, h) = img.dimensions();
    if w.max(h) <= max {
        return img;
    }
    let scale = f64::from(max) / f64::from(w.max(h));
    let nw = ((f64::from(w) * scale).round() as u32).max(1);
    let nh = ((f64::from(h) * scale).round() as u32).max(1);
    image::imageops::resize(&img, nw, nh, image::imageops::FilterType::CatmullRom)
}

/// PNG RGBA không kèm siêu dữ liệu.
pub(crate) fn encode_png(img: &image::RgbaImage) -> ApiResult<Vec<u8>> {
    let mut out = std::io::Cursor::new(Vec::new());
    img.write_to(&mut out, image::ImageFormat::Png)
        .map_err(|_| ApiError::new(ApiErrorKind::Internal, "mã hóa PNG"))?;
    Ok(out.into_inner())
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used)]
    use super::*;

    #[test]
    fn base64_roundtrip_and_rejects_garbage() {
        for data in [
            &b""[..],
            b"f",
            b"fo",
            b"foo",
            b"foob",
            b"fooba",
            b"foobar",
            &[0xff, 0, 0x80],
        ] {
            let e = b64_encode(data);
            if data.is_empty() {
                assert!(b64_decode(&e).is_none());
            } else {
                assert_eq!(b64_decode(&e).unwrap(), data);
            }
        }
        assert_eq!(b64_encode(b"foobar"), "Zm9vYmFy");
        for bad in ["Zm9", "Zm9v!mFy", "Zg==Zg==", "Z===", "===="] {
            assert!(b64_decode(bad).is_none(), "{bad}");
        }
    }

    /// Fuzz S1: chữ ký lấn mép trang, xoay xong cả lớp chú thích không đọc lại được.
    #[test]
    fn signature_over_page_edge_survives_rotation() {
        for (x, y, w, h) in [
            (0.3, 1.2, 0.35, 0.4),
            (-0.5, -0.5, 2.0, 2.0),
            (1.5, 1.5, 2.0, 2.0),
            (0.9, 0.95, 0.35, 0.8),
        ] {
            let json = format!(
                r#"{{"v":1,"items":[{{"t":"sig","x":{x},"y":{y},"w":{w},"h":{h},"r":0,"png":"{}"}}]}}"#,
                png_b64()
            );
            let mut layer = Layer::parse(&json).unwrap();
            for _ in 0..4 {
                layer.rotate(1);
                layer = Layer::parse(&layer.to_json().unwrap()).unwrap();
            }
        }
        let far = format!(
            r#"{{"v":1,"items":[{{"t":"sig","x":-3.0,"y":0.1,"w":0.3,"h":0.1,"r":0,"png":"{}"}}]}}"#,
            png_b64()
        );
        assert!(Layer::parse(&far).is_err());
    }

    fn png_b64() -> String {
        let img = image::RgbaImage::from_pixel(4, 2, image::Rgba([0, 0, 0, 255]));
        b64_encode(&encode_png(&img).unwrap())
    }

    #[test]
    fn parses_validates_and_rotates() {
        let json = format!(
            r#"{{"v":1,"items":[
              {{"t":"pen","c":4278190080,"w":0.004,"pts":[0.1,0.2,0.3,0.4]}},
              {{"t":"hl","c":1442840320,"w":0.03,"pts":[0,0,1,1]}},
              {{"t":"text","c":4278190080,"x":0.1,"y":0.2,"s":0.03,"r":0,"text":"Đã duyệt"}},
              {{"t":"sig","x":0.6,"y":0.8,"w":0.3,"h":0.1,"r":0,"png":"{}"}}]}}"#,
            png_b64()
        );
        let mut l = Layer::parse(&json).unwrap();
        assert_eq!(l.items.len(), 4);
        l.rotate(1);
        match &l.items[0] {
            Item::Pen { pts, .. } => {
                for (a, b) in pts.iter().zip([0.8, 0.1, 0.6, 0.3]) {
                    assert!((a - b).abs() < 1e-9, "{pts:?}");
                }
            }
            _ => unreachable!(),
        }
        match &l.items[3] {
            Item::Signature { x, y, w, h, r, .. } => {
                assert!((x - 0.1).abs() < 1e-9 && (y - 0.6).abs() < 1e-9);
                assert!((w - 0.1).abs() < 1e-9 && (h - 0.3).abs() < 1e-9);
                assert_eq!(*r, 1);
            }
            _ => unreachable!(),
        }
        // Xoay đủ 4 lần ⇒ về như cũ.
        l.rotate(3);
        let back = Layer::parse(&json).unwrap();
        for (a, b) in l.items.iter().zip(&back.items) {
            if let (
                Item::Text {
                    x: x1, y: y1, r: r1, ..
                },
                Item::Text {
                    x: x2, y: y2, r: r2, ..
                },
            ) = (a, b)
            {
                assert!((x1 - x2).abs() < 1e-9 && (y1 - y2).abs() < 1e-9 && r1 == r2);
            }
        }
        // Rỗng ⇒ xóa lớp.
        assert!(sanitize_layer(r#"{"v":1,"items":[]}"#).unwrap().is_none());
        assert!(sanitize_layer(&json).unwrap().is_some());
    }

    #[test]
    fn rejects_hostile_layers() {
        for bad in [
            "",
            "null",
            r#"{"v":2,"items":[]}"#,
            r#"{"v":1,"items":[],"x":1}"#,
            r#"{"v":1,"items":[{"t":"pen","c":1,"w":0.01,"pts":[0.1]}]}"#,
            r#"{"v":1,"items":[{"t":"pen","c":1,"w":0.01,"pts":[0.1,9]}]}"#,
            r#"{"v":1,"items":[{"t":"pen","c":1,"w":0,"pts":[0.1,0.1]}]}"#,
            r#"{"v":1,"items":[{"t":"pen","c":1,"w":0.01,"pts":[0.1,0.1],"evil":1}]}"#,
            r#"{"v":1,"items":[{"t":"text","c":1,"x":0,"y":0,"s":0.1,"r":0,"text":""}]}"#,
            r#"{"v":1,"items":[{"t":"text","c":1,"x":0,"y":0,"s":0.1,"r":4,"text":"a"}]}"#,
            r#"{"v":1,"items":[{"t":"sig","x":0,"y":0,"w":0.1,"h":0.1,"r":0,"png":"Zm9vYmFy"}]}"#,
            r#"{"v":1,"items":[{"t":"js","code":"x"}]}"#,
        ] {
            assert!(Layer::parse(bad).is_err(), "{bad}");
        }
        let many = format!(
            r#"{{"v":1,"items":[{}]}}"#,
            vec![r#"{"t":"pen","c":1,"w":0.01,"pts":[0,0,1,1]}"#; MAX_ITEMS + 1].join(",")
        );
        assert!(Layer::parse(&many).is_err());
    }

    #[test]
    fn photo_signature_is_trimmed_png() {
        let img = image::RgbImage::from_fn(200, 100, |x, y| {
            if (60..140).contains(&x) && (i64::from(y) - i64::from(x) / 2).abs() < 3 {
                image::Rgb([20, 30, 120])
            } else {
                image::Rgb([230, 228, 225])
            }
        });
        let mut jpeg = std::io::Cursor::new(Vec::new());
        img.write_to(&mut jpeg, image::ImageFormat::Png).unwrap();
        let png = signature_from_photo(jpeg.into_inner(), Some(0xff00_00a0)).unwrap();
        let out = image::load_from_memory(&png).unwrap().to_rgba8();
        assert!(out.width() < 120);
        assert!(out.pixels().any(|p| p.0 == [0, 0, 0xa0, 255]));
        assert!(signature_from_photo(vec![1, 2, 3], None).is_err());
    }
}
