# Bộ nhận diện TsuScan

Logo riêng của sản phẩm (BRAND_ASSETS.md mục 15): **cú + tia quét trên chồng giấy**, xanh lơ/xanh dương trên nền navy.
Chủ dự án giao 04/12/2026. Khối "nhà làm" và liên kết về hệ sinh thái vẫn dùng logo TsuMIND (mục 15.5, mục 16).

## 1. Một ảnh gốc, hai lệnh

| Tầng | Đường dẫn | Ghi chú |
| --- | --- | --- |
| Gốc (BẤT BIẾN) | `source/original/logo-tsuscan.png` | 1408x768 RGBA; ô bo góc nền `#0F243F`, dấu ✦ ở góc (bị loại khi tách) |
| Cấu hình | `brand.json` | Vùng cắt, màu nền ô, ngưỡng tách nền, tỉ lệ dấu hiệu trong icon |
| Master | `source/master/tsuscan-mark{,-light}.png` | 1666x1666, nền trong suốt, giữ quầng sáng - do `tools/brand/make_master.py` sinh, COMMIT |
| Sinh | `dist/**`, icon trong `apps/app/**` | Do `tools/brand/build_brand.py` sinh - `MUST NOT` sửa tay |
| Băm | `MANIFEST.json` | SHA-256 của nguồn, công cụ và 114 tệp sinh; CI chạy `build_brand.py --check` |

SHA-256 ảnh gốc:

```
74f05f9b7eb1f10f33df623c37b0d37efa4404e11b6bfcad7031b22f73bb8f27
```

Đổi logo:

```bash
python3 -m venv ~/.cache/tsuscan-brand/venv
~/.cache/tsuscan-brand/venv/bin/pip install -r tools/brand/requirements.txt --extra-index-url https://download.pytorch.org/whl/cpu
# 1. thay source/original/logo-tsuscan.png, sửa sha256 + mark_crop + màu nền trong brand.json
~/.cache/tsuscan-brand/venv/bin/python -I tools/brand/make_master.py   # ~4 phút CPU (Real-ESRGAN)
# 2. soát mắt master trên nền trắng và nền tối, rồi:
~/.cache/tsuscan-brand/venv/bin/python -I tools/brand/build_brand.py   # ~7 phút (AVIF speed 2)
python3 -I tools/brand/build_brand.py --check                          # cổng CI, chỉ thư viện chuẩn
```

## 2. Cách tách nền (giữ nét, không vỡ điểm ảnh)

1. Cắt vùng biểu tượng trong lòng ô (bỏ ô bo góc, nền ngoài, dấu ✦).
2. **Phóng x4 bằng Real-ESRGAN `anime6b`** (BSD-3, trọng số chính thức kiểm SHA-256, `torch.load(weights_only=True)`) - cùng
   cách bộ TsuMIND (BRAND_ASSETS.md mục 16.1); vùng cắt 468px ⇒ master 1666px, đủ cho icon 1024 mà chỉ cần THU NHỎ.
3. **Khử pha trộn nền navy**: `a` theo độ lệch so với nền, `F = (C - (1-a)·nền)/a` ⇒ quầng sáng của tia quét thành bán
   trong suốt, không viền navy bẩn khi đặt lên nền khác.
4. Bản `-light`: điểm ảnh gần trắng (lõi tia quét, con ngươi) pha sang navy để đọc được trên nền Sáng.
5. Thu nhỏ: LANCZOS trên màu **đã nhân alpha** rồi khử nhân (mép không tối), làm nét nhẹ ở ≤ 64px.

**Đã thử và loại - vector hoá tự động (`vtracer`, 04/12/2026)**: SVG 654 KB (nặng hơn PNG 1024), mất quầng sáng và dải
màu. Giống kết luận của bộ TsuMIND; SVG chỉ có khi chủ dự án giao tệp vector gốc. Thay vào đó giao diện web dùng
`<picture>` AVIF → WebP → PNG đa độ phân giải (32-1024), sắc nét ở mọi mật độ điểm ảnh.

## 3. Dùng ở đâu

| Dấu hiệu | Tệp | Dùng khi |
| --- | --- | --- |
| Dấu hiệu nền trong suốt | `dist/logo/tsuscan-mark{,-light}-{32..1024}.{avif,webp,png}` | Website, tài liệu, README (`-light` cho nền Sáng) |
| Favicon + PWA | `dist/favicon/`: `favicon.ico` (16-256, 7 lớp), `favicon-{16,32,48,96}x*.png`, `apple-touch-icon.png` (180, nền liền), `android-chrome-*` (squircle), `maskable-*` (dấu hiệu 62% trên nền liền) | Website `scan.tsumind.com` (P11) |
| Cửa hàng | `dist/app-icon/tsuscan-app-icon-{256,512,1024}.png`, `google-play-icon-512.png` (vuông, không alpha) | Google Play, Microsoft Store |
| Squircle trong suốt | `dist/app-icon/tsuscan-app-icon-squircle-*.png` | Trang tải, minh hoạ |
| Windows | `dist/app-icon/tsuscan-app.ico` = `apps/app/windows/runner/resources/app_icon.ico` | `.exe`, lối tắt |
| macOS (GĐ3) | `dist/app-icon/tsuscan.icns`, `apps/app/macos/.../AppIcon.appiconset` (lưới 824/1024) | Gói `.app` |
| iOS (GĐ3) | `apps/app/ios/.../AppIcon.appiconset` (vuông, không alpha) | |
| Android | `mipmap-*/ic_launcher.png` + adaptive `mipmap-anydpi-v26/ic_launcher.xml` (nền `#0F243F`, tiền cảnh 108dp, `monochrome` cho themed icon Android 13+) | Launcher |
| Web app Flutter | `apps/app/web/favicon.{ico,png}`, `icons/Icon-*`, `icons/apple-touch-icon.png` | Bản xem trước web |
| Trong app | `apps/app/assets/brand/tsuscan-mark{,-light}.png` (1x/2x/3x) qua widget `BrandMark` | Màn khóa, Cài đặt › Giới thiệu, trang giấy phép |
| Chia sẻ | `dist/social/og-image-1200x630.{png,webp}`, `avatar-500.png` | Open Graph, ảnh đại diện repo |

Màu nền ô `#0F243F` là hằng **của dấu hiệu**, không phải token giao diện (BRAND_ASSETS.md mục 5): giao diện app vẫn tô
bằng token của lớp bản sắc.

## 5. Cổng logo trọn vẹn (HD-0159, BRAND_ASSETS.md 15.2)

- Master có nét tới sát mép (quầng sáng), nên `build_brand.py` ĐỆM lề trong suốt 8% mỗi cạnh trước khi sinh mọi cỡ; icon chia cho
  `keep` để dấu hiệu giữ nguyên cỡ nhìn thấy. Icon adaptive Android thu về 48% (nội dung ra tới ~28% bán kính, vùng an toàn 30,6%).
- Cổng: `PY=<python có pillow 13.0.0> ./tools/brand/check_logo.sh` (CI chạy sau `build_brand.py --check`). Mỗi `--bo-qua` trong script
  là một ngoại lệ có lý do ghi ngay đầu script; thêm ngoại lệ ⇒ ghi lý do ở đó.
- Nghiệm thu 12/12/2026: bảng icon (launcher, foreground, monochrome, maskable, favicon, squircle, mark 256/32) và ảnh chụp đầu trang
  website 390 px (Tối) + 1280 px (Sáng): cú giữ đủ tai, tia quét, lớp giấy.
