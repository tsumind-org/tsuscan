// Bản cài đang cho tải (trang chủ). Kích thước và SHA-256 chép từ `SHA256SUMS.txt` + API Release của đúng thẻ này;
// phát hành bản mới ⇒ sửa tệp này + nhat-ky.ts và gửi phiếu WEB. Vân tay chứng thư đọc từ data/android/ (nguồn ghim duy nhất).
import vanTay from '../../../../data/android/apk-signing-cert.sha256?raw';
import { REPO_URL } from './noi-dung';

export const PHIEN_BAN = '26.12.1402';
export const NGAY_PHAT_HANH = '14/12/2026';
export const TRANG_PHAT_HANH = `${REPO_URL}/releases/tag/v${PHIEN_BAN}`;
export const VAN_TAY_CHUNG_THU = vanTay.trim();

const tep = (kienTruc: string) => `${REPO_URL}/releases/download/v${PHIEN_BAN}/tsuscan_${PHIEN_BAN}_android-${kienTruc}.apk`;

export const APK = [
  { nut: 'Tải APK cho điện thoại', ghiChu: 'arm64 - hầu hết điện thoại đời mới', dungLuong: '50,8 MB', url: tep('arm64'),
    sha256: 'd9fd012b6d3330c859dba1e15d0f87d4f69781b26299494c9bb8baa40b24aa81' },
  { nut: 'Tải APK đủ kiến trúc', ghiChu: 'máy 32-bit, máy ảo, khi không chắc', dungLuong: '140,7 MB', url: tep('universal'),
    sha256: 'e1dfaeaf74640c78297b2d73017523cd6478f912fa87c7dc186277b7a988647c' },
];
