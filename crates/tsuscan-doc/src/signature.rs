//! Chữ ký tay: tách nét mực từ ảnh chụp chữ ký trên giấy thành ảnh nền trong suốt, rồi đóng lên trang.
//!
//! Đây là chữ ký HÌNH (như ký tay lên bản in), KHÔNG phải chữ ký số PAdES - không chứng minh tính toàn vẹn.

use image::{DynamicImage, RgbaImage};

use crate::error::{DocError, Result};
use crate::model::Page;

/// Tách chữ ký: nền giấy → trong suốt, nét mực → màu `ink` (None = giữ màu mực gốc), độ đục theo độ đậm nét.
/// Ảnh ra được cắt sát nét (chừa lề 2%).
///
/// # Errors
/// [`DocError::InvalidArgument`] khi ảnh rỗng hoặc không thấy nét mực.
pub fn extract(img: &DynamicImage, ink: Option<[u8; 3]>) -> Result<RgbaImage> {
    tsuscan_imaging::annotate::extract_signature(img, ink).map_err(|e| match e {
        tsuscan_imaging::ImagingError::InvalidArgument(m) => DocError::InvalidArgument(m),
        _ => DocError::InvalidArgument("ảnh chữ ký không hợp lệ"),
    })
}

/// Đóng chữ ký lên trang tại (x, y) góc trên-trái, rộng `width` điểm ảnh (giữ tỉ lệ). Trộn alpha thẳng vào ảnh
/// trang (ảnh trang thành RGB).
///
/// # Errors
/// [`DocError::InvalidArgument`] khi kích thước/tọa độ không hợp lệ.
pub fn stamp(page: &mut Page, sig: &RgbaImage, x: i64, y: i64, width: u32) -> Result<()> {
    if width == 0 || sig.width() == 0 || sig.height() == 0 || width > 20_000 {
        return Err(DocError::InvalidArgument("kích thước chữ ký không hợp lệ"));
    }
    page.image = tsuscan_imaging::annotate::composite(&page.image, sig, x, y, Some(width))
        .map_err(|_| DocError::InvalidArgument("kích thước chữ ký không hợp lệ"))?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use image::{Rgb, RgbImage};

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
    fn extracts_and_stamps() {
        let sig = extract(&photo(), Some([0, 0, 160])).unwrap();
        assert!(
            sig.width() < 120 && sig.height() < 60,
            "{}x{}",
            sig.width(),
            sig.height()
        );
        assert!(sig.pixels().any(|p| p.0[3] == 255));
        assert!(sig.pixels().any(|p| p.0[3] == 0));
        let mut page = Page::new(DynamicImage::ImageRgb8(RgbImage::from_pixel(
            300,
            300,
            Rgb([255, 255, 255]),
        )));
        stamp(&mut page, &sig, 250, -10, 100).unwrap();
        let rgb = page.image.to_rgb8();
        assert!(rgb.pixels().any(|p| p.0 == [0, 0, 160]));
        assert!(stamp(&mut page, &sig, 0, 0, 0).is_err());
    }

    #[test]
    fn rejects_blank() {
        let blank = DynamicImage::ImageRgb8(RgbImage::from_pixel(50, 50, Rgb([240, 240, 240])));
        assert!(extract(&blank, None).is_err());
        assert!(extract(&DynamicImage::new_rgb8(0, 0), None).is_err());
    }
}
