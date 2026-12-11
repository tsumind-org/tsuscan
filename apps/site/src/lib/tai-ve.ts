// Bản cài đang cho tải (trang chủ). Kích thước và SHA-256 chép từ `SHA256SUMS.txt` + API Release của đúng thẻ này;
// phát hành bản mới ⇒ sửa tệp này + nhat-ky.ts và gửi phiếu WEB. Vân tay chứng thư đọc từ data/android/ (nguồn ghim duy nhất).
import vanTay from '../../../../data/android/apk-signing-cert.sha256?raw';
import { REPO_URL } from './noi-dung';

export const PHIEN_BAN = '26.12.1101-beta.1';
export const NGAY_PHAT_HANH = '11/12/2026';
export const TRANG_PHAT_HANH = `${REPO_URL}/releases/tag/v${PHIEN_BAN}`;
export const VAN_TAY_CHUNG_THU = vanTay.trim();

const tep = (kienTruc: string) => `${REPO_URL}/releases/download/v${PHIEN_BAN}/tsuscan_${PHIEN_BAN}_android-${kienTruc}.apk`;

export const APK = [
  { nut: 'Tải APK cho điện thoại', ghiChu: 'arm64 - hầu hết điện thoại đời mới', dungLuong: '51,0 MB', url: tep('arm64'),
    sha256: 'ed0c18446f8f4f9ec89e228c8aa9ca1f6053c9dcefa5633cfaebd5c7044c8c71' },
  { nut: 'Tải APK đủ kiến trúc', ghiChu: 'máy 32-bit, máy ảo, khi không chắc', dungLuong: '140,8 MB', url: tep('universal'),
    sha256: '487f28eca26c69dd0c04a8483f169285e05a5f8aedd08e5796c0deba3121e825' },
];
