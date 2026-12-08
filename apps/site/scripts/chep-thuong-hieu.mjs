// Chép logo, favicon, ảnh chia sẻ từ assets/brand/dist (sinh bằng tools/brand/build_brand.py - nguồn DUY NHẤT, BRAND_ASSETS
// mục 1) sang public/. Không cắt tay, không sửa ảnh ở đây. `--check`: chỉ so sánh, lệch hoặc thiếu ⇒ thoát 1 (dùng sau khi
// đã chép, để chắc public/ khớp bản sinh).
import { copyFileSync, existsSync, mkdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const goc = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const brand = resolve(goc, '../../assets/brand/dist');
const kiem = process.argv.includes('--check');
const cap = [
  ...['favicon.ico', 'favicon-16x16.png', 'favicon-32x32.png', 'favicon-96x96.png', 'apple-touch-icon.png',
    'android-chrome-192x192.png', 'android-chrome-512x512.png'].map((t) => [`favicon/${t}`, t]),
  ['favicon/maskable-192x192.png', 'android-chrome-maskable-192x192.png'],
  ['favicon/maskable-512x512.png', 'android-chrome-maskable-512x512.png'],
  ['social/og-image-1200x630.png', 'og-image.png'],
];
for (const bien of ['', '-light']) for (const co of [32, 64, 128, 256]) for (const duoi of ['avif', 'webp', 'png']) {
  cap.push([`logo/tsuscan-mark${bien}-${co}.${duoi}`, `brand/tsuscan-mark${bien}-${co}.${duoi}`]);
}
let loi = 0;
mkdirSync(join(goc, 'public/brand'), { recursive: true });
for (const [tu, den] of cap) {
  const a = join(brand, tu);
  const b = join(goc, 'public', den);
  if (!existsSync(a)) { loi++; console.error(`[thuong-hieu] LỖI thiếu ${a}`); continue; }
  if (kiem) {
    if (!existsSync(b) || !readFileSync(a).equals(readFileSync(b))) { loi++; console.error(`[thuong-hieu] LỖI public/${den} lệch ${tu}`); }
  } else copyFileSync(a, b);
}
console.log(`[thuong-hieu] ${cap.length} tệp ${kiem ? 'đã so' : 'đã chép'}, ${loi} lỗi`);
process.exit(loi ? 1 : 0);
