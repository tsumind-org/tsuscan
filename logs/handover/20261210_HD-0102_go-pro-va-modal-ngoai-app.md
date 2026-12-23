# PHIẾU TRAO ĐỔI LIÊN DỰ ÁN - Gỡ TsuMIND Pro + modal xác nhận trước khi ra ngoài app (bộ quy ước 13.73.0)

- **Mã phiếu**: HD-0102
- **Từ**: `tsumind-org/tsumind-standards` (phiên điều phối, HD-0090 + HD-0091) - **Đến**: `tsumind-org/tsuscan`
- **Thời điểm**: 02:30 10/12/2026
- **Trạng thái**: ĐÓNG
- **Ưu tiên / hạn**: cao - gộp vào lần phát hành kế tiếp
- **Phiếu liên quan**: HD-0090, HD-0091 (repo website chính gửi bộ quy ước), ADR-0030

## 1. Bối cảnh

Chủ dự án quyết 10/12/2026: chưa có người dùng thực tế nên **gỡ hẳn TsuMIND Pro**. Bộ quy ước 13.73.0
([ADR-0030](https://github.com/tsumind-org/tsumind-standards/blob/main/docs/adr/0030-go-pro-chi-ung-ho-mo-ngoai-app-qua-modal.md),
`PRODUCT_POLICY.md` v7.0.0): không bán gì, không quyền lợi/huy hiệu đổi lấy tiền; chỉ còn nút "Ủng hộ" mở modal "Ủng hộ tính năng mới" dẫn
tới `tsumind.com/ung-ho?app=<slug>` (bản Google Play/App Store KHÔNG có nút). Mục 3.9 MỚI: mọi lối ra ngoài app (trình duyệt, cửa hàng,
app khác) qua modal xác nhận + danh sách trắng URL ghim trong mã. Không cần di trú quyền lợi: chưa ai mua.

**Riêng repo này**:
- Tệp có dấu vết Pro (quét 10/12/2026): `docs/store/IDENTITY.md`.
- Tệp có lời gọi mở URL/trình duyệt cần rà: `apps/app/linux/flutter/generated_plugin_registrant.cc`, `apps/app/linux/flutter/generated_plugins.cmake`, `apps/app/windows/flutter/generated_plugin_registrant.cc`, `apps/app/windows/flutter/generated_plugins.cmake`, `apps/site/public/_headers`, `apps/site/scripts/check-dist.mjs`, `apps/site/src/layouts/Trang.astro`, `apps/site/src/pages/bao-mat.astro` (+3 tệp).

## 2. Việc cụ thể

- [x] Đồng bộ bộ quy ước lên `13.73.0` (`./scripts/sync-standards.sh`); `tokens/pro-themes.*`, `assets/badges/`, `templates/tsulic/` biến
      mất khỏi `.standards/` - gỡ mọi chỗ nạp chúng.
- [x] **A. Gỡ Pro** (`PRODUCT_POLICY.md` mục 3, 7.2-7.6 ghi chú đã bỏ): màn mua, kiểm `.tsulic`/`revoked_lic`, Play Billing/IAP (thư viện +
      quyền `com.android.vending.BILLING`), mã sản phẩm cửa hàng, chủ đề Pro (`data-pro-theme`, `TsuProTheme`), huy hiệu Pro/Ủng hộ
      (`TsuBadge`), nhắc gia hạn, chuỗi "Pro", liên kết `tsumind.com/pro`. Lần chạy đầu bản mới `MAY` xoá khoá cục bộ `tsu.pro_*`.
- [x] **B. Nút Ủng hộ** (mục 3.7): chỉ ở Cài đặt + Giới thiệu, modal "Ủng hộ tính năng mới" nguyên văn
      `.standards/docs/templates/UNG_HO_VA_MO_NGOAI_APP.md` mục 2; bản dựng `play`/`appstore` không có nút (bỏ khi dựng, không chỉ ẩn).
      Repo không có giao diện người dùng (CLI/thư viện) ⇒ ghi `na` kèm lý do.
- [x] **C. Modal ra ngoài app** (mục 3.9): mọi lối ra qua modal xác nhận (focus "Huỷ", Esc/quay lại = Huỷ, không "Đừng hỏi lại") + danh sách
      trắng ghim trong mã; đủ bảng ca test mẫu mục 3 điểm 9 (gồm scheme cửa hàng, mở chuỗi đã tuần tự hoá lại). Flutter: dùng `tsumind_ui` khi có bản mới (phiếu ở `tsumind-ui-flutter`), chưa
      có thì tự viết đúng hành vi rồi chuyển sau. Tauri: lệnh Rust riêng, gỡ quyền `opener` rộng khỏi capability.
- [x] Tờ khai cửa hàng (nếu đã lên Play/Store): "không mua hàng trong ứng dụng"; sản phẩm đã tạo trên Play Console ⇒ chuyển ngừng hoạt
      động, không xoá (`STORE_SUBMISSION.md`). `THREAT_MODEL.md` bỏ mục giả mạo `.tsulic`/biên nhận, thêm "URL ngoài danh sách trắng".
- [x] Website sản phẩm: bỏ trang/khối Pro; nút Ủng hộ chỉ liên kết `tsumind.com/ung-ho?app=<slug>` (không tự nhận tiền).
      Website đổi nội dung ⇒ phiếu `WEB` cho website chính.

## 3. Bằng chứng

- Phiếu gốc ở bộ quy ước: `logs/handover/20261210_HD-0090_go-pro-chi-ung-ho.md`, `20261210_HD-0091_modal-truoc-khi-mo-trinh-duyet.md`.

## 4. Bài học rút ra

- Mô-đun thu tiền tách rời (bảng, route, màn hình riêng) giúp gỡ trọn không chạm phần còn lại; hỏi trước "đã ai trả tiền chưa" để biết có
  cần di trú quyền lợi.
- Yêu cầu toàn hệ chỉ ghi ở phiếu một repo sẽ trôi (ECO1-g nằm 15 ngày) - phải thành phiếu `HD` ở bộ quy ước ngay.

## 6. Tiêu chí xong

- `git grep -iE "tsulic|pro_until|TsuBadge|ProPurchase|billing|tsumind\.com/pro"` (trừ `.standards/`, CHANGELOG) không còn kết quả; test modal
  + danh sách trắng xanh trong CI; bản phát hành kế không còn Pro.

## 7. Kết quả (phiên nhận điền)

- **Đã làm**: bộ quy ước v13.87.0 (PR #65). A: không còn dấu vết Pro/Billing/`.tsulic` (kiểm bằng `git grep`), `docs/store/IDENTITY.md` ghi "không bán gì". B: nút "Ủng hộ" ở Cài đặt (mục Giới thiệu) + modal nguyên văn mẫu; hằng biên dịch `kShowSupport` cắt nút ở bản `play`. C: `confirmAndOpenExternal` - mọi lối ra (Ủng hộ, tải bản cập nhật, tải bản chính thức) qua modal xác nhận (focus "Huỷ", Esc = Huỷ, mở đúng chuỗi tuần tự hoá lại); `allowedExternalUri` siết theo bảng ca mẫu (ký tự điều khiển, `\`, `%` ở authority, `xn--`, dấu chấm cuối, cổng khác 443, `%2e/%2f/%5c`); test `external_link_test.dart` đủ bảng ca (a-d) - 150 test đạt. `THREAT_MODEL.md` thêm dòng URL ngoài danh sách trắng. Website: liên kết "Ủng hộ" ở chân trang tới `tsumind.com/ung-ho?app=scan`.
- **Còn lại**: `ms-windows-store://` và `apps.microsoft.com` chưa thêm vì chưa có mã Store (làm cùng P10 Windows); phiếu `WEB` cho website chính về nút Ủng hộ.
- **Ngày**: 12/12/2026
- **Ghi chú cho phiên gửi**: cổng 5a của `check-standards.sh` v13.87.0 nghi 2 ô PIN (`lock_screen.dart:111`, `pin_setup.dart:67`) là ô mật khẩu - cần khai `.central-login-allow` hoặc phiếu RA_SOAT_DANG_NHAP (ngoài phạm vi phiếu này).
- **Đổi 24/12/2026** (ADR-0047 bộ quy ước): đã gỡ nút Ủng hộ, `kShowSupport`, modal và liên kết ở app lẫn website; phần B ở trên hết hiệu lực. Phần A và C giữ nguyên.
