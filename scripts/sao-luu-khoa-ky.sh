#!/usr/bin/env bash
#
# sao-luu-khoa-ky.sh - CHỦ DỰ ÁN chạy MỘT LẦN trong cửa sổ terminal thật (ADR-0016 mục 2.2, SECURITY_BASELINE 12.2).
#
#   ./scripts/sao-luu-khoa-ky.sh
#
# Khoá do agent tạo theo ủy quyền (--uy-quyen) có bản rõ tạm ở ~/.config/tsumind/tsuscan-ky/ (700/600). Script này:
# 1. Gói cả thư mục (keystore APK + mật khẩu, khoá updater) thành tar và mã hoá bằng `age -p` - cụm mật khẩu chỉ chủ dự án biết.
# 2. Ghi tệp .age ra đường dẫn chủ dự án chọn (NGOÀI repo, nên là ổ rời/ổ ngoài), giải mã thử để chắc chắn đọc lại được.
# 3. Xoá bản rõ (ghi đè bằng shred rồi xoá). Giữ cụm mật khẩu ở nơi khác tệp .age.
set -euo pipefail
set +x
cd "$(dirname "$0")/.."

dung() { echo "DỪNG: $*" >&2; exit 1; }
# Đích sao lưu: tuyệt đối, .age, chưa tồn tại, ngoài repo, thư mục có sẵn và không phải RAM (tmpfs mất khi khởi động lại).
dich_hop_le() {
  [[ "$1" == /*.age && ! -e "$1" && "$1" != "$PWD"/* && -d "$(dirname "$1")" ]] || return 1
  case "$(stat -f -c %T "$(dirname "$1")")" in tmpfs|ramfs) return 1 ;; esac
}
[[ -t 0 && -t 1 ]] || dung "chạy trong cửa sổ terminal thật (không qua agent, không qua ống)."
for c in age tar shred diff; do command -v "$c" >/dev/null || dung "thiếu lệnh $c"; done
bm="$HOME/.config/tsumind/tsuscan-ky"
[[ -d "$bm" ]] || dung "không có $bm (đã sao lưu rồi, hoặc khoá do chủ dự án tự tạo)"
ls -l "$bm"

while :; do
  read -r -p "Đường dẫn tệp sao lưu .age (tuyệt đối, NGOÀI repo, nên là ổ rời; vd /mnt/e/sao-luu/tsuscan-ky-2026.age): " tep
  dich_hop_le "$tep" && break
  echo "Cần đường dẫn tuyệt đối, đuôi .age, chưa tồn tại, ngoài repo, thư mục đã có và không nằm trong RAM (/tmp, /dev/shm)."
done
(umask 077; tar -C "$bm" -cf - . | age -p -o "$tep")
echo "Giải mã thử (nhập lại cụm mật khẩu) để chắc chắn tệp đọc lại được..."
tam="$(mktemp -d /dev/shm/tsuscan-kiem.XXXXXX)"
trap 'rm -rf "$tam"' EXIT
age -d -o "$tam/goi.tar" "$tep" || dung "giải mã thử không đạt - KHÔNG xoá bản rõ. Bỏ tệp $tep"
mkdir "$tam/x"; tar -C "$tam/x" -xf "$tam/goi.tar"
diff -rq "$bm" "$tam/x" >/dev/null 2>&1 || dung "tệp sao lưu thiếu mục hoặc khác nội dung - KHÔNG xoá bản rõ"
read -r -p "Đã kiểm. Xoá bản rõ ở $bm? [c/K] " x
if [[ "$x" == [cC] ]]; then
  find "$bm" -type f -exec shred -u {} +
  rmdir "$bm"
  echo "Đã xoá bản rõ. Sao lưu: $tep  (chép thêm một bản ra ngoài máy; cụm mật khẩu cất nơi khác)."
  echo "Báo agent: \"đã sao lưu khoá ký tsuscan\" để đóng việc 👤 trong STATE."
else
  echo "Giữ bản rõ. Sao lưu: $tep"
fi
