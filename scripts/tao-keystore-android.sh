#!/usr/bin/env bash
#
# tao-keystore-android.sh - CHỦ DỰ ÁN chạy MỘT LẦN cho mỗi khoá, trong cửa sổ terminal thật (ADR-0016 mục 2.2; mẫu tsutmylink ADR-0012 mục 6).
#
#   ./scripts/tao-keystore-android.sh apk      # khoá ký APK kênh GitHub (bắt buộc trước bản Android đầu tiên)
#   ./scripts/tao-keystore-android.sh upload   # khoá upload Google Play (Phase ⏰ Play Console, sau 25/12/2026)
#   ... --uy-quyen                            # agent chạy, CHỈ khi chủ dự án ủy quyền rõ cho đúng khoá này: không có age -p,
#                                             # giữ bản rõ tạm ở ~/.config/tsumind/tsuscan-ky/ (700/600) tới khi chủ dự án chạy
#                                             # scripts/sao-luu-khoa-ky.sh (mã hoá ra ổ ngoài rồi xoá bản rõ)
#
# 1. `keytool` sinh kho khoá PKCS12 (RSA 4096, hạn 30 năm) trong /dev/shm (tmpfs; máy bật swap vẫn có thể đẩy ra đĩa), mật khẩu ngẫu nhiên.
# 2. Đẩy kho khoá (base64), mật khẩu, alias vào Environment `release` qua stdin - không in, không nằm trong tham số lệnh.
# 3. Sao lưu `age -p` (BẮT BUỘC khi chủ dự án tự chạy - SECURITY_BASELINE 12.2: khoá ký phát hành có >= 1 bản sao lưu mã hoá
#    ngoài máy; mất khoá APK ⇒ người dùng phải gỡ cài lại). Tệp .age chứa cả mật khẩu kho khoá.
# 4. Ghi SHA-256 chứng thư (CÔNG KHAI) vào data/android/<loại>-signing-cert.sha256; release.yml đối chiếu với APK đã ký.
# 5. Xoá bản rõ trong /dev/shm.
#
# Đã có secret thì DỪNG: không bao giờ tự xoay khoá (bản đã cài chỉ nhận cập nhật cùng khoá).
set -euo pipefail
set +x
cd "$(dirname "$0")/.."

REPO="tsumind-org/tsuscan"
MOI_TRUONG="release"
TAI_KHOAN="${TAI_KHOAN:-tsumind-tsudev}"  # TMNC-EXCEPTION: tên tài khoản GitHub thật

dung() { echo "DỪNG: $*" >&2; exit 1; }
# Đích sao lưu: tuyệt đối, .age, chưa tồn tại, ngoài repo, thư mục có sẵn và không phải RAM (tmpfs mất khi khởi động lại).
dich_hop_le() {
  [[ "$1" == /*.age && ! -e "$1" && "$1" != "$PWD"/* && -d "$(dirname "$1")" ]] || return 1
  case "$(stat -f -c %T "$(dirname "$1")")" in tmpfs|ramfs) return 1 ;; esac
}

# Chuỗi xác nhận: bỏ \r (Windows Terminal), khoảng trắng thừa/đặc biệt, chữ thường và dấu tiếng Việt do bộ gõ chèn
# ("tạo khoá" ⇒ "TAO KHOA"). Chỉ là bước chống gõ nhầm, không phải bí mật.
xac_nhan_khop() {
  local x
  x=$(printf '%s' "$1" | tr -d '\r' | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | tr '[:lower:]' '[:upper:]' | tr -cs 'A-Z' ' ')
  x="${x# }"; x="${x% }"
  [[ "$x" == "TAO KHOA" ]]
}

LOAI="${1:-}"
case "$LOAI" in
  apk) TIEN_TO="TSUSCAN_APK"; ALIAS="tsuscan-apk-2026" ;;
  upload) TIEN_TO="TSUSCAN_PLAY_UPLOAD"; ALIAS="tsuscan-play-upload-2026" ;;
  *) dung "dùng: $0 apk|upload [--uy-quyen]" ;;
esac
UY_QUYEN=0
case "${2:-}" in
  "") ;;
  --uy-quyen) UY_QUYEN=1 ;;
  *) dung "tham số không hiểu: $2" ;;
esac
[[ $UY_QUYEN == 1 || ( -t 0 && -t 1 ) ]] || dung "chạy trong cửa sổ terminal thật (không qua agent, không qua ống)."
for c in gh keytool openssl base64 sha256sum cmp tar; do command -v "$c" >/dev/null || dung "thiếu lệnh $c"; done
[[ $UY_QUYEN == 1 ]] || command -v age >/dev/null || dung "thiếu lệnh age (cần cho bản sao lưu bắt buộc)"
[[ -d /dev/shm && -w /dev/shm ]] || dung "không có /dev/shm"
# Token chỉ gắn cho từng lệnh gh (không export ⇒ openssl/keytool/age không nhận).
token_gh="$(command gh auth token --user "$TAI_KHOAN")" || dung "gh chưa đăng nhập tài khoản $TAI_KHOAN"
gh() { GH_TOKEN="$token_gh" command gh "$@"; }
[[ "$(gh api "repos/$REPO" --jq .permissions.admin)" == true ]] || dung "$TAI_KHOAN không phải admin của $REPO"
gh api "repos/$REPO/environments/$MOI_TRUONG" >/dev/null 2>&1 || dung "chưa có Environment $MOI_TRUONG (tạo bằng tao-khoa-updater.sh)"
co=$(gh secret list --repo "$REPO" --env "$MOI_TRUONG" --json name --jq '.[].name')
grep -qx "${TIEN_TO}_STORE" <<<"$co" && dung "secret ${TIEN_TO}_STORE đã có - không ghi đè"
GHIM="data/android/${LOAI}-signing-cert.sha256"
[[ ! -s "$GHIM" ]] || dung "$GHIM đã có - không tạo khoá thứ hai"

echo "Sẽ tạo khoá ký Android '$ALIAS' ($LOAI) cho $REPO, Environment '$MOI_TRUONG'."
if [[ $UY_QUYEN == 0 ]]; then
  read -r -p "Gõ TAO KHOA (không dấu; nên tắt bộ gõ tiếng Việt) để tiếp tục: " tra_loi
  xac_nhan_khop "$tra_loi" || { printf 'Đã nhận: %q\n' "$tra_loi" >&2; dung "không tạo gì (chuỗi xác nhận không khớp)"; }
fi

tam="$(mktemp -d /dev/shm/tsuscan-ky.XXXXXX)"
chmod 700 "$tam"
trap 'rm -rf "$tam"; unset mk' EXIT
kho="$tam/kho"
mk="$(openssl rand -base64 33 | tr -d '/+=\n' | head -c 40)"
[[ ${#mk} -ge 32 ]] || dung "sinh mật khẩu lỗi"

# keytool đọc mật khẩu từ biến môi trường (:env), không qua tham số lệnh.
MK="$mk" keytool -genkeypair -keystore "$kho" -storetype PKCS12 -storepass:env MK -alias "$ALIAS" \
  -keyalg RSA -keysize 4096 -sigalg SHA256withRSA -validity 10950 \
  -dname "CN=TsuScan, O=TsuMIND, C=VN" >/dev/null 2>&1 || dung "keytool lỗi"
van_tay="$(MK="$mk" keytool -exportcert -keystore "$kho" -storetype PKCS12 -storepass:env MK -alias "$ALIAS" 2>/dev/null \
  | sha256sum | cut -d' ' -f1)"
[[ ${#van_tay} -eq 64 ]] || dung "không đọc được chứng thư"

if [[ $UY_QUYEN == 1 ]]; then
  # Bản rõ TẠM trên ổ Linux (SECURITY_BASELINE 12.2: 700/600, ngoài repo) - chỉ để chủ dự án sao lưu age -p bằng sao-luu-khoa-ky.sh.
  bm="$HOME/.config/tsumind/tsuscan-ky"
  (umask 077; mkdir -p "$bm")
  chmod 700 "$bm"
  [[ ! -e "$bm/$LOAI.p12" ]] || dung "$bm/$LOAI.p12 đã có (lần trước dở dang?) - 👤 chạy scripts/sao-luu-khoa-ky.sh rồi chạy lại"
  (umask 077; cp "$kho" "$bm/$LOAI.p12"; printf 'TSUSCAN_KY_ALIAS=%s\nTSUSCAN_KY_STORE_PASSWORD=%s\n' "$ALIAS" "$mk" > "$bm/$LOAI.env")
  chmod 600 "$bm/$LOAI.p12" "$bm/$LOAI.env"
  echo "(Chạy theo ủy quyền - bản rõ tạm ở $bm/$LOAI.{p12,env}. 👤 chạy scripts/sao-luu-khoa-ky.sh để mã hoá ra ổ ngoài.)"
else
  while :; do
    read -r -p "Đường dẫn tệp sao lưu .age (tuyệt đối, NGOÀI repo, nên là ổ rời): " tep
    dich_hop_le "$tep" && break
    echo "Cần đường dẫn tuyệt đối, đuôi .age, chưa tồn tại, ngoài repo, thư mục đã có và không nằm trong RAM (/tmp, /dev/shm)."
  done
  # Gói kho khoá + mật khẩu + alias thành một tệp tar trong RAM rồi mã hoá bằng cụm mật khẩu chủ dự án nhập.
  printf 'alias=%s\nstore_password=%s\n' "$ALIAS" "$mk" > "$tam/thong-tin.txt"
  (umask 077; tar -C "$tam" -cf - kho thong-tin.txt | age -p -o "$tep")
  echo "Giải mã thử (nhập lại cụm mật khẩu)..."
  mkdir "$tam/kiem"
  age -d "$tep" | tar -C "$tam/kiem" -xf - && cmp -s "$tam/kho" "$tam/kiem/kho" && cmp -s "$tam/thong-tin.txt" "$tam/kiem/thong-tin.txt" \
    || dung "giải mã thử không đạt - KHÔNG ghi secret. Bỏ tệp $tep (lần chạy sau sinh khoá KHÁC)"
  echo "Đã sao lưu: $tep  (chép ra ngoài máy; giữ cụm mật khẩu ở nơi khác)."
fi

printf '%s' "$mk" | gh secret set "${TIEN_TO}_STORE_PASSWORD" --repo "$REPO" --env "$MOI_TRUONG"
printf '%s' "$ALIAS" | gh secret set "${TIEN_TO}_KEY_ALIAS" --repo "$REPO" --env "$MOI_TRUONG"
# _STORE ghi SAU CÙNG: là mốc "đã xong" mà bước kiểm đầu script dựa vào; hỏng trước đó thì chạy lại được từ đầu.
base64 -w0 "$kho" | gh secret set "${TIEN_TO}_STORE" --repo "$REPO" --env "$MOI_TRUONG"
unset mk

mkdir -p data/android
printf '%s\n' "$van_tay" > "$GHIM"
echo
echo "XONG. SHA-256 chứng thư (CÔNG KHAI) đã ghi vào $GHIM:"
echo "  $van_tay"
echo "Báo agent: \"đã tạo keystore Android $LOAI\" để mở PR ghim vân tay."
