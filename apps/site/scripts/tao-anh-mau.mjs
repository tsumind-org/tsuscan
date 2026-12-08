// Sinh ảnh mẫu cho bản chạy thử ở trang chủ (docs/ARCHITECTURE.md mục 8): một HỢP ĐỒNG GIẢ (chữ "MẪU - GIẤY TỜ GIẢ",
// tên người và số liệu bịa) vẽ bằng SVG, đặt nghiêng có phối cảnh lên mặt bàn (ảnh "trước"), rồi nắn phẳng + lọc bằng
// CHÍNH lõi TsuScan (`tsuscan-cli scan`, ảnh "sau"). Không có giấy tờ thật của người thật (AGENTS.md B.5).
//
// Chạy tay khi đổi nội dung mẫu (ảnh sinh ra được commit, CI không chạy lại vì cần lõi Rust + phông trong testdata/):
//   cargo build -p tsuscan-cli (tệp chạy target/debug/tsuscan) && npm run anh
// Ra: public/demo/{truoc,sau}-{720,960,1200}.{avif,webp,jpg} + src/data/mau.json (toạ độ dòng chữ cho lớp chữ chọn được, tứ giác dò mép).
import { execFileSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const goc = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repo = resolve(goc, '../..');
const tam = mkdtempSync(join(tmpdir(), 'tsuscan-anh-'));
// Phông lấy từ testdata/fonts (Tinos, giấy phép OFL) qua fontconfig riêng: ảnh giống nhau trên mọi máy có phông đó.
writeFileSync(join(tam, 'fonts.conf'), `<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "fonts.dtd"><fontconfig><dir>${repo}/testdata/fonts</dir><cachedir>${tam}/cache</cachedir></fontconfig>`);
process.env.FONTCONFIG_FILE = join(tam, 'fonts.conf');
const sharp = (await import('sharp')).default;

// ---- 1. Trang hợp đồng giả (A4, 1240 x 1754 = 150 dpi) ----
const W = 1240;
const H = 1754;
const LE = 120;
/** Mỗi dòng: chữ, cỡ, đậm, căn giữa. Toạ độ hộp chữ tính từ textLength nên lớp chữ trên web khớp đúng vị trí. */
const dong = [
  ['CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM', 30, true, true],
  ['Độc lập - Tự do - Hạnh phúc', 28, true, true],
  ['', 26],
  ['HỢP ĐỒNG THUÊ NHÀ', 44, true, true],
  ['Số: 07/2026/HĐTN', 26, false, true],
  ['', 22],
  ['Hôm nay, ngày 12 tháng 11 năm 2026, tại phường Bến Thành, chúng tôi gồm:', 26],
  ['BÊN CHO THUÊ (Bên A): Ông Trần Văn Mẫu', 26, true],
  ['Địa chỉ: 12 đường Hoa Sữa, phường Bến Thành, TP. Hồ Chí Minh', 26],
  ['BÊN THUÊ (Bên B): Bà Nguyễn Thị Thử', 26, true],
  ['Địa chỉ: 34 đường Cây Me, phường Hạnh Thông, TP. Hồ Chí Minh', 26],
  ['', 18],
  ['Điều 1. Đối tượng của hợp đồng', 28, true],
  ['Bên A đồng ý cho Bên B thuê căn nhà tại số 12 đường Hoa Sữa,', 26],
  ['diện tích sử dụng 64 m², để ở cùng gia đình.', 26],
  ['Điều 2. Giá thuê và phương thức thanh toán', 28, true],
  ['Giá thuê là 6.500.000 đồng một tháng, trả vào ngày 05 hằng tháng', 26],
  ['bằng chuyển khoản. Tiền đặt cọc bằng hai tháng tiền thuê.', 26],
  ['Điều 3. Thời hạn thuê', 28, true],
  ['Thời hạn thuê là 12 tháng, kể từ ngày 15 tháng 11 năm 2026.', 26],
  ['Điều 4. Quyền và nghĩa vụ của các bên', 28, true],
  ['Bên B giữ gìn nhà cửa, trả nhà đúng hạn và đúng hiện trạng ban đầu.', 26],
  ['Bên A sửa chữa hư hỏng lớn trong vòng 07 ngày kể từ khi được báo.', 26],
];
const chuDai = 1000;   // bề rộng tối đa dòng thường
let y = 150;
const hop = [];
let svgDong = '';
for (const [chu, co, dam = false, giua = false] of dong) {
  if (!chu) { y += co; continue; }
  y += co * 1.55;
  // Ước bề rộng tự nhiên (Tinos ~0,47 em/ký tự thường, ~0,62 em chữ in) rồi ép đúng bằng textLength
  const hoa = chu === chu.toUpperCase();
  const tuNhien = [...chu].length * co * (hoa ? 0.64 : 0.47) * (dam ? 1.04 : 1);
  const rong = Math.min(Math.round(tuNhien), chuDai);
  const x = giua ? Math.round((W - rong) / 2) : LE;
  const thoat = chu.replace(/&/g, '&amp;').replace(/</g, '&lt;');
  svgDong += `<text x="${x}" y="${y.toFixed(1)}" font-size="${co}" font-weight="${dam ? 700 : 400}" textLength="${rong}" lengthAdjust="spacingAndGlyphs">${thoat}</text>`;
  hop.push({ chu, x: x / W, y: (y - co * 0.82) / H, w: rong / W, h: (co * 1.08) / H });
}
const trang = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
  <rect width="100%" height="100%" fill="#fbfaf6"/>
  <g font-family="Tinos" fill="#1d1f24">${svgDong}</g>
  <g font-family="Tinos" fill="#1d1f24" font-size="26" font-weight="700" text-anchor="middle">
    <text x="330" y="${y + 140}">ĐẠI DIỆN BÊN A</text><text x="910" y="${y + 140}">ĐẠI DIỆN BÊN B</text>
  </g>
  <path d="M250 ${y + 230} c30 -40 60 20 90 -10 s40 30 80 -5" fill="none" stroke="#2a3f8f" stroke-width="3"/>
  <path d="M840 ${y + 225} c20 -30 50 25 70 -5 s50 20 90 -12" fill="none" stroke="#2a3f8f" stroke-width="3"/>
  <text x="${W / 2}" y="${H / 2 + 120}" font-family="Tinos" font-size="120" font-weight="700" fill="#c0392b" fill-opacity="0.12"
        text-anchor="middle" transform="rotate(-28 ${W / 2} ${H / 2 + 120})">MẪU - GIẤY TỜ GIẢ</text>
</svg>`;
const trangPng = await sharp(Buffer.from(trang)).png().toBuffer();
writeFileSync(join(tam, 'trang.png'), trangPng);

// ---- 2. Ảnh "trước": trang nghiêng có phối cảnh trên mặt bàn gỗ, ánh sáng không đều ----
const AW = 1200;
const AH = 1500;
const SS = 2;   // vẽ gấp đôi rồi thu nhỏ để mép mịn
const goc4 = [[262, 214], [958, 132], [1046, 1318], [168, 1376]];   // TL TR BR BL trong ảnh 1200 x 1500
/** Ma trận đồng nhất H (3x3) đưa điểm của `tu` tới `den` (4 cặp điểm, giải hệ 8 ẩn). */
function homography(tu, den) {
  const A = [];
  const b = [];
  for (let i = 0; i < 4; i++) {
    const [x, y0] = tu[i];
    const [u, v] = den[i];
    A.push([x, y0, 1, 0, 0, 0, -u * x, -u * y0]); b.push(u);
    A.push([0, 0, 0, x, y0, 1, -v * x, -v * y0]); b.push(v);
  }
  for (let c = 0; c < 8; c++) {   // khử Gauss chọn trụ
    let p = c;
    for (let r = c + 1; r < 8; r++) if (Math.abs(A[r][c]) > Math.abs(A[p][c])) p = r;
    [A[c], A[p]] = [A[p], A[c]]; [b[c], b[p]] = [b[p], b[c]];
    for (let r = 0; r < 8; r++) {
      if (r === c) continue;
      const f = A[r][c] / A[c][c];
      for (let k = c; k < 8; k++) A[r][k] -= f * A[c][k];
      b[r] -= f * b[c];
    }
  }
  return [...b.map((v, i) => v / A[i][i]), 1];
}
const nguon = await sharp(trangPng).raw().toBuffer({ resolveWithObject: true });
const Hm = homography(goc4.map(([x, y0]) => [x * SS, y0 * SS]), [[0, 0], [W, 0], [W, H], [0, H]]);
const RW = AW * SS;
const RH = AH * SS;
const anh = Buffer.alloc(RW * RH * 3);
// Giả ngẫu nhiên tất định (ảnh giống nhau mỗi lần sinh)
let hat = 20261208;
const ngauNhien = () => ((hat = (hat * 1103515245 + 12345) >>> 0) / 4294967296);
const nhieu = new Float32Array(RW * RH).map(() => ngauNhien() - 0.5);
const sang = (x, y0) => 0.78 + 0.3 * (1 - Math.hypot(x / RW - 0.38, y0 / RH - 0.3));   // đèn bàn lệch trái trên
for (let py = 0; py < RH; py++) {
  for (let px = 0; px < RW; px++) {
    const i = py * RW + px;
    const d = Hm[6] * px + Hm[7] * py + 1;
    const sx = (Hm[0] * px + Hm[1] * py + Hm[2]) / d;
    const sy = (Hm[3] * px + Hm[4] * py + Hm[5]) / d;
    let r;
    let g;
    let bl;
    if (sx >= 0 && sy >= 0 && sx < W - 1 && sy < H - 1) {
      const x0 = sx | 0;
      const y1 = sy | 0;
      const fx = sx - x0;
      const fy = sy - y1;
      const lay = (k) => {
        const o = (y1 * W + x0) * nguon.info.channels + k;
        const o2 = o + W * nguon.info.channels;
        const c = nguon.info.channels;
        return (nguon.data[o] * (1 - fx) + nguon.data[o + c] * fx) * (1 - fy) + (nguon.data[o2] * (1 - fx) + nguon.data[o2 + c] * fx) * fy;
      };
      r = lay(0); g = lay(1); bl = lay(2);
    } else {
      // Gỗ óc chó: vân dọc thớ ngang hơi uốn + nhiễu; bóng đổ mềm phía phải dưới trang
      const v = Math.sin(py * 0.045 + Math.sin(px * 0.0021 + py * 0.0004) * 2.4 + nhieu[i] * 0.35) * 0.5 + 0.5;
      r = 92 + v * 20; g = 60 + v * 13; bl = 40 + v * 8;
      const ds = Math.hypot(px - 1180 * SS * 0.5 - 40, py - 1500 * SS * 0.5 - 60) / (RW * 0.75);
      const bong = Math.max(0, Math.min(1, 1.25 - ds * 1.6)) * 0.35;
      r *= 1 - bong; g *= 1 - bong; bl *= 1 - bong;
    }
    const s = sang(px, py);
    const n = nhieu[i] * 9;
    anh[i * 3] = Math.max(0, Math.min(255, r * s + n));
    anh[i * 3 + 1] = Math.max(0, Math.min(255, g * s + n));
    anh[i * 3 + 2] = Math.max(0, Math.min(255, bl * s * 0.96 + n));
  }
}
const truocPng = await sharp(anh, { raw: { width: RW, height: RH, channels: 3 } }).resize(AW, AH).blur(0.6).png().toBuffer();
writeFileSync(join(tam, 'truoc.png'), truocPng);

// ---- 3. Ảnh "sau": lõi TsuScan dò mép + nắn + lọc Khử bóng (Tự động để lại ánh vàng của đèn bàn trên ảnh mẫu này) ----
const cli = join(repo, 'target/debug/tsuscan');
const dl = JSON.parse(execFileSync(cli, ['detect', '--json', join(tam, 'truoc.png')], { encoding: 'utf8' }));
execFileSync(cli, ['scan', '-f', 'shadow', '-o', join(tam, 'sau.png'), join(tam, 'truoc.png')]);
const sauMeta = await sharp(join(tam, 'sau.png')).metadata();
// Khung so sánh có cùng kích thước 1200 x 1500 với ảnh trước: trang đã nắn đặt giữa trên nền xám nhạt
const PW = Math.round(AH * 0.92 * (sauMeta.width / sauMeta.height));
const PH = Math.round(AH * 0.92);
const px0 = Math.round((AW - PW) / 2);
const py0 = Math.round((AH - PH) / 2);
const trangSau = await sharp(join(tam, 'sau.png')).resize(PW, PH).toBuffer();
const sauPng = await sharp({ create: { width: AW, height: AH, channels: 3, background: '#d9dde3' } })
  .composite([{ input: trangSau, left: px0, top: py0 }]).png().toBuffer();

// ---- 4. Ghi ảnh nhiều cỡ + toạ độ ----
const ra = join(goc, 'public/demo');
mkdirSync(ra, { recursive: true });
for (const [ten, buf] of [['truoc', truocPng], ['sau', sauPng]]) {
  for (const w of [720, 960, 1200]) {
    const s = sharp(buf).resize(w);
    await s.clone().avif({ quality: 46, effort: 7 }).toFile(join(ra, `${ten}-${w}.avif`));
    await s.clone().webp({ quality: 78 }).toFile(join(ra, `${ten}-${w}.webp`));
    await s.clone().jpeg({ quality: 80, mozjpeg: true }).toFile(join(ra, `${ten}-${w}.jpg`));
  }
}
// Toạ độ chữ theo khung so sánh (tỉ lệ 0-1): hộp trên trang * vùng trang trong khung
const lamTron = (v) => Math.round(v * 10000) / 10000;
const mau = {
  ghiChu: 'Sinh bởi scripts/tao-anh-mau.mjs - không sửa tay',
  khung: { w: AW, h: AH },
  tuGiacDo: dl,
  tuGiacThat: goc4,
  dong: hop.map((d) => ({ chu: d.chu, x: lamTron((px0 + d.x * PW) / AW), y: lamTron((py0 + d.y * PH) / AH), w: lamTron((d.w * PW) / AW), h: lamTron((d.h * PH) / AH) })),
};
writeFileSync(join(goc, 'src/data/mau.json'), `${JSON.stringify(mau, null, 2)}\n`);
console.log(`[anh] xong: ${hop.length} dòng chữ, trang nắn ${sauMeta.width}x${sauMeta.height}, tạm ở ${tam}`);
