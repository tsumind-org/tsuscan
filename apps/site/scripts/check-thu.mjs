// Kiểm bản chạy thử ở trang chủ (public/thu.js) trong Chromium thật với CSP production:
//   - thanh kéo so sánh: phím mũi tên/Home/End đổi aria-valuenow và vùng cắt ảnh chụp; kéo chuột dời vạch
//   - lớp chữ của trang đã quét bôi đen được (getSelection có chữ tiếng Việt có dấu)
//   - thẻ tình huống: đúng một bảng hiện, phím mũi tên chuyển thẻ + tiêu điểm
//   - ô tìm thử: "hop dong" tô "Hợp đồng"; "dien" tìm ra "điện"; chuỗi lạ ⇒ báo không có
//   - tắt JavaScript: ảnh vẫn chia đôi, mọi bảng tình huống hiện, không phần tử điều khiển nào hiện mà không chạy được
// Chạy sau `npm run build`: `npm run check:thu`.
import { chromium } from 'playwright';
import { moMayChu } from './may-chu-tinh.mjs';

const { base, dong } = await moMayChu();
const browser = await chromium.launch();
const loi = [];
const ky = (dk, mo) => { if (!dk) loi.push(mo); };

{
  const ctx = await browser.newContext({ viewport: { width: 1366, height: 900 } });
  const page = await ctx.newPage();
  page.on('console', (m) => { if (m.type() === 'error') loi.push(`console: ${m.text()}`); });
  page.on('pageerror', (e) => loi.push(`script: ${e.message}`));
  await page.goto(base + '/', { waitUntil: 'load' });

  // Thanh kéo
  const vach = page.locator('.so-sanh__vach');
  ky(await vach.isVisible(), 'thanh kéo không hiện khi có JS');
  const giaTri = () => vach.getAttribute('aria-valuenow');
  const cat = () => page.$eval('.so-sanh__truoc', (e) => getComputedStyle(e).clipPath);
  ky((await giaTri()) === '50', `aria-valuenow ban đầu ${await giaTri()}`);
  await vach.focus();
  await page.keyboard.press('ArrowRight');
  ky((await giaTri()) === '52', `ArrowRight: ${await giaTri()}`);
  await page.keyboard.press('Home');
  ky((await giaTri()) === '0', `Home: ${await giaTri()}`);
  ky(/inset\(0(px)? 100%/.test(await cat()), `Home: ảnh chụp chưa bị cắt hết (${await cat()})`);
  await page.keyboard.press('End');
  ky((await giaTri()) === '100', `End: ${await giaTri()}`);
  const hop = await page.locator('.so-sanh__khung').boundingBox();
  const vb = await vach.boundingBox();
  await page.mouse.move(vb.x + vb.width / 2, vb.y + vb.height / 2);
  await page.mouse.down();
  await page.mouse.move(hop.x + hop.width * 0.25, vb.y + vb.height / 2, { steps: 5 });
  await page.mouse.up();
  const sauKeo = Number(await giaTri());
  ky(sauKeo >= 22 && sauKeo <= 28, `kéo chuột tới 25%: ${sauKeo}`);

  // Lớp chữ chọn được: bôi một dòng của trang đã quét (bên phải vạch)
  const chu = await page.evaluate(() => {
    const t = [...document.querySelectorAll('.lop-chu text')].find((x) => x.textContent.includes('HỢP ĐỒNG THUÊ NHÀ'));
    if (!t) return '';
    const r = document.createRange();
    r.selectNodeContents(t);
    const s = getSelection();
    s.removeAllRanges();
    s.addRange(r);
    return s.toString();
  });
  ky(chu === 'HỢP ĐỒNG THUÊ NHÀ', `lớp chữ chọn được: "${chu}"`);

  // Thẻ tình huống
  const hien = () => page.$$eval('[data-bang]', (b) => b.filter((x) => !x.hidden).map((x) => x.id));
  ky(JSON.stringify(await hien()) === '["bang-cccd"]', `bảng ban đầu ${JSON.stringify(await hien())}`);
  await page.locator('#the-cccd').focus();
  await page.keyboard.press('ArrowRight');
  ky(JSON.stringify(await hien()) === '["bang-hop-dong"]', `ArrowRight thẻ: ${JSON.stringify(await hien())}`);
  ky(await page.evaluate(() => document.activeElement?.id) === 'the-hop-dong', 'tiêu điểm không theo thẻ');
  await page.keyboard.press('End');
  ky(JSON.stringify(await hien()) === '["bang-danh-thiep"]', `End thẻ: ${JSON.stringify(await hien())}`);
  await page.locator('#the-sach').click();
  ky(JSON.stringify(await hien()) === '["bang-sach"]', `bấm thẻ Sách: ${JSON.stringify(await hien())}`);

  // Tìm thử không dấu
  const ketQua = () => page.$$eval('[data-tim-thu-muc]', (m) => m.filter((x) => !x.hidden).map((x) => x.querySelector('mark')?.textContent ?? ''));
  ky(JSON.stringify(await ketQua()) === '["Hợp đồng"]', `"hop dong": ${JSON.stringify(await ketQua())}`);
  await page.fill('#tim-thu-o', 'dien');
  ky(JSON.stringify(await ketQua()) === '["điện"]', `"dien": ${JSON.stringify(await ketQua())}`);
  await page.fill('#tim-thu-o', 'zzz');
  ky((await ketQua()).length === 0 && await page.locator('[data-tim-thu-khong]').isVisible(), '"zzz": phải báo không có');
  await ctx.close();
}

{
  const ctx = await browser.newContext({ javaScriptEnabled: false });
  const page = await ctx.newPage();
  await page.goto(base + '/', { waitUntil: 'load' });
  ky(!(await page.locator('.so-sanh__vach').isVisible()), 'tắt JS: thanh kéo không được hiện');
  ky(!(await page.locator('[role="tablist"]').isVisible()), 'tắt JS: hàng thẻ không được hiện');
  ky(!(await page.locator('#tim-thu-o').isVisible()), 'tắt JS: ô tìm không được hiện');
  const soBang = await page.$$eval('[data-bang]', (b) => b.filter((x) => x.getBoundingClientRect().height > 0).length);
  ky(soBang === 5, `tắt JS: ${soBang}/5 bảng tình huống hiện`);
  const catTinh = await page.$eval('.so-sanh__truoc', (e) => getComputedStyle(e).clipPath);
  ky(/50%/.test(catTinh), `tắt JS: ảnh chụp phải chia đôi (${catTinh})`);
  await ctx.close();
}

await browser.close();
dong();
for (const l of loi) console.error(`[thu] LỖI ${l}`);
console.log(`[thu] bản chạy thử: ${loi.length} lỗi`);
process.exit(loi.length ? 1 : 0);
