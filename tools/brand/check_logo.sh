#!/usr/bin/env bash
# Cổng logo trọn vẹn (HD-0159, BRAND_ASSETS.md 15.2): chạy check-logo-nen.py trên logo + icon + CSS của repo.
# Cần Pillow (WebP/AVIF) đúng bản ghim ở tools/brand/requirements.txt: PY=<python có pillow> ./tools/brand/check_logo.sh
# Ngoại lệ có lý do (mỗi dòng --bo-qua là một quyết định, thêm phải ghi vào assets/brand/README.md mục 5):
#   source/original       ảnh gốc chủ dự án giao, BẤT BIẾN, còn ô nền - dây chuyền tách nền ra master
#   source/master         trung gian có quầng sáng sát mép - build_brand.py đệm lề trong suốt trước khi sinh mọi cỡ
#   demo/*                ảnh minh hoạ trước/sau của website (ảnh chụp tài liệu, không phải logo)
#   tsumind-logo-*        logo ngang hệ sinh thái, sao chép nguyên từ bộ quy ước (chỉ cần hiển thị <= 240 px)
#   avatar-500, google-play-icon-*, android-adaptive-background-*  ảnh cửa hàng/ảnh đại diện/nền adaptive: nền liền theo yêu cầu nền tảng
#   web/icons/Icon-[0-9]* icon PWA thường theo yêu cầu nền tảng: nền navy liền (bản maskable riêng được kiểm đủ)
set -euo pipefail
cd "$(dirname "$0")/../.."
exec "${PY:-python3}" -I .standards/scripts/check-logo-nen.py \
  --min-px 32 \
  --bo-qua 'assets/brand/source/original/*' \
  --bo-qua 'assets/brand/source/master/*' \
  --bo-qua 'apps/site/public/demo/*' \
  --bo-qua 'apps/site/public/brand/tsumind-logo-*' \
  --bo-qua 'apps/app/web/icons/Icon-[0-9]*' \
  --bo-qua 'assets/brand/dist/social/avatar-*' \
  --bo-qua 'assets/brand/dist/app-icon/google-play-icon-*' \
  --bo-qua 'assets/brand/dist/app-icon/android-adaptive-background-*' \
  --css apps/site/src \
  assets/brand/dist apps/site/public apps/app/assets apps/app/android/app/src/main/res apps/app/web apps/app/windows/runner/resources
