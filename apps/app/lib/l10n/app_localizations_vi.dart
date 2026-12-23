// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'TsuScan';

  @override
  String get navLibrary => 'Tài liệu';

  @override
  String get navScan => 'Quét';

  @override
  String get navSearch => 'Tìm kiếm';

  @override
  String get navSettings => 'Cài đặt';

  @override
  String get actionCancel => 'Hủy';

  @override
  String get actionSave => 'Lưu';

  @override
  String get actionCreate => 'Tạo';

  @override
  String get actionDelete => 'Xóa';

  @override
  String get actionRename => 'Đổi tên';

  @override
  String get actionMove => 'Chuyển thư mục';

  @override
  String get actionRetry => 'Thử lại';

  @override
  String get actionClose => 'Đóng';

  @override
  String get libraryAllDocuments => 'Tất cả tài liệu';

  @override
  String get libraryRootFolder => 'Chưa xếp thư mục';

  @override
  String get libraryFolders => 'Thư mục';

  @override
  String get libraryTags => 'Nhãn';

  @override
  String get libraryNewDocument => 'Tài liệu mới';

  @override
  String get libraryNewFolder => 'Thư mục mới';

  @override
  String get libraryNewTag => 'Nhãn mới';

  @override
  String get libraryImportImages => 'Nhập ảnh';

  @override
  String get libraryEmptyTitle => 'Chưa có tài liệu nào';

  @override
  String get libraryEmptyBody =>
      'Tạo tài liệu mới hoặc nhập ảnh có sẵn. Mọi dữ liệu được mã hóa và chỉ nằm trên máy này.';

  @override
  String get libraryNoMatch => 'Không có tài liệu nào khớp bộ lọc';

  @override
  String get libraryClearFilter => 'Bỏ lọc';

  @override
  String libraryPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count trang', zero: 'Chưa có trang');
    return '$_temp0';
  }

  @override
  String libraryUpdated(String time) {
    return 'Sửa lúc $time';
  }

  @override
  String get dialogDocumentTitle => 'Tên tài liệu';

  @override
  String get dialogFolderName => 'Tên thư mục';

  @override
  String get dialogTagName => 'Tên nhãn';

  @override
  String dialogDefaultDocumentTitle(String date) {
    return 'Tài liệu $date';
  }

  @override
  String get dialogNameRequired => 'Nhập tên (tối đa 200 ký tự)';

  @override
  String get confirmDeleteDocumentTitle => 'Xóa tài liệu?';

  @override
  String confirmDeleteDocumentBody(String title) {
    return '\"$title\" và mọi trang của nó sẽ bị xóa hẳn khỏi máy này. Không thể hoàn tác.';
  }

  @override
  String get confirmDeleteFolderTitle => 'Xóa thư mục?';

  @override
  String confirmDeleteFolderBody(String name) {
    return 'Tài liệu trong \"$name\" được giữ lại và chuyển lên thư mục cha.';
  }

  @override
  String get confirmDeleteTagTitle => 'Xóa nhãn?';

  @override
  String confirmDeleteTagBody(String name) {
    return 'Nhãn \"$name\" sẽ được gỡ khỏi mọi tài liệu.';
  }

  @override
  String get confirmDeletePageTitle => 'Xóa trang?';

  @override
  String get confirmDeletePageBody => 'Trang này sẽ bị xóa hẳn khỏi máy. Không thể hoàn tác.';

  @override
  String get documentNoPages => 'Tài liệu chưa có trang. Thêm ảnh để bắt đầu.';

  @override
  String get documentAddPages => 'Thêm trang từ ảnh';

  @override
  String documentPageLabel(int number) {
    return 'Trang $number';
  }

  @override
  String get documentTagsTitle => 'Gắn nhãn';

  @override
  String get documentMoveRoot => 'Thư mục gốc';

  @override
  String documentImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Đã thêm $count trang');
    return '$_temp0';
  }

  @override
  String documentImportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ảnh không đọc được đã bị bỏ qua');
    return '$_temp0';
  }

  @override
  String get documentOcrPending => 'Chưa có chữ nhận dạng.';

  @override
  String get pagerPerPage => '/ trang';

  @override
  String pagerSummary(int from, int to, int total) {
    final intl.NumberFormat fromNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String fromString = fromNumberFormat.format(from);
    final intl.NumberFormat toNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String toString = toNumberFormat.format(to);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$fromString-$toString / $totalString';
  }

  @override
  String get pagerEmpty => '0 / 0';

  @override
  String get pagerPrevious => 'Trước';

  @override
  String get pagerNext => 'Sau';

  @override
  String get pagerPageSizeLabel => 'Số bản ghi mỗi trang';

  @override
  String get scanTitle => 'Quét tài liệu';

  @override
  String get searchHint => 'Tìm theo tên hoặc chữ trong trang (gõ không dấu được)';

  @override
  String get searchMinChars => 'Nhập ít nhất 2 ký tự';

  @override
  String searchNoResults(String query) {
    return 'Không tìm thấy kết quả cho \"$query\"';
  }

  @override
  String get searchAccentLess => 'Khớp không dấu';

  @override
  String get settingsAppearance => 'Giao diện';

  @override
  String get settingsThemeLight => 'Sáng';

  @override
  String get settingsThemeDark => 'Tối';

  @override
  String get settingsThemeSystem => 'Hệ thống';

  @override
  String get settingsSecurity => 'Bảo mật';

  @override
  String get settingsAppLock => 'Khóa ứng dụng bằng mã PIN';

  @override
  String get settingsAppLockBody => 'Hỏi mã PIN khi mở app hoặc quay lại sau 1 phút';

  @override
  String get settingsBiometric => 'Mở khóa bằng sinh trắc học';

  @override
  String get settingsBiometricUnavailable => 'Thiết bị này không hỗ trợ hoặc chưa cài sinh trắc học';

  @override
  String get settingsChangePin => 'Đổi mã PIN';

  @override
  String get settingsStorageNote =>
      'Dữ liệu được mã hóa bằng khóa lưu trong kho bí mật của hệ điều hành và không rời khỏi máy.';

  @override
  String get settingsAbout => 'Giới thiệu';

  @override
  String settingsVersion(String app, String core) {
    return 'Phiên bản $app · lõi $core';
  }

  @override
  String get settingsLicense => 'Mã nguồn mở AGPL-3.0';

  @override
  String get settingsLicenses => 'Giấy phép bên thứ ba';

  @override
  String get pinSetTitle => 'Đặt mã PIN';

  @override
  String get pinConfirmTitle => 'Nhập lại mã PIN';

  @override
  String get pinHint => '4-12 chữ số';

  @override
  String get pinMismatch => 'Hai lần nhập không khớp';

  @override
  String get pinInvalid => 'Mã PIN gồm 4-12 chữ số';

  @override
  String get lockTitle => 'TsuScan đang khóa';

  @override
  String get lockEnterPin => 'Nhập mã PIN';

  @override
  String get lockUnlock => 'Mở khóa';

  @override
  String get lockUseBiometric => 'Dùng sinh trắc học';

  @override
  String get lockBiometricReason => 'Mở khóa TsuScan';

  @override
  String get lockBiometricTitle => 'Cần xác thực';

  @override
  String get lockBiometricHint => 'Xác minh danh tính';

  @override
  String get lockBiometricCancel => 'Dùng mã PIN';

  @override
  String lockWrongPin(int count) {
    return 'Sai mã PIN ($count lần)';
  }

  @override
  String lockWait(int seconds) {
    return 'Thử lại sau $seconds giây';
  }

  @override
  String get startupOpening => 'Đang mở kho tài liệu…';

  @override
  String get startupWebNotice =>
      'Bản web đang thử nghiệm: dữ liệu chỉ nằm trong bộ nhớ và mất khi đóng tab. Bản web đầy đủ (mã hóa, lưu bền) sẽ có sau.';

  @override
  String get startupErrorTitle => 'Không mở được kho tài liệu';

  @override
  String get startupKeyMissing =>
      'Khóa giải mã trong kho bí mật của máy không còn (có thể do khôi phục máy hoặc gỡ cài đặt dở). Dữ liệu cũ không thể đọc lại nếu thiếu khóa.';

  @override
  String get startupResetLibrary => 'Tạo kho mới (xóa dữ liệu cũ)';

  @override
  String get startupResetConfirm => 'Toàn bộ tài liệu cũ trên máy này sẽ bị xóa hẳn. Tiếp tục?';

  @override
  String get errorWrongKey => 'Khóa giải mã không khớp với kho trên máy.';

  @override
  String get errorNotFound => 'Mục này không còn tồn tại.';

  @override
  String get errorInvalidInput => 'Dữ liệu nhập không hợp lệ.';

  @override
  String get errorUnsupportedImage => 'Ảnh không đọc được hoặc định dạng chưa hỗ trợ (JPEG, PNG, WebP).';

  @override
  String get errorImageTooLarge => 'Ảnh quá lớn (tối đa 100 megapixel).';

  @override
  String get errorStorage => 'Lỗi lưu trữ trên máy (đầy bộ nhớ hoặc thiếu quyền).';

  @override
  String get errorUnknown => 'Đã xảy ra lỗi không mong muốn.';

  @override
  String pagerItems(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countString mục');
    return '$_temp0';
  }

  @override
  String pagerAnnounce(int from, int to, int total) {
    return 'Đang hiển thị $from đến $to trong $total mục';
  }

  @override
  String pagerFiltered(String range, int all) {
    final intl.NumberFormat allNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String allString = allNumberFormat.format(all);

    return '$range (lọc từ $allString)';
  }

  @override
  String get scanIntro =>
      'Chọn chế độ rồi chụp. Mép giấy được dò và nắn thẳng ngay trên máy; ảnh không rời khỏi máy và được mã hóa khi lưu.';

  @override
  String get scanStartCamera => 'Chụp bằng camera';

  @override
  String get scanImport => 'Nhập ảnh có sẵn';

  @override
  String get scanCameraUnsupported =>
      'Máy này chưa quét bằng camera trong app được. Hãy nhập ảnh có sẵn - mép giấy vẫn được dò và nắn thẳng.';

  @override
  String get scanModeLabel => 'Chế độ quét';

  @override
  String get scanModeDocument => 'Tài liệu';

  @override
  String get scanModeIdCard => 'CCCD 2 mặt';

  @override
  String get scanModeBusinessCard => 'Danh thiếp';

  @override
  String get scanModeWhiteboard => 'Bảng trắng';

  @override
  String get scanModePhoto => 'Ảnh';

  @override
  String get scanPermissionDenied =>
      'TsuScan chưa được phép dùng camera. Bật quyền Camera cho TsuScan trong Cài đặt của máy rồi thử lại, hoặc nhập ảnh có sẵn.';

  @override
  String get scanOpenSettings => 'Mở Cài đặt';

  @override
  String get scanModeBook => 'Sách';

  @override
  String get scanModeCodes => 'QR/mã vạch';

  @override
  String get scanHintBook => 'Đặt hai trang sách nằm ngang trong khung';

  @override
  String get scanHintCodes => 'Đưa mã QR hoặc mã vạch vào khung';

  @override
  String get scanCodeCopy => 'Sao chép';

  @override
  String get scanCodeCopied => 'Đã sao chép';

  @override
  String get scanCodesNone => 'Không tìm thấy mã QR hay mã vạch nào.';

  @override
  String scanCodesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Đọc được $count mã');
    return '$_temp0';
  }

  @override
  String get scanNoCamera => 'Không tìm thấy camera trên máy này.';

  @override
  String get scanCameraError => 'Không mở được camera. Đóng các app khác đang dùng camera rồi thử lại.';

  @override
  String get scanHintFind => 'Đưa tài liệu vào khung';

  @override
  String get scanHintHold => 'Giữ yên…';

  @override
  String get scanHintNext => 'Đã chụp - đặt trang tiếp theo';

  @override
  String get scanHintManual => 'Bấm nút chụp khi sẵn sàng';

  @override
  String get scanSideFront => 'Mặt trước';

  @override
  String get scanSideBack => 'Mặt sau';

  @override
  String get scanAutoCapture => 'Tự chụp';

  @override
  String get scanFlashOff => 'Đèn: tắt';

  @override
  String get scanFlashAuto => 'Đèn: tự động';

  @override
  String get scanFlashTorch => 'Đèn: luôn bật';

  @override
  String get scanShutter => 'Chụp';

  @override
  String scanPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count trang');
    return '$_temp0';
  }

  @override
  String get scanDone => 'Xong';

  @override
  String get scanDiscardTitle => 'Bỏ các trang đã chụp?';

  @override
  String scanDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trang chưa lưu sẽ bị xóa khỏi máy.',
    );
    return '$_temp0';
  }

  @override
  String get scanDiscard => 'Bỏ';

  @override
  String get scanReviewTitle => 'Duyệt trang';

  @override
  String get scanAddMore => 'Chụp thêm';

  @override
  String get scanSaveDocument => 'Lưu tài liệu';

  @override
  String scanSaving(int done, int total) {
    return 'Đang lưu $done/$total…';
  }

  @override
  String get scanProcessing => 'Đang xử lý ảnh…';

  @override
  String scanPageN(int n) {
    return 'Trang $n';
  }

  @override
  String get scanEmptyReview => 'Chưa có trang nào.';

  @override
  String get scanEditTitle => 'Chỉnh trang';

  @override
  String get scanEditPage => 'Chỉnh góc và bộ lọc';

  @override
  String get scanDeletePage => 'Xóa trang';

  @override
  String get scanMoveUp => 'Lên trước';

  @override
  String get scanMoveDown => 'Xuống sau';

  @override
  String get scanFullFrame => 'Cả khung';

  @override
  String get scanRedetect => 'Dò lại';

  @override
  String get scanNotFound => 'Không dò được mép giấy - kéo bốn góc bằng tay.';

  @override
  String get scanInvalidQuad => 'Bốn góc phải tạo thành một tứ giác lồi.';

  @override
  String get scanShowResult => 'Xem kết quả';

  @override
  String get scanShowCorners => 'Chỉnh góc';

  @override
  String get scanFilterLabel => 'Bộ lọc';

  @override
  String get scanFilterOriginal => 'Gốc';

  @override
  String get scanFilterAuto => 'Tự động';

  @override
  String get scanFilterColor => 'Màu';

  @override
  String get scanFilterGray => 'Xám';

  @override
  String get scanFilterBw => 'Đen trắng';

  @override
  String get scanFilterShadow => 'Khử bóng';

  @override
  String get scanFilterWhiteboard => 'Bảng trắng';

  @override
  String get scanCornerTopLeft => 'Góc trên bên trái';

  @override
  String get scanCornerTopRight => 'Góc trên bên phải';

  @override
  String get scanCornerBottomRight => 'Góc dưới bên phải';

  @override
  String get scanCornerBottomLeft => 'Góc dưới bên trái';

  @override
  String get scanCornerHint => 'Kéo để chỉnh; dùng phím mũi tên khi đang chọn';

  @override
  String get confirmTrashDocumentTitle => 'Chuyển vào thùng rác?';

  @override
  String confirmTrashDocumentBody(String title, int days) {
    return '\"$title\" sẽ nằm trong thùng rác $days ngày rồi bị xóa hẳn. Có thể khôi phục trước đó.';
  }

  @override
  String get actionMoveToTrash => 'Chuyển vào thùng rác';

  @override
  String get actionUndo => 'Hoàn tác';

  @override
  String get actionRestore => 'Khôi phục';

  @override
  String get actionDeleteForever => 'Xóa vĩnh viễn';

  @override
  String trashMoved(String title) {
    return 'Đã chuyển \"$title\" vào thùng rác';
  }

  @override
  String trashRestored(String title) {
    return 'Đã khôi phục \"$title\"';
  }

  @override
  String get trashTitle => 'Thùng rác';

  @override
  String get trashEmpty => 'Thùng rác trống';

  @override
  String trashHint(int days) {
    return 'Tài liệu trong thùng rác tự xóa hẳn sau $days ngày.';
  }

  @override
  String trashPurgeOn(String date) {
    return 'Xóa hẳn ngày $date';
  }

  @override
  String get trashEmptyAll => 'Dọn sạch thùng rác';

  @override
  String get confirmEmptyTrashTitle => 'Dọn sạch thùng rác?';

  @override
  String confirmEmptyTrashBody(int count) {
    return '$count tài liệu sẽ bị xóa hẳn khỏi máy này. Không thể hoàn tác.';
  }

  @override
  String get confirmPurgeTitle => 'Xóa vĩnh viễn?';

  @override
  String confirmPurgeBody(String title) {
    return '\"$title\" và mọi trang của nó sẽ bị xóa hẳn khỏi máy này. Không thể hoàn tác.';
  }

  @override
  String get pageActions => 'Thao tác với trang';

  @override
  String get pageRotateRight => 'Xoay phải';

  @override
  String get pageRotateLeft => 'Xoay trái';

  @override
  String get pageMoveEarlier => 'Đưa lên trước';

  @override
  String get pageMoveLater => 'Đưa ra sau';

  @override
  String get pageMoveToDocument => 'Chuyển sang tài liệu khác…';

  @override
  String get pageSplitFromHere => 'Tách từ trang này thành tài liệu mới';

  @override
  String pageMovedTo(String title) {
    return 'Đã chuyển trang sang \"$title\"';
  }

  @override
  String documentSplitTitle(String title) {
    return '$title (phần 2)';
  }

  @override
  String documentSplitDone(int count, String title) {
    return 'Đã tách $count trang sang \"$title\"';
  }

  @override
  String get documentMergeInto => 'Ghép tài liệu khác vào đây…';

  @override
  String get documentPickTitle => 'Chọn tài liệu';

  @override
  String get documentNoOthers => 'Chưa có tài liệu nào khác';

  @override
  String documentMerged(int count, String title) {
    return 'Đã ghép $count trang từ \"$title\"';
  }

  @override
  String get pageAnnotate => 'Chú thích & ký';

  @override
  String get pageRedact => 'Che thông tin';

  @override
  String annotateTitle(int page) {
    return 'Chú thích trang $page';
  }

  @override
  String get toolPen => 'Bút';

  @override
  String get toolHighlighter => 'Đánh dấu';

  @override
  String get toolText => 'Văn bản';

  @override
  String get toolSignature => 'Chữ ký';

  @override
  String get toolSelect => 'Chọn & di chuyển';

  @override
  String get toolEraser => 'Tẩy';

  @override
  String get toolRedact => 'Che';

  @override
  String get annotateRedo => 'Làm lại';

  @override
  String annotateColor(String name) {
    return 'Màu $name';
  }

  @override
  String get colorBlack => 'đen';

  @override
  String get colorBlue => 'xanh dương';

  @override
  String get colorRed => 'đỏ';

  @override
  String get colorGreen => 'xanh lá';

  @override
  String get colorYellow => 'vàng';

  @override
  String get annotateThickness => 'Độ dày';

  @override
  String get annotateSize => 'Cỡ';

  @override
  String get annotateTextPrompt => 'Nội dung văn bản';

  @override
  String get annotateDeleteItem => 'Xóa đối tượng';

  @override
  String get annotateSelectHint => 'Chạm vào chữ hoặc chữ ký để chọn, kéo để di chuyển';

  @override
  String get annotateFlatten => 'Làm phẳng vào ảnh';

  @override
  String get annotateFlattenTitle => 'Làm phẳng chú thích?';

  @override
  String get annotateFlattenBody => 'Chú thích và chữ ký sẽ được in hẳn vào ảnh trang, không sửa hay gỡ được nữa.';

  @override
  String get annotateFlattenDone => 'Đã làm phẳng chú thích vào ảnh';

  @override
  String get annotateDiscardTitle => 'Bỏ thay đổi?';

  @override
  String get annotateDiscardBody => 'Các chú thích chưa lưu sẽ mất.';

  @override
  String get annotateDiscard => 'Bỏ';

  @override
  String get annotateSaved => 'Đã lưu chú thích';

  @override
  String get redactHint => 'Kéo để khoanh vùng cần che';

  @override
  String redactApply(int count) {
    return 'Che $count vùng';
  }

  @override
  String get redactClear => 'Bỏ các vùng đã khoanh';

  @override
  String redactConfirmTitle(int count) {
    return 'Che vĩnh viễn $count vùng?';
  }

  @override
  String get redactConfirmBody =>
      'Điểm ảnh trong vùng che bị xóa hẳn và thay bằng màu đen. Chữ nhận dạng (OCR) của trang cũng bị xóa để không còn chữ trong vùng che. Không thể hoàn tác.';

  @override
  String get redactConfirmAction => 'Che vĩnh viễn';

  @override
  String redactDone(int count) {
    return 'Đã che $count vùng';
  }

  @override
  String get signaturesTitle => 'Chữ ký của tôi';

  @override
  String get signaturesEmpty => 'Chưa có chữ ký';

  @override
  String get signaturesEmptyBody => 'Vẽ chữ ký hoặc chụp chữ ký trên giấy. Chữ ký được mã hóa trong kho trên máy này.';

  @override
  String get signaturesBody =>
      'Chữ ký được mã hóa trong kho trên máy. Đây là chữ ký hình (như ký tay lên bản in), không phải chữ ký số.';

  @override
  String get signatureDraw => 'Vẽ chữ ký';

  @override
  String get signatureFromPhoto => 'Từ ảnh chụp chữ ký';

  @override
  String get signatureName => 'Tên chữ ký';

  @override
  String get signatureDefaultName => 'Chữ ký';

  @override
  String get signatureClear => 'Xóa nét';

  @override
  String get signaturePadHint => 'Ký vào khung bên dưới';

  @override
  String signatureDeleteTitle(String name) {
    return 'Xóa chữ ký \"$name\"?';
  }

  @override
  String get signatureDeleteBody => 'Chữ ký đã chèn vào tài liệu không bị ảnh hưởng.';

  @override
  String get signatureSaved => 'Đã lưu chữ ký';

  @override
  String get signaturePick => 'Chọn chữ ký để chèn';

  @override
  String get errorModelMissing => 'Chưa tải mô hình nhận dạng chữ.';

  @override
  String get errorModelIntegrity => 'Tệp mô hình bị hỏng hoặc không khớp, hãy tải lại.';

  @override
  String get errorDownloadNetwork => 'Không tải được do lỗi mạng. Hãy thử lại.';

  @override
  String get errorDownloadInsecure => 'Đã chặn tải: máy chủ chuyển hướng không an toàn.';

  @override
  String get settingsOcr => 'Nhận dạng chữ (OCR)';

  @override
  String get settingsOcrReady => 'Đã sẵn sàng, nhận dạng ngay trên máy';

  @override
  String settingsOcrNotReady(String size) {
    return 'Chưa tải mô hình ($size)';
  }

  @override
  String get settingsAutoOcr => 'Tự nhận dạng sau khi quét';

  @override
  String get settingsAutoOcrBody => 'Nhận dạng chữ ngay sau khi lưu bản quét (cần mô hình).';

  @override
  String get ocrModelsIntro =>
      'TsuScan nhận dạng chữ ngay trên máy: ảnh và chữ không gửi đi đâu. Cần tải một lần các mô hình dưới đây; tệp được kiểm tra toàn vẹn (SHA-256) trước khi dùng.';

  @override
  String ocrModelsTotal(String size) {
    return 'Dung lượng cần tải: $size';
  }

  @override
  String get ocrDownload => 'Tải mô hình';

  @override
  String ocrDownloading(int percent) {
    return 'Đang tải $percent%';
  }

  @override
  String get ocrDownloaded => 'Đã tải xong mô hình nhận dạng chữ';

  @override
  String get ocrRemove => 'Xóa mô hình';

  @override
  String get ocrRemoveTitle => 'Xóa mô hình nhận dạng chữ?';

  @override
  String ocrRemoveBody(String size) {
    return 'Chữ đã nhận dạng vẫn được giữ. Muốn nhận dạng tiếp phải tải lại ($size).';
  }

  @override
  String get ocrModelInstalled => 'Đã tải';

  @override
  String get ocrModelNotInstalled => 'Chưa tải';

  @override
  String ocrModelLicense(String license, String source) {
    return 'Giấy phép $license · $source';
  }

  @override
  String get ocrRecognizePage => 'Nhận dạng chữ trang này';

  @override
  String get ocrRecognizeDocument => 'Nhận dạng chữ cả tài liệu';

  @override
  String ocrQueued(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Đã thêm $count trang vào hàng nhận dạng');
    return '$_temp0';
  }

  @override
  String ocrProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Đang nhận dạng chữ, còn $count trang');
    return '$_temp0';
  }

  @override
  String get ocrAllDone => 'Mọi trang đã có chữ.';

  @override
  String get ocrRecognizeAgain => 'Nhận dạng lại';

  @override
  String get ocrRecognizeAgainTitle => 'Nhận dạng lại trang?';

  @override
  String get ocrRecognizeAgainBody => 'Chữ hiện có của trang (kể cả phần đã sửa) sẽ bị thay bằng kết quả mới.';

  @override
  String get pageText => 'Chữ';

  @override
  String pageTextTitle(int number) {
    return 'Chữ · Trang $number';
  }

  @override
  String get pageTextEmpty => 'Trang này chưa có chữ.';

  @override
  String get pageTextHint => 'Sửa chỗ nhận dạng sai rồi bấm Lưu';

  @override
  String get pageTextSaved => 'Đã lưu chữ';

  @override
  String get pageTextCopied => 'Đã chép chữ';

  @override
  String get actionCopy => 'Chép';

  @override
  String get actionShare => 'Chia sẻ';

  @override
  String smartRenameSuggestion(String title) {
    return 'Gợi ý tên: $title';
  }

  @override
  String get docKindCitizenId => 'CCCD';

  @override
  String get docKindPassport => 'Hộ chiếu';

  @override
  String get docKindDriverLicense => 'Giấy phép lái xe';

  @override
  String get docKindInvoice => 'Hóa đơn';

  @override
  String get docKindContract => 'Hợp đồng';

  @override
  String get docKindBusinessCard => 'Danh thiếp';

  @override
  String get saveToContacts => 'Lưu vào danh bạ';

  @override
  String get vcardEmpty => 'Không tách được tên, số điện thoại hay email từ danh thiếp.';

  @override
  String get errorWrongPassword => 'Mật khẩu không đúng.';

  @override
  String get errorWeakPassword => 'Mật khẩu quá ngắn.';

  @override
  String get errorCancelled => 'Đã hủy.';

  @override
  String get errorBackupCorrupt => 'Tệp sao lưu bị hỏng, bị sửa hoặc không phải tệp .tsubak.';

  @override
  String get errorBackupWrongApp => 'Tệp sao lưu này của ứng dụng khác.';

  @override
  String get errorBackupNewerVersion => 'Tệp được tạo bởi bản TsuScan mới hơn. Cập nhật app rồi thử lại.';

  @override
  String get errorBackupTooLarge => 'Dữ liệu vượt giới hạn sao lưu của bản này.';

  @override
  String get errorBackupClockDrift => 'Đồng hồ của máy tạo tệp lệch quá xa. Chỉnh lại giờ trên máy đó rồi xuất lại.';

  @override
  String get settingsBackup => 'Sao lưu';

  @override
  String get backupExport => 'Xuất dữ liệu';

  @override
  String get backupExportBody => 'Lưu toàn bộ thư viện ra một tệp .tsubak';

  @override
  String get backupImport => 'Nhập dữ liệu';

  @override
  String get backupImportBody => 'Gộp dữ liệu từ tệp .tsubak vào thư viện';

  @override
  String get backupEncrypt => 'Mã hóa bằng mật khẩu';

  @override
  String get backupEncryptBody => 'Không có mật khẩu thì không ai mở được tệp, kể cả TsuScan. Hãy ghi nhớ mật khẩu.';

  @override
  String get backupPassword => 'Mật khẩu';

  @override
  String get backupPasswordRepeat => 'Nhập lại mật khẩu';

  @override
  String get backupPasswordShow => 'Hiện mật khẩu';

  @override
  String get backupPasswordHide => 'Ẩn mật khẩu';

  @override
  String backupPasswordTooShort(int min) {
    return 'Mật khẩu cần ít nhất $min ký tự.';
  }

  @override
  String get backupPasswordMismatch => 'Hai mật khẩu không khớp.';

  @override
  String get backupPlainTitle => 'Xuất không mã hóa?';

  @override
  String get backupPlainBody =>
      'Ai có tệp sẽ đọc được giấy tờ của bạn: căn cước, hợp đồng, hồ sơ… Chỉ chọn khi bạn tự giữ tệp ở nơi an toàn.';

  @override
  String get backupPlainConfirm => 'Vẫn xuất không mã hóa';

  @override
  String get backupPlainWarning => 'Tệp sẽ không được mã hóa.';

  @override
  String get backupExportAction => 'Xuất';

  @override
  String get backupImportAction => 'Nhập';

  @override
  String get backupImportTitle => 'Nhập dữ liệu';

  @override
  String get backupImportExplain =>
      'Dữ liệu trong tệp được gộp vào thư viện hiện có: mục mới được thêm, mỗi mục giữ bản sửa gần nhất (kể cả khi bản đó là xóa). Mục bạn đã xóa hẳn trên máy này không quay lại.';

  @override
  String get backupImportPlain => 'Tệp này không được mã hóa.';

  @override
  String get backupStageCollect => 'Đang đọc thư viện…';

  @override
  String get backupStageWrite => 'Đang ghi tệp…';

  @override
  String get backupStageRead => 'Đang kiểm tra tệp…';

  @override
  String get backupStageMerge => 'Đang gộp dữ liệu…';

  @override
  String get backupStageSave => 'Đang lưu vào nơi đã chọn…';

  @override
  String get backupStageKdf => 'Đang xử lý mật khẩu, có thể mất vài giây…';

  @override
  String backupExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Đã xuất bản sao lưu ($count tệp)');
    return '$_temp0';
  }

  @override
  String backupImported(int added, int updated, int kept) {
    return 'Đã nhập: thêm $added, cập nhật $updated, giữ nguyên $kept';
  }

  @override
  String backupImportedCycles(int count) {
    return '$count thư mục được đưa lên cấp gốc để tránh vòng lặp thư mục';
  }

  @override
  String get backupCancelled => 'Đã hủy, thư viện không đổi.';

  @override
  String get updateRequiredTitle => 'Cần cập nhật ứng dụng';

  @override
  String updateRequiredBody(String latest, String current) {
    return 'Đã có phiên bản $latest. Để bảo vệ an toàn cho bạn và hệ thống, phiên bản $current không còn được sử dụng. Vui lòng cập nhật lên phiên bản mới nhất.';
  }

  @override
  String get updateNow => 'Cập nhật ngay';

  @override
  String get updateExportData => 'Xuất dữ liệu';

  @override
  String get updateOpenFailed => 'Không mở được trang tải bản mới. Hãy tải bản mới nhất tại scan.tsumind.com.';

  @override
  String get updateBadgeWarning => 'Có phiên bản mới - cần cập nhật';

  @override
  String get updateBadgeCritical => 'Đã cũ nhiều phiên bản - cần cập nhật ngay';

  @override
  String updateDownloading(int percent, String received, String total) {
    return 'Đang tải bản cập nhật: $percent% ($received / $total)';
  }

  @override
  String get updateCancel => 'Hủy';

  @override
  String get updateInstalling => 'Đang cài đặt - hãy xác nhận trên màn hình cài của Android.';

  @override
  String get updateRetry => 'Thử lại';

  @override
  String get updateReconfirm => 'Mở lại màn xác nhận cài';

  @override
  String get updateManualDownload => 'Tải thủ công';

  @override
  String get updateErrorNetwork => 'Không tải được bản cập nhật - hãy kiểm tra kết nối mạng rồi thử lại.';

  @override
  String get updateErrorVerify => 'Bản cập nhật tải về không qua được bước kiểm tra an toàn nên chưa được cài.';

  @override
  String get updateErrorIo => 'Không ghi được tệp cập nhật - bộ nhớ máy có thể đã đầy.';

  @override
  String get updateErrorNotNewer => 'Bản cập nhật không mới hơn phiên bản đang chạy nên chưa được cài.';

  @override
  String get updateErrorPermission => 'Cần cho phép TsuScan cài ứng dụng (màn cài đặt vừa mở) rồi bấm Thử lại.';

  @override
  String get updateErrorStorePending => 'Cửa hàng chưa có bản mới - thường chỉ chậm vài giờ, hãy thử lại sau.';

  @override
  String get unofficialTitle => 'Phiên bản không chính thức';

  @override
  String get unofficialBody =>
      'Ứng dụng này đã bị sửa đổi hoặc không được tải từ nguồn chính thức nên không thể kết nối với hệ thống TsuMIND. Hãy tải bản chính thức tại tsumind.com.';

  @override
  String get unofficialDownload => 'Tải bản chính thức';

  @override
  String get unofficialOpenFailed => 'Không mở được trang tải. Hãy tải bản chính thức tại scan.tsumind.com.';

  @override
  String externalTitle(String dich, String mien) {
    return 'Mở $dich trên $mien?';
  }

  @override
  String externalBodyBrowser(String app) {
    return '$app sẽ mở trình duyệt của bạn tới địa chỉ dưới đây. Bạn có thể quay lại $app bất cứ lúc nào.';
  }

  @override
  String externalBodyStore(String app) {
    return '$app sẽ mở cửa hàng ứng dụng của bạn tới địa chỉ dưới đây. Bạn có thể quay lại $app bất cứ lúc nào.';
  }

  @override
  String externalOpen(String dich) {
    return 'Mở $dich';
  }

  @override
  String get externalCancel => 'Huỷ';

  @override
  String get externalOpenFailed => 'Không mở được địa chỉ này.';

  @override
  String get externalDestSupport => 'trang ủng hộ';

  @override
  String get externalDestSite => 'trang sản phẩm';

  @override
  String get externalDestRelease => 'ghi chú phát hành';

  @override
  String get supportTitle => 'Ủng hộ tính năng mới';

  @override
  String supportBody1(String app) {
    return '$app được tác giả xây dựng từ nhu cầu thực tế hằng ngày và phát hành miễn phí, không quảng cáo, không thu thập dữ liệu.';
  }

  @override
  String supportBody2(String app) {
    return 'Nếu $app có ích với bạn, khoản ủng hộ giúp tác giả có thêm thời gian phát triển tính năng mới cho $app. Ủng hộ là tự nguyện và không mở khoá gì thêm: mọi tính năng vẫn miễn phí cho tất cả mọi người.';
  }

  @override
  String get supportBody3 => 'Kênh ủng hộ được công bố duy nhất tại tsumind.com.';

  @override
  String get supportOpen => 'Mở trang ủng hộ';

  @override
  String get supportClose => 'Đóng';

  @override
  String get settingsSupport => 'Ủng hộ';

  @override
  String get settingsSupportBody => 'Ủng hộ tính năng mới (tự nguyện, không mở khoá gì thêm)';
}
