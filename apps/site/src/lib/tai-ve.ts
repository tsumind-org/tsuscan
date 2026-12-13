// Bản cài đang cho tải (trang chủ). Kích thước và SHA-256 chép từ `SHA256SUMS.txt` + API Release của đúng thẻ này;
// phát hành bản mới ⇒ sửa tệp này + nhat-ky.ts và gửi phiếu WEB. Vân tay chứng thư đọc từ data/android/ (nguồn ghim duy nhất).
import vanTay from '../../../../data/android/apk-signing-cert.sha256?raw';
import { REPO_URL } from './noi-dung';

export const PHIEN_BAN = '26.12.1301-beta.2';
export const NGAY_PHAT_HANH = '13/12/2026';
export const TRANG_PHAT_HANH = `${REPO_URL}/releases/tag/v${PHIEN_BAN}`;
export const VAN_TAY_CHUNG_THU = vanTay.trim();

const tep = (kienTruc: string) => `${REPO_URL}/releases/download/v${PHIEN_BAN}/tsuscan_${PHIEN_BAN}_android-${kienTruc}.apk`;

export const APK = [
  { nut: 'Tải APK cho điện thoại', ghiChu: 'arm64 - hầu hết điện thoại đời mới', dungLuong: '50,8 MB', url: tep('arm64'),
    sha256: 'd2214a64a721cb626d7df8461456e4d67825b8037a3edeadb92cea8fa281a2c1' },
  { nut: 'Tải APK đủ kiến trúc', ghiChu: 'máy 32-bit, máy ảo, khi không chắc', dungLuong: '140,7 MB', url: tep('universal'),
    sha256: '6a70338a51657a69927a85ec849b54d9ef3a9eb086a94565002c85833ba0b724' },
];
