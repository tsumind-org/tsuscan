//! Thao tác điểm ảnh cho chú thích/chữ ký/che thông tin - thuần Rust, không phụ thuộc AI (dùng được trong cầu app mà
//! không kéo `tract` vào `.so`, xem `crates/tsuscan-ffi/Cargo.toml`).
//!
//! - [`redact`]: tô đặc vùng che NGAY trên ảnh (không có lớp dưới để gỡ).
//! - [`extract_signature`]: tách nét mực từ ảnh chụp chữ ký trên giấy thành ảnh nền trong suốt.
//! - [`composite`]: trộn lớp RGBA (chú thích đã vẽ, chữ ký) vào ảnh trang.

use image::{DynamicImage, GenericImage, GrayImage, Rgba, RgbaImage, imageops::FilterType};

use crate::error::{ImagingError, Result};

/// Số vùng che tối đa một lần (chặn đầu vào bất thường).
pub const MAX_REDACT_RECTS: usize = 512;

/// Hình chữ nhật trục thẳng theo điểm ảnh của ảnh trang.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Rect {
    /// Trái.
    pub x: f64,
    /// Trên.
    pub y: f64,
    /// Rộng.
    pub w: f64,
    /// Cao.
    pub h: f64,
}

impl Rect {
    /// Tạo hình chữ nhật.
    #[must_use]
    pub const fn new(x: f64, y: f64, w: f64, h: f64) -> Self {
        Self { x, y, w, h }
    }

    /// Số hữu hạn, rộng và cao dương.
    #[must_use]
    pub fn is_valid(&self) -> bool {
        [self.x, self.y, self.w, self.h].iter().all(|v| v.is_finite()) && self.w > 0.0 && self.h > 0.0
    }
}

fn paint(img: &mut DynamicImage, r: &Rect, color: Rgba<u8>) {
    let (w, h) = (f64::from(img.width()), f64::from(img.height()));
    // Nới 1 điểm ảnh để không sót viền khử răng cưa.
    let xa = (r.x - 1.0).floor().clamp(0.0, w) as u32;
    let ya = (r.y - 1.0).floor().clamp(0.0, h) as u32;
    let xb = (r.x + r.w + 1.0).ceil().clamp(0.0, w) as u32;
    let yb = (r.y + r.h + 1.0).ceil().clamp(0.0, h) as u32;
    for y in ya..yb {
        for x in xa..xb {
            img.put_pixel(x, y, color);
        }
    }
}

/// Tô đen đặc các vùng (vùng không hợp lệ bị bỏ qua, phần ngoài ảnh bị cắt). Ảnh 16 bit/float được quy về RGB8
/// trước để chắc chắn ghi đè được. Trả số vùng hợp lệ đã tô.
pub fn redact(img: &mut DynamicImage, rects: &[Rect]) -> usize {
    let valid: Vec<&Rect> = rects.iter().filter(|r| r.is_valid()).collect();
    if valid.is_empty() {
        return 0;
    }
    if !matches!(
        img,
        DynamicImage::ImageLuma8(_) | DynamicImage::ImageRgb8(_) | DynamicImage::ImageRgba8(_)
    ) {
        *img = DynamicImage::ImageRgb8(img.to_rgb8());
    }
    for r in &valid {
        paint(img, r, Rgba([0, 0, 0, 255]));
    }
    valid.len()
}

/// Tách chữ ký: nền giấy → trong suốt, nét mực → màu `ink` (`None` = giữ màu mực gốc), độ đục theo độ đậm nét.
/// Ảnh ra được cắt sát nét (chừa lề 2%).
///
/// # Errors
/// [`ImagingError::InvalidArgument`] khi ảnh rỗng hoặc không thấy nét mực.
pub fn extract_signature(img: &DynamicImage, ink: Option<[u8; 3]>) -> Result<RgbaImage> {
    if img.width() == 0 || img.height() == 0 {
        return Err(ImagingError::InvalidArgument("ảnh chữ ký rỗng"));
    }
    let rgb = img.to_rgb8();
    let gray: GrayImage = img.to_luma8();
    let mut hist = [0u32; 256];
    for p in gray.pixels() {
        hist[usize::from(p.0[0])] += 1;
    }
    let total = u64::from(gray.width()) * u64::from(gray.height());
    let pct = |q: f64| -> u8 {
        let target = (total as f64 * q) as u64;
        let mut acc = 0u64;
        for (v, &c) in hist.iter().enumerate() {
            acc += u64::from(c);
            if acc > target {
                return v as u8;
            }
        }
        255
    };
    // Giấy = phân vị 60% (nét mực chiếm ít diện tích), mực = phân vị 1%.
    let paper = f32::from(pct(0.60));
    let dark = f32::from(pct(0.01));
    if paper - dark < 40.0 {
        return Err(ImagingError::InvalidArgument(
            "không thấy nét mực tương phản với giấy",
        ));
    }
    // Bỏ 25% khoảng gần màu giấy (bóng, vân giấy), phần còn lại tăng tuyến tính tới đục hẳn.
    let lo = dark;
    let hi = paper - (paper - dark) * 0.25;
    let mut out = RgbaImage::new(gray.width(), gray.height());
    let (mut x0, mut y0, mut x1, mut y1) = (u32::MAX, u32::MAX, 0u32, 0u32);
    for (x, y, p) in gray.enumerate_pixels() {
        let v = f32::from(p.0[0]);
        let a = ((hi - v) / (hi - lo)).clamp(0.0, 1.0);
        let a8 = (a * 255.0).round() as u8;
        if a8 > 24 {
            x0 = x0.min(x);
            y0 = y0.min(y);
            x1 = x1.max(x);
            y1 = y1.max(y);
        }
        let c = ink.unwrap_or(rgb.get_pixel(x, y).0);
        out.put_pixel(x, y, Rgba([c[0], c[1], c[2], if a8 > 24 { a8 } else { 0 }]));
    }
    if x0 > x1 || y0 > y1 {
        return Err(ImagingError::InvalidArgument("không thấy nét mực"));
    }
    let m = (gray.width().max(gray.height()) / 50).max(1);
    let (cx0, cy0) = (x0.saturating_sub(m), y0.saturating_sub(m));
    let cx1 = (x1 + m).min(gray.width() - 1);
    let cy1 = (y1 + m).min(gray.height() - 1);
    Ok(image::imageops::crop_imm(&out, cx0, cy0, cx1 - cx0 + 1, cy1 - cy0 + 1).to_image())
}

/// Cắt bỏ viền trong suốt của ảnh RGBA (chữ ký vẽ tay). `None` khi ảnh trong suốt hoàn toàn.
#[must_use]
pub fn trim_transparent(img: &RgbaImage) -> Option<RgbaImage> {
    let (mut x0, mut y0, mut x1, mut y1) = (u32::MAX, u32::MAX, 0u32, 0u32);
    for (x, y, p) in img.enumerate_pixels() {
        if p.0[3] > 8 {
            x0 = x0.min(x);
            y0 = y0.min(y);
            x1 = x1.max(x);
            y1 = y1.max(y);
        }
    }
    if x0 > x1 || y0 > y1 {
        return None;
    }
    Some(image::imageops::crop_imm(img, x0, y0, x1 - x0 + 1, y1 - y0 + 1).to_image())
}

/// Trộn alpha lớp `overlay` lên `base` tại (x, y) góc trên-trái, co giãn lớp về rộng `width` (giữ tỉ lệ; `None` =
/// giữ cỡ). Ảnh kết quả là RGB (xám ⇒ RGB khi lớp có màu).
///
/// # Errors
/// [`ImagingError::InvalidArgument`] khi kích thước không hợp lệ.
pub fn composite(
    base: &DynamicImage,
    overlay: &RgbaImage,
    x: i64,
    y: i64,
    width: Option<u32>,
) -> Result<DynamicImage> {
    if overlay.width() == 0 || overlay.height() == 0 {
        return Err(ImagingError::InvalidArgument("lớp phủ rỗng"));
    }
    let scaled;
    let layer = match width {
        Some(w) if w != overlay.width() => {
            if w == 0 || w > 20_000 {
                return Err(ImagingError::InvalidArgument("kích thước lớp phủ không hợp lệ"));
            }
            let h = ((u64::from(overlay.height()) * u64::from(w)) / u64::from(overlay.width())).max(1);
            if h > 20_000 {
                return Err(ImagingError::InvalidArgument("kích thước lớp phủ không hợp lệ"));
            }
            scaled = image::imageops::resize(overlay, w, h as u32, FilterType::CatmullRom);
            &scaled
        }
        _ => overlay,
    };
    let mut rgb = base.to_rgb8();
    for (sx, sy, p) in layer.enumerate_pixels() {
        let a = u32::from(p.0[3]);
        if a == 0 {
            continue;
        }
        let (tx, ty) = (x + i64::from(sx), y + i64::from(sy));
        if tx < 0 || ty < 0 || tx >= i64::from(rgb.width()) || ty >= i64::from(rgb.height()) {
            continue;
        }
        let dst = rgb.get_pixel_mut(tx as u32, ty as u32);
        for c in 0..3 {
            dst.0[c] = ((u32::from(p.0[c]) * a + u32::from(dst.0[c]) * (255 - a) + 127) / 255) as u8;
        }
    }
    Ok(DynamicImage::ImageRgb8(rgb))
}

#[cfg(test)]
mod tests {
    #![allow(clippy::unwrap_used)]
    use super::*;
    use image::{GenericImageView, Rgb, RgbImage};

    fn photo() -> DynamicImage {
        // Giấy hơi xám 230 + nét chéo xanh đậm.
        DynamicImage::ImageRgb8(RgbImage::from_fn(200, 100, |x, y| {
            if (60..140).contains(&x) && (i64::from(y) - i64::from(x) / 2).abs() < 3 {
                Rgb([20, 30, 120])
            } else {
                Rgb([230, 228, 225])
            }
        }))
    }

    #[test]
    fn redact_overwrites_every_pixel_in_region() {
        let mut img = DynamicImage::ImageRgb8(RgbImage::from_pixel(50, 40, Rgb([200, 10, 10])));
        let n = redact(
            &mut img,
            &[
                Rect::new(10.0, 10.0, 5.0, 5.0),
                Rect::new(f64::NAN, 0.0, 1.0, 1.0),
                Rect::new(45.0, 35.0, 100.0, 100.0),
            ],
        );
        assert_eq!(n, 2);
        for y in 10..15 {
            for x in 10..15 {
                assert_eq!(img.get_pixel(x, y).0, [0, 0, 0, 255]);
            }
        }
        assert_eq!(img.get_pixel(49, 39).0, [0, 0, 0, 255]);
        assert_eq!(img.get_pixel(0, 0).0, [200, 10, 10, 255]);
        // Ảnh 16 bit: quy về RGB8 rồi tô.
        let mut deep = DynamicImage::new_rgb16(8, 8);
        assert_eq!(redact(&mut deep, &[Rect::new(0.0, 0.0, 8.0, 8.0)]), 1);
        assert!(matches!(deep, DynamicImage::ImageRgb8(_)));
        assert_eq!(redact(&mut deep, &[]), 0);
    }

    #[test]
    fn signature_extract_trim_and_composite() {
        let sig = extract_signature(&photo(), Some([0, 0, 160])).unwrap();
        assert!(
            sig.width() < 120 && sig.height() < 60,
            "{}x{}",
            sig.width(),
            sig.height()
        );
        assert!(sig.pixels().any(|p| p.0[3] == 255));
        assert!(sig.pixels().any(|p| p.0[3] == 0));
        let blank = DynamicImage::ImageRgb8(RgbImage::from_pixel(50, 50, Rgb([240, 240, 240])));
        assert!(extract_signature(&blank, None).is_err());
        assert!(extract_signature(&DynamicImage::new_rgb8(0, 0), None).is_err());

        let mut canvas = RgbaImage::new(40, 20);
        canvas.put_pixel(10, 5, Rgba([1, 2, 3, 255]));
        canvas.put_pixel(20, 12, Rgba([1, 2, 3, 255]));
        let t = trim_transparent(&canvas).unwrap();
        assert_eq!((t.width(), t.height()), (11, 8));
        assert!(trim_transparent(&RgbaImage::new(4, 4)).is_none());

        let page = DynamicImage::ImageLuma8(GrayImage::from_pixel(300, 300, image::Luma([255])));
        let out = composite(&page, &sig, 250, -10, Some(100)).unwrap();
        assert!(out.to_rgb8().pixels().any(|p| p.0 == [0, 0, 160]));
        assert_eq!(out.dimensions(), (300, 300));
        assert!(composite(&page, &sig, 0, 0, Some(0)).is_err());
        assert!(composite(&page, &RgbaImage::new(0, 0), 0, 0, None).is_err());
        // Lớp nửa trong suốt trộn đúng.
        let half = RgbaImage::from_pixel(1, 1, Rgba([0, 0, 0, 128]));
        let o = composite(&page, &half, 0, 0, None).unwrap();
        assert_eq!(o.to_rgb8().get_pixel(0, 0).0, [127, 127, 127]);
    }
}
