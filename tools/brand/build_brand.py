"""Sinh MỌI tài sản nhận diện TsuScan từ master (BRAND_ASSETS.md mục 7, 12, 15). Đổi logo = thay ảnh gốc + 2 lệnh.

    python -I tools/brand/build_brand.py          # sinh lại (cần Pillow có AVIF/WebP - venv ~/.cache/tsuscan-brand)
    python3 -I tools/brand/build_brand.py --check # CI: chỉ thư viện chuẩn - mọi tệp khớp MANIFEST.json, không thừa/thiếu

Đầu vào: assets/brand/source/master/tsuscan-mark{,-light}.png (do make_master.py sinh) + assets/brand/brand.json.
Đầu ra:
  assets/brand/dist/            kho dùng cho website/cửa hàng/tài liệu (AVIF → WebP → PNG cho <picture>)
  apps/app/{android,ios,macos,windows,web}/...  icon ứng dụng theo quy ước từng nền tảng
  apps/app/assets/brand/        dấu hiệu dùng trong giao diện app (1x/2x/3x)
  assets/brand/MANIFEST.json    SHA-256 của nguồn, công cụ và mọi tệp sinh ra

Quy tắc: chỉ THU NHỎ từ master (LANCZOS, giữ alpha, khử nhân trước khi co để mép không viền tối); `.ico` nhiều lớp
16-256; icon nền tảng là ô nền liền theo quy ước HĐH, giao diện dùng dấu hiệu nền trong suốt.
"""
from __future__ import annotations

import hashlib
import io
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BRAND = ROOT / 'assets' / 'brand'
DIST = BRAND / 'dist'
MANIFEST = BRAND / 'MANIFEST.json'
APP = ROOT / 'apps' / 'app'
TRACKED_SOURCES = [
    'assets/brand/brand.json',
    'assets/brand/source/original/logo-tsuscan.png',
    'assets/brand/source/master/tsuscan-mark.png',
    'assets/brand/source/master/tsuscan-mark-light.png',
    'tools/brand/make_master.py',
    'tools/brand/build_brand.py',
]


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def relative(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


# ================================================================ --check (thư viện chuẩn)
def check() -> int:
    if not MANIFEST.exists():
        print('LỖI: thiếu assets/brand/MANIFEST.json - chạy tools/brand/build_brand.py')
        return 1
    manifest = json.loads(MANIFEST.read_text(encoding='utf-8'))
    problems: list[str] = []
    for section in ('sources', 'outputs'):
        for rel_path, expected in manifest[section].items():
            path = ROOT / rel_path
            if not path.is_file():
                problems.append(f'thiếu {rel_path}')
            elif path.stat().st_size == 0:
                problems.append(f'rỗng {rel_path}')
            elif sha256_bytes(path.read_bytes()) != expected:
                problems.append(f'lệch {rel_path} (sửa tay hoặc chưa chạy lại build_brand.py)')
    declared = set(manifest['outputs'])
    for path in sorted(DIST.rglob('*')):
        if path.is_file() and relative(path) not in declared:
            problems.append(f'thừa {relative(path)} (không do build_brand.py sinh)')
    for problem in problems:
        print(f'LỖI tài sản nhận diện: {problem}')
    if problems:
        return 1
    print(f'Tài sản nhận diện khớp MANIFEST: {len(manifest["sources"])} nguồn, {len(manifest["outputs"])} tệp sinh.')
    return 0


# ================================================================ sinh (Pillow)
def build() -> int:
    import numpy as np
    from PIL import Image, ImageDraw, ImageFont

    config = json.loads((BRAND / 'brand.json').read_text(encoding='utf-8'))
    icon_cfg = config['icon']
    outputs: dict[str, str] = {}

    def hex_rgb(value: str) -> tuple[int, int, int]:
        value = value.lstrip('#')
        return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))  # type: ignore[return-value]

    tile_edge = np.array(hex_rgb(config['colors']['tile_background']), np.float32) / 255.0
    tile_center = np.array(hex_rgb(config['colors']['tile_background_center']), np.float32) / 255.0

    def load_master(name: str) -> np.ndarray:
        return np.asarray(Image.open(BRAND / 'source' / 'master' / name).convert('RGBA'), np.float32) / 255.0

    # Master có nét tới sát mép (quầng sáng tia quét cột 2..1664/1666) ⇒ mọi bản thu nhỏ chạm mép và bị cắt mất nét
    # (HD-0159, BRAND_ASSETS.md 15.2 điểm 1). Chừa lề trong suốt MARGIN mỗi cạnh TRƯỚC khi sinh mọi cỡ; KEEP là phần
    # nội dung còn lại trên cạnh ảnh đã đệm - icon chia cho KEEP để dấu hiệu giữ nguyên cỡ nhìn thấy như trước.
    margin = 0.08
    keep = 1 - 2 * margin

    def pad(rgba: np.ndarray) -> np.ndarray:
        n = rgba.shape[0]
        out_n = int(round(n / keep))
        out = np.zeros((out_n, out_n, 4), np.float32)
        off = (out_n - n) // 2
        out[off : off + n, off : off + n] = rgba
        return out

    mark = pad(load_master('tsuscan-mark.png'))
    mark_light = pad(load_master('tsuscan-mark-light.png'))

    def to_image(rgba: np.ndarray) -> Image.Image:
        return Image.fromarray(np.round(np.clip(rgba, 0, 1) * 255).astype(np.uint8), 'RGBA')

    def resize(rgba: np.ndarray, size: int) -> np.ndarray:
        """Co LANCZOS trên màu ĐÃ NHÂN alpha (tránh viền tối quanh nét), rồi khử nhân lại."""
        premultiplied = rgba.copy()
        premultiplied[..., :3] *= rgba[..., 3:4]
        channels = [
            np.asarray(Image.fromarray(premultiplied[..., c]).resize((size, size), Image.LANCZOS), np.float32)
            for c in range(4)
        ]
        out = np.clip(np.dstack(channels), 0, 1)
        alpha = out[..., 3:4]
        out[..., :3] = np.where(alpha > 1e-4, out[..., :3] / np.maximum(alpha, 1e-4), 0)
        return np.clip(out, 0, 1)

    def over(base: np.ndarray, top: np.ndarray, left: int, upper: int) -> None:
        h, w = top.shape[:2]
        region = base[upper : upper + h, left : left + w]
        a_top = top[..., 3:4]
        a_base = region[..., 3:4]
        a_out = a_top + a_base * (1 - a_top)
        rgb = (top[..., :3] * a_top + region[..., :3] * a_base * (1 - a_top)) / np.maximum(a_out, 1e-6)
        region[..., :3] = np.where(a_out > 0, rgb, 0)
        region[..., 3:4] = a_out

    def background(size: int) -> np.ndarray:
        """Nền ô của logo gốc: navy, sáng nhẹ ở tâm (dải toả tròn)."""
        ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
        r = np.sqrt((xs - size / 2 + 0.5) ** 2 + (ys - size / 2 + 0.5) ** 2) / (size * 0.62)
        t = np.clip(r, 0, 1)[..., None]
        rgb = tile_center * (1 - t) + tile_edge * t
        return np.dstack([rgb, np.ones((size, size, 1), np.float32)])

    def squircle_mask(size: int, exponent: float, inset: float = 0.0) -> np.ndarray:
        ss = 4
        n = size * ss
        coords = (np.arange(n, dtype=np.float32) + 0.5) / n * 2 - 1
        half = 1.0 - inset * 2
        xs, ys = np.meshgrid(coords / half, coords / half)
        inside = (np.abs(xs) ** exponent + np.abs(ys) ** exponent) <= 1.0
        return inside.reshape(size, ss, size, ss).mean(axis=(1, 3)).astype(np.float32)

    def tile(size: int, mark_scale: float, shape: str, inset: float = 0.0) -> np.ndarray:
        """shape: 'square' (nền liền, không trong suốt) | 'squircle' (góc trong suốt)."""
        canvas = background(size)
        mark_px = int(round(size * (1 - inset * 2) * mark_scale / keep))
        offset = (size - mark_px) // 2
        over(canvas, resize(mark, mark_px), offset, offset)
        if shape == 'squircle':
            canvas[..., 3] *= squircle_mask(size, icon_cfg['squircle_exponent'], inset)
        return canvas

    def sharpen_small(image: Image.Image, size: int) -> Image.Image:
        from PIL import ImageFilter

        return image.filter(ImageFilter.UnsharpMask(radius=0.6, percent=60, threshold=1)) if size <= 64 else image

    def save(image: Image.Image, path: Path, fmt: str | None = None, **params) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        buffer = io.BytesIO()
        fmt = fmt or {'.png': 'PNG', '.webp': 'WEBP', '.avif': 'AVIF', '.ico': 'ICO', '.icns': 'ICNS'}[path.suffix]
        if fmt == 'PNG':
            params.setdefault('optimize', True)
        image.save(buffer, fmt, **params)
        data = buffer.getvalue()
        path.write_bytes(data)
        outputs[relative(path)] = sha256_bytes(data)

    def save_web_set(rgba: np.ndarray, stem: Path) -> None:
        image = to_image(rgba)
        save(image, stem.with_suffix('.png'))
        save(image, stem.with_suffix('.webp'), quality=90, method=6)
        save(image, stem.with_suffix('.avif'), quality=70, speed=2)

    squircle_master = tile(1024, icon_cfg['mark_scale_in_tile'], 'squircle')
    square_master = tile(1024, icon_cfg['mark_scale_in_tile'], 'square')
    maskable_master = tile(1024, icon_cfg['mark_scale_maskable'], 'square')

    def icon(master: np.ndarray, size: int) -> Image.Image:
        return sharpen_small(to_image(resize(master, size)), size)

    # ------------------------------------------------ dist/logo: dấu hiệu nền trong suốt (giao diện)
    for size in (32, 64, 128, 256, 512, 1024):
        save_web_set(resize(mark, size), DIST / 'logo' / f'tsuscan-mark-{size}')
        save_web_set(resize(mark_light, size), DIST / 'logo' / f'tsuscan-mark-light-{size}')

    # ------------------------------------------------ dist/favicon (BRAND_ASSETS.md mục 12.1)
    ico_sizes = [16, 24, 32, 48, 64, 128, 256]
    ico_base = to_image(resize(squircle_master, 256))
    save(ico_base, DIST / 'favicon' / 'favicon.ico', sizes=[(s, s) for s in ico_sizes])
    for size in (16, 32, 48, 96):
        save(icon(squircle_master, size), DIST / 'favicon' / f'favicon-{size}x{size}.png')
    save(icon(square_master, 180).convert('RGB'), DIST / 'favicon' / 'apple-touch-icon.png')
    for size in (192, 512):
        save(icon(squircle_master, size), DIST / 'favicon' / f'android-chrome-{size}x{size}.png')
        save(icon(maskable_master, size), DIST / 'favicon' / f'maskable-{size}x{size}.png')

    # ------------------------------------------------ dist/app-icon (cửa hàng, nền tảng)
    for size in (256, 512, 1024):
        save(icon(square_master, size).convert('RGB'), DIST / 'app-icon' / f'tsuscan-app-icon-{size}.png')
        save(icon(squircle_master, size), DIST / 'app-icon' / f'tsuscan-app-icon-squircle-{size}.png')
    save(icon(square_master, 512).convert('RGB'), DIST / 'app-icon' / 'google-play-icon-512.png')
    windows_ico = to_image(resize(squircle_master, 256))
    save(windows_ico, DIST / 'app-icon' / 'tsuscan-app.ico', sizes=[(s, s) for s in ico_sizes])
    # macOS: lưới Apple - ô 824/1024 giữa khung trong suốt
    macos_master = tile(1024, icon_cfg['mark_scale_in_tile'], 'squircle', inset=100 / 1024)
    save(to_image(macos_master), DIST / 'app-icon' / 'tsuscan.icns')

    # Android adaptive: nền liền + tiền cảnh 108dp (vùng an toàn 66dp) + đơn sắc cho themed icon
    def adaptive_foreground(size: int, monochrome: bool = False) -> np.ndarray:
        canvas = np.zeros((size, size, 4), np.float32)
        mark_px = int(round(size * icon_cfg['mark_scale_adaptive_foreground'] / keep))
        scaled = resize(mark, mark_px)
        if monochrome:
            # themed icon chỉ dùng alpha: bỏ quầng mờ (alpha thấp) để nét không loang thành vệt trắng
            scaled = scaled.copy()
            scaled[..., :3] = 1.0
            scaled[..., 3] = np.clip((scaled[..., 3] - 0.45) / 0.4, 0, 1)
        offset = (size - mark_px) // 2
        over(canvas, scaled, offset, offset)
        return canvas

    save(to_image(background(1024)).convert('RGB'), DIST / 'app-icon' / 'android-adaptive-background-1024.png')
    save(to_image(adaptive_foreground(1024)), DIST / 'app-icon' / 'android-adaptive-foreground-1024.png')
    save(to_image(adaptive_foreground(1024, True)), DIST / 'app-icon' / 'android-adaptive-monochrome-1024.png')

    # ------------------------------------------------ dist/social: og-image + ảnh đại diện
    font_dir = APP / 'assets' / 'fonts'
    og = background(1200)[285:915].copy()  # 1200x630, giữ dải toả ở giữa
    og_mark = resize(mark, round(440 / keep))  # nội dung vẫn 440 px như trước, lề đệm trong suốt
    over(og, og_mark, 110 - (og_mark.shape[0] - 440) // 2, 95 - (og_mark.shape[0] - 440) // 2)
    og_image = to_image(og)
    draw = ImageDraw.Draw(og_image)
    title_font = ImageFont.truetype(str(font_dir / 'Inter-Bold.ttf'), 96)
    body_font = ImageFont.truetype(str(font_dir / 'Inter-Medium.ttf'), 34)
    draw.text((600, 200), 'TsuScan', font=title_font, fill=(239, 246, 255))
    for row, line in enumerate(('Quét, nhận dạng chữ tiếng Việt', 'Dữ liệu không rời thiết bị')):
        if draw.textlength(line, font=body_font) + 604 > 1160:
            raise SystemExit(f'LỖI: dòng phụ og-image tràn vùng an toàn (1160px): {line}')
        draw.text((604, 330 + row * 48), line, font=body_font, fill=(147, 197, 253))
    save(og_image.convert('RGB'), DIST / 'social' / 'og-image-1200x630.png')
    save(og_image.convert('RGB'), DIST / 'social' / 'og-image-1200x630.webp', quality=88, method=6)
    save(icon(square_master, 500).convert('RGB'), DIST / 'social' / 'avatar-500.png')

    # ------------------------------------------------ cài vào apps/app theo nền tảng
    res = APP / 'android' / 'app' / 'src' / 'main' / 'res'
    densities = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
    for name, factor in densities.items():
        save(icon(squircle_master, int(48 * factor)), res / f'mipmap-{name}' / 'ic_launcher.png')
        fg_px = int(108 * factor)
        save(to_image(resize(adaptive_foreground(1024), fg_px)), res / f'mipmap-{name}' / 'ic_launcher_foreground.png')
        save(to_image(resize(adaptive_foreground(1024, True), fg_px)), res / f'mipmap-{name}' / 'ic_launcher_monochrome.png')
    adaptive_xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<!-- SINH bởi tools/brand/build_brand.py - KHÔNG sửa tay -->\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
        '</adaptive-icon>\n'
    )
    color_xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<!-- SINH bởi tools/brand/build_brand.py - KHÔNG sửa tay -->\n'
        '<resources>\n'
        f'    <color name="ic_launcher_background">{config["colors"]["tile_background"]}</color>\n'
        '</resources>\n'
    )
    for path, text in (
        (res / 'mipmap-anydpi-v26' / 'ic_launcher.xml', adaptive_xml),
        (res / 'values' / 'ic_launcher_background.xml', color_xml),
    ):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding='utf-8')
        outputs[relative(path)] = sha256_bytes(text.encode('utf-8'))

    save(windows_ico, APP / 'windows' / 'runner' / 'resources' / 'app_icon.ico', sizes=[(s, s) for s in ico_sizes])

    web = APP / 'web'
    save(icon(squircle_master, 48), web / 'favicon.png')
    save(ico_base, web / 'favicon.ico', sizes=[(s, s) for s in (16, 24, 32, 48, 64)])
    save(icon(square_master, 180).convert('RGB'), web / 'icons' / 'apple-touch-icon.png')
    for size in (192, 512):
        save(icon(squircle_master, size), web / 'icons' / f'Icon-{size}.png')
        save(icon(maskable_master, size), web / 'icons' / f'Icon-maskable-{size}.png')

    # iOS: vuông, KHÔNG alpha (App Store từ chối alpha); macOS: lưới 824/1024 có bóng trong suốt quanh ô
    ios_set = APP / 'ios' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset'
    for entry in json.loads((ios_set / 'Contents.json').read_text(encoding='utf-8'))['images']:
        points = float(entry['size'].split('x')[0])
        pixels = int(round(points * float(entry['scale'].rstrip('x'))))
        save(icon(square_master, pixels).convert('RGB'), ios_set / entry['filename'])
    macos_set = APP / 'macos' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset'
    for size in (16, 32, 64, 128, 256, 512, 1024):
        save(icon(macos_master, size), macos_set / f'app_icon_{size}.png')

    # Dấu hiệu trong giao diện app (Image.asset tự chọn 2.0x/3.0x)
    ui = APP / 'assets' / 'brand'
    for folder, factor in (('', 1), ('2.0x', 2), ('3.0x', 3)):
        target = ui / folder if folder else ui
        save(to_image(resize(mark, 96 * factor)), target / 'tsuscan-mark.png')
        save(to_image(resize(mark_light, 96 * factor)), target / 'tsuscan-mark-light.png')

    sources = {rel: sha256_bytes((ROOT / rel).read_bytes()) for rel in TRACKED_SOURCES}
    MANIFEST.write_text(
        json.dumps({'sources': sources, 'outputs': dict(sorted(outputs.items()))}, ensure_ascii=False, indent=2) + '\n',
        encoding='utf-8',
    )
    print(f'Đã sinh {len(outputs)} tệp; MANIFEST.json cập nhật.')
    return 0


if __name__ == '__main__':
    sys.exit(check() if '--check' in sys.argv[1:] else build())
