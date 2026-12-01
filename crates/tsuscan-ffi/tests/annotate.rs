//! P7b qua đúng bề mặt API Dart gọi: lớp chú thích, làm phẳng, che xóa hẳn, chữ ký lưu sẵn.

use std::io::Cursor;
use std::path::PathBuf;

use tsuscan_ffi::api::error::{ApiErrorKind, ApiResult};
use tsuscan_ffi::api::library::{LibraryHandle, generate_db_key};

struct TempDir(PathBuf);

impl TempDir {
    fn new(name: &str) -> Self {
        let p = std::env::temp_dir().join(format!("tsuscan-ffi-ann-{name}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&p);
        Self(p)
    }
    fn path(&self) -> String {
        self.0.to_string_lossy().into_owned()
    }
}

impl Drop for TempDir {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn encode(img: &image::DynamicImage) -> Vec<u8> {
    let mut out = Cursor::new(Vec::new());
    assert!(img.write_to(&mut out, image::ImageFormat::Png).is_ok());
    out.into_inner()
}

fn white_page(w: u32, h: u32) -> Vec<u8> {
    encode(&image::DynamicImage::ImageRgb8(image::RgbImage::from_pixel(
        w,
        h,
        image::Rgb([250, 250, 250]),
    )))
}

fn setup(dir: &TempDir) -> ApiResult<(LibraryHandle, String)> {
    let lib = LibraryHandle::create(dir.path(), generate_db_key()?)?;
    let doc = lib.create_document("Hợp đồng".into(), None)?;
    let page = lib.import_image_page(doc.clone(), white_page(200, 100))?;
    Ok((lib, page))
}

fn decoded(lib: &LibraryHandle, page: &str) -> ApiResult<image::RgbImage> {
    let bytes = lib.page_image(page.to_owned())?;
    Ok(image::load_from_memory(&bytes).map_or_else(|_| image::RgbImage::new(1, 1), |i| i.to_rgb8()))
}

#[test]
fn layer_save_sanitize_rotate() -> ApiResult<()> {
    let dir = TempDir::new("layer");
    let (lib, page) = setup(&dir)?;
    assert_eq!(lib.page_annotations(page.clone())?, None);
    let json = r#"{"v":1,"items":[{"t":"pen","c":4278190080,"w":0.01,"pts":[0.1,0.2,0.3,0.4]}]}"#;
    lib.set_page_annotations(page.clone(), Some(json.into()))?;
    let back = lib.page_annotations(page.clone())?.unwrap_or_default();
    assert!(back.contains(r#""t":"pen""#));

    // Dữ liệu lạ bị từ chối, lớp cũ còn nguyên.
    let evil = r#"{"v":1,"items":[{"t":"pen","c":1,"w":0.01,"pts":[0,0,1,1]}],"script":"x"}"#;
    let res = lib.set_page_annotations(page.clone(), Some(evil.into()));
    assert!(matches!(res, Err(e) if e.kind == ApiErrorKind::InvalidInput));
    assert_eq!(lib.page_annotations(page.clone())?, Some(back));

    // Xoay trang ⇒ lớp xoay theo: (0.1, 0.2) → (0.8, 0.1).
    lib.rotate_page(page.clone(), 1)?;
    let rotated = lib.page_annotations(page.clone())?.unwrap_or_default();
    assert!(rotated.contains("[0.8,0.1,"), "{rotated}");

    // Lớp rỗng ⇒ xóa.
    lib.set_page_annotations(page.clone(), Some(r#"{"v":1,"items":[]}"#.into()))?;
    assert_eq!(lib.page_annotations(page.clone())?, None);
    Ok(())
}

#[test]
fn flatten_burns_overlay_and_clears_layer() -> ApiResult<()> {
    let dir = TempDir::new("flat");
    let (lib, page) = setup(&dir)?;
    lib.set_page_annotations(
        page.clone(),
        Some(r#"{"v":1,"items":[{"t":"pen","c":4278190080,"w":0.01,"pts":[0,0,1,1]}]}"#.into()),
    )?;
    // Lớp vẽ ở nửa độ phân giải (100x50): ô đỏ đặc 10x10 tại (10,10).
    let overlay = image::RgbaImage::from_fn(100, 50, |x, y| {
        if (10..20).contains(&x) && (10..20).contains(&y) {
            image::Rgba([220, 0, 0, 255])
        } else {
            image::Rgba([0, 0, 0, 0])
        }
    });
    lib.flatten_page(page.clone(), encode(&image::DynamicImage::ImageRgba8(overlay)))?;
    let img = decoded(&lib, &page)?;
    assert_eq!(img.dimensions(), (200, 100));
    let p = img.get_pixel(30, 30).0;
    assert!(p[0] > 180 && p[1] < 60, "{p:?}");
    assert!(img.get_pixel(150, 80).0[1] > 230);
    assert_eq!(lib.page_annotations(page.clone())?, None);

    // Sai tỉ lệ ⇒ từ chối.
    let wrong = image::DynamicImage::ImageRgba8(image::RgbaImage::new(50, 50));
    let res = lib.flatten_page(page, encode(&wrong));
    assert!(matches!(res, Err(e) if e.kind == ApiErrorKind::InvalidInput));
    Ok(())
}

#[test]
fn redact_blackens_pixels_and_drops_ocr() -> ApiResult<()> {
    let dir = TempDir::new("redact");
    let (lib, page) = setup(&dir)?;
    let n = lib.redact_page(page.clone(), vec![0.25, 0.2, 0.5, 0.3])?;
    assert_eq!(n, 1);
    let img = decoded(&lib, &page)?;
    // Giữa vùng che: đen (JPEG có thể lệch vài mức).
    for (x, y) in [(60, 30), (100, 35), (140, 45)] {
        let p = img.get_pixel(x, y).0;
        assert!(p.iter().all(|&c| c < 12), "({x},{y}) {p:?}");
    }
    assert!(img.get_pixel(10, 90).0.iter().all(|&c| c > 230));
    let pages = lib.list_pages(lib.list_documents(None, true, None, 10, 0)?.items[0].id.clone())?;
    assert_eq!(pages[0].ocr_text, "");

    for bad in [vec![], vec![0.1, 0.1, 0.1], vec![f64::NAN, 0.0, 0.1, 0.1]] {
        let res = lib.redact_page(page.clone(), bad);
        assert!(matches!(res, Err(e) if e.kind == ApiErrorKind::InvalidInput));
    }
    Ok(())
}

#[test]
fn signatures_sanitized_and_listed() -> ApiResult<()> {
    let dir = TempDir::new("sig");
    let (lib, _) = setup(&dir)?;
    // Nét vẽ tay giữa khung trong suốt lớn ⇒ được cắt sát.
    let drawn = image::RgbaImage::from_fn(400, 200, |x, y| {
        if (100..300).contains(&x) && (90..110).contains(&y) {
            image::Rgba([0, 0, 120, 255])
        } else {
            image::Rgba([0, 0, 0, 0])
        }
    });
    let id = lib.add_signature(
        "Chữ ký chính".into(),
        encode(&image::DynamicImage::ImageRgba8(drawn)),
    )?;
    let list = lib.list_signatures()?;
    assert_eq!(list.len(), 1);
    assert_eq!((list[0].width, list[0].height), (200, 20));
    let png = lib.signature_png(id.clone())?;
    assert!(png.starts_with(b"\x89PNG"));
    lib.rename_signature(id.clone(), "Ký tắt".into())?;
    assert_eq!(lib.list_signatures()?[0].name, "Ký tắt");

    let empty = encode(&image::DynamicImage::ImageRgba8(image::RgbaImage::new(10, 10)));
    let res = lib.add_signature("Trống".into(), empty);
    assert!(matches!(res, Err(e) if e.kind == ApiErrorKind::InvalidInput));
    let res = lib.add_signature("  ".into(), lib.signature_png(id.clone())?);
    assert!(matches!(res, Err(e) if e.kind == ApiErrorKind::InvalidInput));

    lib.delete_signature(id.clone())?;
    assert_eq!(lib.list_signatures()?.len(), 0);
    let res = lib.signature_png(id);
    assert!(matches!(res, Err(e) if e.kind == ApiErrorKind::NotFound));
    Ok(())
}
