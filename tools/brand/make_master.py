"""Sinh MASTER logo Tsu Scan từ ảnh gốc duy nhất (BRAND_ASSETS.md mục 15).

    assets/brand/source/original/logo-tsuscan.png   ảnh gốc chủ dự án giao (1408x768: ô bo góc nền navy, cú + tia quét,
                                                     dấu ✦ ở góc) - BẤT BIẾN, SHA-256 ghi trong assets/brand/README.md
    ->  assets/brand/source/master/tsuscan-mark.png        biểu tượng nền TRONG SUỐT, vuông, giữ quầng sáng (nền Tối)
        assets/brand/source/master/tsuscan-mark-light.png  như trên, lõi trắng của tia quét đổi sang navy (nền Sáng)

Cách làm:
  1. Cắt vùng biểu tượng trong lòng ô (bỏ ô bo góc, nền ngoài và dấu ✦ - toạ độ ở assets/brand/brand.json).
  2. Phóng x4 bằng Real-ESRGAN `anime6b` (Wang và cộng sự, ICCVW 2021, BSD-3) - nét minh hoạ gọn, không vỡ hạt.
     Trọng số chính thức github.com/xinntao/Real-ESRGAN, kiểm SHA-256 trước khi nạp, `torch.load(weights_only=True)`.
  3. Tách nền navy đơn sắc bằng KHỬ PHA TRỘN: a = độ lệch so với nền, F = (C - (1-a)·nền)/a - quầng sáng của tia quét
     và nét cú thành bán trong suốt thay vì viền navy bẩn khi đặt lên nền khác.
  4. Bỏ vết rời (nhiễu nén), cắt sát, đệm vuông.

Môi trường (ngoài repo, 0 đồng):
    python3 -m venv ~/.cache/tsuscan-brand/venv
    ~/.cache/tsuscan-brand/venv/bin/pip install -r tools/brand/requirements.txt \\
        --extra-index-url https://download.pytorch.org/whl/cpu
    ~/.cache/tsuscan-brand/venv/bin/python -I tools/brand/make_master.py

Master được COMMIT; `build_brand.py` chỉ đọc master (CI không chạy lại AI).
"""
from __future__ import annotations

import hashlib
import json
import os
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
BRAND = ROOT / 'assets' / 'brand'
CONFIG = json.loads((BRAND / 'brand.json').read_text(encoding='utf-8'))
ORIGINAL = BRAND / 'source' / 'original' / CONFIG['source']['file']
MASTER = BRAND / 'source' / 'master'
CACHE = Path(os.environ.get('TSUSCAN_BRAND_CACHE', Path.home() / '.cache' / 'tsuscan-brand' / 'models'))

SR_MODEL = (
    'https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.2.4/RealESRGAN_x4plus_anime_6B.pth',
    'f872d837d3c90ed2e05227bed711af5671a6fd1c9f7d7e91c911a61f155e99da',
    6,
)


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, 'rb') as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b''):
            digest.update(chunk)
    return digest.hexdigest()


# ---------------------------------------------------------------- Real-ESRGAN (RRDBNet, kiến trúc gốc)
def build_rrdb_net(num_blocks: int):
    import torch
    import torch.nn.functional as F
    from torch import nn

    class ResidualDenseBlock(nn.Module):
        def __init__(self, nf=64, gc=32):
            super().__init__()
            self.conv1 = nn.Conv2d(nf, gc, 3, 1, 1)
            self.conv2 = nn.Conv2d(nf + gc, gc, 3, 1, 1)
            self.conv3 = nn.Conv2d(nf + 2 * gc, gc, 3, 1, 1)
            self.conv4 = nn.Conv2d(nf + 3 * gc, gc, 3, 1, 1)
            self.conv5 = nn.Conv2d(nf + 4 * gc, nf, 3, 1, 1)
            self.lrelu = nn.LeakyReLU(0.2, inplace=True)

        def forward(self, x):
            x1 = self.lrelu(self.conv1(x))
            x2 = self.lrelu(self.conv2(torch.cat((x, x1), 1)))
            x3 = self.lrelu(self.conv3(torch.cat((x, x1, x2), 1)))
            x4 = self.lrelu(self.conv4(torch.cat((x, x1, x2, x3), 1)))
            return self.conv5(torch.cat((x, x1, x2, x3, x4), 1)) * 0.2 + x

    class RRDB(nn.Module):
        def __init__(self, nf=64, gc=32):
            super().__init__()
            self.rdb1, self.rdb2, self.rdb3 = (ResidualDenseBlock(nf, gc) for _ in range(3))

        def forward(self, x):
            return self.rdb3(self.rdb2(self.rdb1(x))) * 0.2 + x

    class RRDBNet(nn.Module):
        def __init__(self, nb, nf=64, gc=32):
            super().__init__()
            self.conv_first = nn.Conv2d(3, nf, 3, 1, 1)
            self.body = nn.Sequential(*[RRDB(nf, gc) for _ in range(nb)])
            self.conv_body = nn.Conv2d(nf, nf, 3, 1, 1)
            self.conv_up1 = nn.Conv2d(nf, nf, 3, 1, 1)
            self.conv_up2 = nn.Conv2d(nf, nf, 3, 1, 1)
            self.conv_hr = nn.Conv2d(nf, nf, 3, 1, 1)
            self.conv_last = nn.Conv2d(nf, 3, 3, 1, 1)
            self.lrelu = nn.LeakyReLU(0.2, inplace=True)

        def forward(self, x):
            feat = self.conv_first(x)
            feat = feat + self.conv_body(self.body(feat))
            feat = self.lrelu(self.conv_up1(F.interpolate(feat, scale_factor=2, mode='nearest')))
            feat = self.lrelu(self.conv_up2(F.interpolate(feat, scale_factor=2, mode='nearest')))
            return self.conv_last(self.lrelu(self.conv_hr(feat)))

    return RRDBNet(num_blocks)


def upscale_x4(rgb: np.ndarray) -> np.ndarray:
    """rgb float32 HxWx3 (0..1) -> 4H x 4W x 3; đệm phản chiếu 8px để mép không méo."""
    import torch

    url, expected_sha, num_blocks = SR_MODEL
    CACHE.mkdir(parents=True, exist_ok=True)
    weights = CACHE / url.rsplit('/', 1)[1]
    if not weights.exists():
        print(f'tải trọng số {weights.name} ...')
        urllib.request.urlretrieve(url, weights)  # noqa: S310 - URL https cố định, kiểm SHA-256 ngay dưới
    actual_sha = sha256_file(weights)
    if actual_sha != expected_sha:
        sys.exit(f'LỖI: SHA-256 {weights.name} = {actual_sha}, cần {expected_sha} - từ chối nạp')
    state = torch.load(weights, map_location='cpu', weights_only=True)
    state = state.get('params_ema', state.get('params', state))
    net = build_rrdb_net(num_blocks)
    net.load_state_dict(state, strict=True)
    net.eval()
    torch.set_num_threads(max(1, os.cpu_count() or 1))
    pad = 8
    padded = np.pad(rgb, ((pad, pad), (pad, pad), (0, 0)), mode='reflect')
    tensor = torch.from_numpy(padded.transpose(2, 0, 1).copy()).unsqueeze(0)
    with torch.inference_mode():
        out = net(tensor).squeeze(0).clamp_(0, 1).numpy().transpose(1, 2, 0)
    return out[pad * 4 : -pad * 4, pad * 4 : -pad * 4]


# ---------------------------------------------------------------- tách nền
def unblend_background(rgb: np.ndarray, background: np.ndarray, low: float, high: float) -> np.ndarray:
    """Khử pha trộn nền đơn sắc: độ lệch d <= low ⇒ trong suốt, >= high ⇒ đặc; giữa là quầng bán trong suốt.

    Màu tiền cảnh khôi phục bằng F = (C - (1-a)·nền)/a để mép không mang viền navy khi đặt lên nền khác.
    """
    deviation = np.abs(rgb - background).max(axis=2)
    alpha = np.clip((deviation - low) / (high - low), 0.0, 1.0)
    safe_alpha = np.maximum(alpha, 1e-4)[..., None]
    foreground = np.clip((rgb - (1.0 - alpha[..., None]) * background) / safe_alpha, 0.0, 1.0)
    foreground[alpha == 0] = 0
    return np.dstack([foreground, alpha]).astype(np.float32)


def drop_specks(rgba: np.ndarray, min_fraction: float) -> np.ndarray:
    """Bỏ vết rời: giữ thành phần alpha > 0,02 có diện tích >= min_fraction thành phần lớn nhất."""
    labels, count = ndimage.label(rgba[..., 3] > 0.02, structure=np.ones((3, 3)))
    if count <= 1:
        return rgba
    sizes = ndimage.sum(np.ones(labels.shape), labels, index=np.arange(1, count + 1))
    keep = np.isin(labels, np.arange(1, count + 1)[sizes >= sizes.max() * min_fraction])
    out = rgba.copy()
    out[~keep] = 0
    return out


def trim_square(rgba: np.ndarray, pad_fraction: float) -> np.ndarray:
    ys, xs = np.nonzero(rgba[..., 3] > 0.004)
    cropped = rgba[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]
    height, width = cropped.shape[:2]
    side = max(height, width)
    side += 2 * int(round(side * pad_fraction))
    out = np.zeros((side, side, 4), np.float32)
    top, left = (side - height) // 2, (side - width) // 2
    out[top : top + height, left : left + width] = cropped
    return out


def to_light_variant(rgba: np.ndarray, ink: np.ndarray) -> np.ndarray:
    """Bản nền Sáng: điểm ảnh gần trắng (lõi tia quét, mắt cú) pha dần sang `ink` để vẫn ≥ 3:1 trên nền trắng."""
    rgb = rgba[..., :3]
    whiteness = np.clip((rgb.min(axis=2) - 0.55) / 0.35, 0.0, 1.0)[..., None]
    out = rgba.copy()
    out[..., :3] = rgb * (1.0 - whiteness) + ink * whiteness
    return out


def save_rgba(rgba: np.ndarray, name: str) -> None:
    MASTER.mkdir(parents=True, exist_ok=True)
    image = Image.fromarray(np.round(np.clip(rgba, 0, 1) * 255).astype(np.uint8), 'RGBA')
    image.save(MASTER / name, optimize=True)
    print(f'  {name}: {image.width}x{image.height}')


def main() -> None:
    source_cfg = CONFIG['source']
    actual_sha = sha256_file(ORIGINAL)
    if actual_sha != source_cfg['sha256']:
        sys.exit(f'LỖI: ảnh gốc đổi (SHA-256 {actual_sha}) - cập nhật brand.json + README trước khi sinh lại')

    image = np.asarray(Image.open(ORIGINAL).convert('RGB'), np.float32) / 255.0
    x0, y0, x1, y1 = source_cfg['mark_crop']
    crop = image[y0:y1, x0:x1]
    background = np.array(source_cfg['tile_background_rgb'], np.float32) / 255.0

    print('Real-ESRGAN anime6b x4 ...')
    big = upscale_x4(crop)
    rgba = unblend_background(big, background, low=source_cfg['unblend_low'], high=source_cfg['unblend_high'])
    rgba = drop_specks(rgba, min_fraction=0.002)
    mark = trim_square(rgba, pad_fraction=0.0)
    save_rgba(mark, 'tsuscan-mark.png')
    ink = np.array(CONFIG['colors']['ink_on_light_rgb'], np.float32) / 255.0
    save_rgba(to_light_variant(mark, ink), 'tsuscan-mark-light.png')


if __name__ == '__main__':
    main()
