// Kiểm tra bản build scan.tsumind.com (khuôn chung các website sản phẩm TsuMIND) (ECOSYSTEM_IDENTITY mục 2.2 và 4): mọi trang có title đúng khuôn, og:site_name = TsuMIND, canonical
// không www, description 120-160 ký tự, không CSS nội tuyến (CSP), script duy nhất là /theme.js nạp chặn trong <head>
// trước stylesheet và được CSP cho phép, liên kết mở tab mới có rel đủ,
// chỉ dùng gạch ngang ngắn trong chữ hiển thị (AGENTS.md mục 7), liên kết nội bộ không gãy; chỉ tiếng Việt (không hreflang), JSON-LD trang chủ,
// sitemap đủ trang (PRODUCT_POLICY 5.1).
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { SITE } from '../src/lib/ten-mien.mjs';

const dist = join(dirname(fileURLToPath(import.meta.url)), '../dist');
const loi = [];
const lienKet = [];
function duyet(thuMuc) {
  for (const e of readdirSync(thuMuc, { withFileTypes: true })) {
    const p = join(thuMuc, e.name);
    if (e.isDirectory()) duyet(p);
    else if (e.isFile() && e.name.endsWith('.html')) kiemTra(p, readFileSync(p, 'utf8'));
  }
}
function kiemTra(tep, html) {
  const ten = tep.slice(dist.length);
  const title = html.match(/<title>([^<]*)<\/title>/)?.[1] ?? '';
  if (!/^(.+ - )?TsuScan \| TsuMIND$/.test(title)) loi.push(`${ten}: title sai khuôn: ${title}`);
  if (!html.includes('<meta property="og:site_name" content="TsuMIND">')) loi.push(`${ten}: thiếu og:site_name TsuMIND`);
  if (!html.includes(`<link rel="canonical" href="${SITE}/`)) loi.push(`${ten}: thiếu canonical`);
  const mota = html.match(/<meta name="description" content="([^"]*)"/)?.[1] ?? '';
  const dai = [...mota.replace(/&[a-z#0-9]+;/g, 'x')].length;
  if (dai < 120 || dai > 160) loi.push(`${ten}: description ${dai} ký tự (cần 120-160)`);
  // Script: đúng một thẻ <script src="/theme.js"></script> (không defer/async/module: phải chặn để không nháy màu),
  // nằm trong <head> và trước stylesheet đầu tiên. Script nội tuyến bị CSP chặn im lặng ở production.
  // Trang chủ thêm đúng một <script src="/thu.js" defer> (bản chạy thử, docs/ARCHITECTURE.md mục 8); trang khác không có.
  const theScript = [...html.matchAll(/<script(?![^>]*type="application\/ld\+json")[^>]*>/g)].map((m) => m[0]);
  const canCo = ten === '/index.html' ? ['<script src="/theme.js">', '<script src="/thu.js" defer>'] : ['<script src="/theme.js">'];
  if (theScript.join(' ') !== canCo.join(' ')) loi.push(`${ten}: script phải đúng ${canCo.join(' ')}: ${theScript.join(' ')}`);
  const viTriScript = html.indexOf('<script src="/theme.js">');
  const viTriCss = html.search(/<link[^>]*rel="stylesheet"/);
  if (viTriScript < 0 || viTriScript > html.indexOf('</head>') || (viTriCss >= 0 && viTriScript > viTriCss)) loi.push(`${ten}: theme.js phải nằm trong <head>, trước stylesheet`);
  // Bộ chọn giao diện (phiếu 20261110-05): đúng ba lựa chọn, radiogroup, nằm ở chân trang; mặc định Tối.
  const luaChon = [...html.matchAll(/data-chon-giao-dien="([a-z]+)"/g)].map((m) => m[1]).join(',');
  if (luaChon !== 'light,dark,system') loi.push(`${ten}: bộ chọn giao diện cần đúng light,dark,system: ${luaChon}`);
  const viTriChon = html.indexOf('id="giao-dien"');
  if (viTriChon < html.indexOf('<footer') || !/id="giao-dien" role="radiogroup" aria-label="Giao diện"/.test(html)) loi.push(`${ten}: bộ chọn giao diện phải là radiogroup trong <footer>`);
  if (!/<html lang="vi" data-theme="dark" data-product="scan">/.test(html)) loi.push(`${ten}: thẻ html phải có lang="vi" data-theme="dark" (dự phòng khi tắt JS), data-product="scan" (lớp bản sắc)`);
  if (/<style[\s>]/.test(html) || / style="/.test(html)) loi.push(`${ten}: có CSS nội tuyến (CSP chặn)`);
  for (const a of html.matchAll(/<a [^>]*target="_blank"[^>]*>/g)) {
    if (!a[0].includes('rel="noopener noreferrer"')) loi.push(`${ten}: thiếu rel noopener noreferrer: ${a[0]}`);
  }
  // Em-dash/en-dash trong phần chữ do trang này viết. Nhật ký thay đổi và giấy phép bên thứ ba sao nguyên văn
  // từ upstream (ngoại lệ đã ghi trong logs/STATE.md) nên được bỏ qua.
  {
    const chu = html.replace(/<pre[\s\S]*?<\/pre>/g, '').replace(/<[^>]+>/g, ' ');
    if (/[\u2013\u2014]/.test(chu)) loi.push(`${ten}: có em-dash/en-dash trong chữ hiển thị`);
  }
  // Chỉ tiếng Việt (ADR-0021 bộ quy ước): không hreflang, không trang /en/, không lang="en" trong trang.
  if (/hreflang=/.test(html)) loi.push(`${ten}: còn hreflang (sản phẩm chỉ tiếng Việt)`);
  if (/ lang="en"/.test(html)) loi.push(`${ten}: còn phần tử lang="en"`);
  // JSON-LD: chỉ trang chủ, đúng một khối SoftwareApplication đọc được; không chứa "<" thô (thoát thành \u003c).
  const ld = [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => m[1]);
  if (ten === '/index.html') {
    if (ld.length !== 1) loi.push(`${ten}: cần đúng một JSON-LD, có ${ld.length}`);
    else {
      try {
        const d = JSON.parse(ld[0]);
        if (d['@type'] !== 'SoftwareApplication' || d.name !== 'TsuScan' || d.url !== `${SITE}${ten.replace('index.html', '')}`) loi.push(`${ten}: JSON-LD sai @type/name/url`);
        if (d.image && !existsSync(join(dist, new URL(d.image).pathname))) loi.push(`${ten}: JSON-LD image không có trong dist: ${d.image}`);
      } catch (e) { loi.push(`${ten}: JSON-LD không phải JSON hợp lệ (${e.message})`); }
      if (ld[0].includes('<')) loi.push(`${ten}: JSON-LD có ký tự < chưa thoát`);
    }
  } else if (ld.length) loi.push(`${ten}: JSON-LD chỉ đặt ở trang chủ`);
  // Trang quyền riêng tư vẫn nêu máy chủ tải tệp bằng chữ; chỉ cấm liên kết (HD-0248).
  if (/(?:href|content)="[^"]*github\.com/i.test(html)) loi.push(`${ten}: còn liên kết tới github.com`);
  for (const m of html.matchAll(/(?:href|src|poster)="(\/[^"#?]*)/g)) lienKet.push([ten, m[1]]);
  for (const m of html.matchAll(/srcset="([^"]+)"/g)) for (const p of m[1].split(',')) lienKet.push([ten, p.trim().split(/\s+/)[0]]);
  // og:image phải có thật (PRODUCT_POLICY 5.1: /og-image.png 1200x630)
  if (!html.includes(`<meta property="og:image" content="${SITE}/og-image.png">`)) loi.push(`${ten}: og:image phải là /og-image.png`);
}
duyet(dist);
// CSP của production (public/_headers -> dist/_headers): cho phép script cùng nguồn, không 'unsafe-inline'/'unsafe-eval'
const csp = readFileSync(join(dist, '_headers'), 'utf8').match(/Content-Security-Policy:\s*(.+)/)?.[1] ?? '';
const scriptSrc = csp.split(';').map((x) => x.trim()).find((x) => x.startsWith('script-src ')) ?? '';
if (!scriptSrc.split(/\s+/).includes("'self'")) loi.push(`_headers: CSP thiếu script-src 'self' (theme.js sẽ bị chặn): ${csp}`);
if (/'unsafe-(inline|eval)'/.test(csp)) loi.push(`_headers: CSP không được có 'unsafe-inline'/'unsafe-eval'`);
for (const js of ['theme.js', 'thu.js']) if (!existsSync(join(dist, js))) loi.push(`thiếu dist/${js}`);
if (!existsSync(join(dist, 'og-image.png'))) loi.push('thiếu dist/og-image.png');
// Tệp cài đi qua /tai/ (public/_redirects chuyển tiếp sang nơi phát hành), không có tệp thật trong dist.
const chuyenTiep = readFileSync(join(dist, '_redirects'), 'utf8').split('\n').some((d) => d.startsWith('/tai/:the/:tep '));
if (!chuyenTiep) loi.push('_redirects: thiếu luật /tai/:the/:tep');
for (const [ten, duong] of lienKet) {
  if (/^\/tai\/v[\d.]+(?:-[a-z]+\.\d+)?\/tsuscan_[\w.-]+\.apk$/.test(duong) && chuyenTiep) continue;
  const dich = join(dist, decodeURI(duong));
  if (!existsSync(dich) && !existsSync(join(dich, 'index.html'))) loi.push(`${ten}: liên kết nội bộ gãy: ${duong}`);
}
// security.txt (RFC 9116, phiếu 20261125-SEC2 E4): có mailto security@tsumind.com, Policy trỏ /security/, Expires còn
// >= 30 ngày và không quá 1 năm tính từ lúc build - quá hạn thì dừng build để nhớ gia hạn.
{
  const st = readFileSync(join(dist, '.well-known/security.txt'), 'utf8');
  if (!/^Contact: mailto:security@tsumind\.com$/m.test(st)) loi.push('security.txt: thiếu Contact: mailto:security@tsumind.com');
  if (!/^Policy: https:\/\/scan\.tsumind\.com\/security\/$/m.test(st)) loi.push('security.txt: Policy phải là https://scan.tsumind.com/security/');
  const het = Date.parse(st.match(/^Expires: (\S+)$/m)?.[1] ?? '');
  const conNgay = (het - Date.now()) / 86_400_000;
  if (!(conNgay >= 30 && conNgay <= 366)) loi.push(`security.txt: Expires còn ${Math.round(conNgay)} ngày (cần 30-366)`);
}
// sitemap.xml: mọi trang HTML (trừ 404) có mặt, và mọi <loc> trỏ tới trang có thật - quên thêm trang mới thì dừng build.
{
  const sm = readFileSync(join(dist, 'sitemap.xml'), 'utf8');
  const loc = new Set([...sm.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1].slice(SITE.length)));
  const trang = [];
  (function gom(thuMuc, tienTo) {
    for (const e of readdirSync(thuMuc, { withFileTypes: true })) {
      if (e.isDirectory()) gom(join(thuMuc, e.name), `${tienTo}${e.name}/`);
      else if (e.name === 'index.html' && tienTo !== '/404/') trang.push(tienTo);
    }
  })(dist, '/');
  for (const t of trang) if (!loc.has(t)) loi.push(`sitemap.xml: thiếu ${t}`);
  for (const l of loc) if (!trang.includes(l)) loi.push(`sitemap.xml: ${l} không có trang`);
}
// /en/* cũ chuyển hướng 301 về trang tiếng Việt (ADR-0021): _redirects phải có và không còn thư mục dist/en/.
{
  const rd = existsSync(join(dist, '_redirects')) ? readFileSync(join(dist, '_redirects'), 'utf8') : '';
  if (!/^\/en\/\* \/ 301$/m.test(rd)) loi.push('_redirects: thiếu dòng "/en/* / 301"');
  if (existsSync(join(dist, 'en'))) loi.push('dist/en/ còn tồn tại (sản phẩm chỉ tiếng Việt)');
}
// Đường dẫn cũ phải chuyển 301 thẳng tới trang có thật (HD-0245).
{
  const cu = {'bao-mat': 'security', 'nhat-ky': 'changelog'};
  const rd = readFileSync(join(dist, '_redirects'), 'utf8').split('\n');
  for (const [a, b] of Object.entries(cu)) {
    for (const d of [`/${a}/ /${b}/ 301`, `/${a} /${b}/ 301`]) if (!rd.includes(d)) loi.push(`_redirects: thiếu dòng "${d}"`);
    if (!existsSync(join(dist, b, 'index.html'))) loi.push(`301 trỏ tới trang không có: /${b}/`);
    if (existsSync(join(dist, a, 'index.html'))) loi.push(`còn trang ở đường dẫn cũ: /${a}/`);
  }
}
for (const l of loi) console.error('[check-dist] LỖI', l);
console.log(`[check-dist] ${loi.length} lỗi`);
process.exit(loi.length ? 1 : 0);
