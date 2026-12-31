// Bản cài đang cho tải (trang chủ). Kích thước và SHA-256 chép từ `SHA256SUMS.txt` + API Release của đúng thẻ này;
// phát hành bản mới ⇒ sửa tệp này + nhat-ky.ts và gửi phiếu WEB. Vân tay chứng thư đọc từ data/android/ (nguồn ghim duy nhất).
import vanTay from '../../../../data/android/apk-signing-cert.sha256?raw';

export const PHIEN_BAN = '26.12.3102';
export const NGAY_PHAT_HANH = '31/12/2026';
export const VAN_TAY_CHUNG_THU = vanTay.trim();

const tep = (kienTruc: string) => `/tai/v${PHIEN_BAN}/tsuscan_${PHIEN_BAN}_android-${kienTruc}.apk`;

export const APK = [
  { nut: 'Tải APK cho điện thoại', ghiChu: 'arm64 - hầu hết điện thoại đời mới', dungLuong: '50,5 MB', url: tep('arm64'),
    sha256: 'dbde364d414c025ee3f13f88080c5f8625c12aa508f1138607901243e49f284a' },
  { nut: 'Tải APK đủ kiến trúc', ghiChu: 'máy 32-bit, máy ảo, khi không chắc', dungLuong: '139,7 MB', url: tep('universal'),
    sha256: '434b0f4ffa6858a3cfcc574139957799c52bfe2bb0a691cfc1074dd093d0f0e5' },
];
