import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('vi')];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'TsuScan'**
  String get appTitle;

  /// No description provided for @navLibrary.
  ///
  /// In vi, this message translates to:
  /// **'Tài liệu'**
  String get navLibrary;

  /// No description provided for @navScan.
  ///
  /// In vi, this message translates to:
  /// **'Quét'**
  String get navScan;

  /// No description provided for @navSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm'**
  String get navSearch;

  /// No description provided for @navSettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get navSettings;

  /// No description provided for @actionCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get actionSave;

  /// No description provided for @actionCreate.
  ///
  /// In vi, this message translates to:
  /// **'Tạo'**
  String get actionCreate;

  /// No description provided for @actionDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get actionDelete;

  /// No description provided for @actionRename.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tên'**
  String get actionRename;

  /// No description provided for @actionMove.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển thư mục'**
  String get actionMove;

  /// No description provided for @actionRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get actionRetry;

  /// No description provided for @actionClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get actionClose;

  /// No description provided for @libraryAllDocuments.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả tài liệu'**
  String get libraryAllDocuments;

  /// No description provided for @libraryRootFolder.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xếp thư mục'**
  String get libraryRootFolder;

  /// No description provided for @libraryFolders.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục'**
  String get libraryFolders;

  /// No description provided for @libraryTags.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn'**
  String get libraryTags;

  /// No description provided for @libraryNewDocument.
  ///
  /// In vi, this message translates to:
  /// **'Tài liệu mới'**
  String get libraryNewDocument;

  /// No description provided for @libraryNewFolder.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục mới'**
  String get libraryNewFolder;

  /// No description provided for @libraryNewTag.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn mới'**
  String get libraryNewTag;

  /// No description provided for @libraryImportImages.
  ///
  /// In vi, this message translates to:
  /// **'Nhập ảnh'**
  String get libraryImportImages;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài liệu nào'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài liệu mới hoặc nhập ảnh có sẵn. Mọi dữ liệu được mã hóa và chỉ nằm trên máy này.'**
  String get libraryEmptyBody;

  /// No description provided for @libraryNoMatch.
  ///
  /// In vi, this message translates to:
  /// **'Không có tài liệu nào khớp bộ lọc'**
  String get libraryNoMatch;

  /// No description provided for @libraryClearFilter.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ lọc'**
  String get libraryClearFilter;

  /// No description provided for @libraryPages.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, =0{Chưa có trang} other{{count} trang}}'**
  String libraryPages(int count);

  /// No description provided for @libraryUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Sửa lúc {time}'**
  String libraryUpdated(String time);

  /// No description provided for @dialogDocumentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tên tài liệu'**
  String get dialogDocumentTitle;

  /// No description provided for @dialogFolderName.
  ///
  /// In vi, this message translates to:
  /// **'Tên thư mục'**
  String get dialogFolderName;

  /// No description provided for @dialogTagName.
  ///
  /// In vi, this message translates to:
  /// **'Tên nhãn'**
  String get dialogTagName;

  /// No description provided for @dialogDefaultDocumentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài liệu {date}'**
  String dialogDefaultDocumentTitle(String date);

  /// No description provided for @dialogNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên (tối đa 200 ký tự)'**
  String get dialogNameRequired;

  /// No description provided for @confirmDeleteDocumentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tài liệu?'**
  String get confirmDeleteDocumentTitle;

  /// No description provided for @confirmDeleteDocumentBody.
  ///
  /// In vi, this message translates to:
  /// **'\"{title}\" và mọi trang của nó sẽ bị xóa hẳn khỏi máy này. Không thể hoàn tác.'**
  String confirmDeleteDocumentBody(String title);

  /// No description provided for @confirmDeleteFolderTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa thư mục?'**
  String get confirmDeleteFolderTitle;

  /// No description provided for @confirmDeleteFolderBody.
  ///
  /// In vi, this message translates to:
  /// **'Tài liệu trong \"{name}\" được giữ lại và chuyển lên thư mục cha.'**
  String confirmDeleteFolderBody(String name);

  /// No description provided for @confirmDeleteTagTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa nhãn?'**
  String get confirmDeleteTagTitle;

  /// No description provided for @confirmDeleteTagBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn \"{name}\" sẽ được gỡ khỏi mọi tài liệu.'**
  String confirmDeleteTagBody(String name);

  /// No description provided for @confirmDeletePageTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa trang?'**
  String get confirmDeletePageTitle;

  /// No description provided for @confirmDeletePageBody.
  ///
  /// In vi, this message translates to:
  /// **'Trang này sẽ bị xóa hẳn khỏi máy. Không thể hoàn tác.'**
  String get confirmDeletePageBody;

  /// No description provided for @documentNoPages.
  ///
  /// In vi, this message translates to:
  /// **'Tài liệu chưa có trang. Thêm ảnh để bắt đầu.'**
  String get documentNoPages;

  /// No description provided for @documentAddPages.
  ///
  /// In vi, this message translates to:
  /// **'Thêm trang từ ảnh'**
  String get documentAddPages;

  /// No description provided for @documentPageLabel.
  ///
  /// In vi, this message translates to:
  /// **'Trang {number}'**
  String documentPageLabel(int number);

  /// No description provided for @documentTagsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gắn nhãn'**
  String get documentTagsTitle;

  /// No description provided for @documentMoveRoot.
  ///
  /// In vi, this message translates to:
  /// **'Thư mục gốc'**
  String get documentMoveRoot;

  /// No description provided for @documentImported.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Đã thêm {count} trang}}'**
  String documentImported(int count);

  /// No description provided for @documentImportSkipped.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{{count} ảnh không đọc được đã bị bỏ qua}}'**
  String documentImportSkipped(int count);

  /// No description provided for @documentOcrPending.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có chữ nhận dạng.'**
  String get documentOcrPending;

  /// No description provided for @pagerPerPage.
  ///
  /// In vi, this message translates to:
  /// **'/ trang'**
  String get pagerPerPage;

  /// No description provided for @pagerSummary.
  ///
  /// In vi, this message translates to:
  /// **'{from}-{to} / {total}'**
  String pagerSummary(int from, int to, int total);

  /// No description provided for @pagerEmpty.
  ///
  /// In vi, this message translates to:
  /// **'0 / 0'**
  String get pagerEmpty;

  /// No description provided for @pagerPrevious.
  ///
  /// In vi, this message translates to:
  /// **'Trước'**
  String get pagerPrevious;

  /// No description provided for @pagerNext.
  ///
  /// In vi, this message translates to:
  /// **'Sau'**
  String get pagerNext;

  /// No description provided for @pagerPageSizeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số bản ghi mỗi trang'**
  String get pagerPageSizeLabel;

  /// No description provided for @scanTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quét tài liệu'**
  String get scanTitle;

  /// No description provided for @searchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm theo tên hoặc chữ trong trang (gõ không dấu được)'**
  String get searchHint;

  /// No description provided for @searchMinChars.
  ///
  /// In vi, this message translates to:
  /// **'Nhập ít nhất 2 ký tự'**
  String get searchMinChars;

  /// No description provided for @searchNoResults.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy kết quả cho \"{query}\"'**
  String searchNoResults(String query);

  /// No description provided for @searchAccentLess.
  ///
  /// In vi, this message translates to:
  /// **'Khớp không dấu'**
  String get searchAccentLess;

  /// No description provided for @settingsAppearance.
  ///
  /// In vi, this message translates to:
  /// **'Giao diện'**
  String get settingsAppearance;

  /// No description provided for @settingsThemeLight.
  ///
  /// In vi, this message translates to:
  /// **'Sáng'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In vi, this message translates to:
  /// **'Tối'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In vi, this message translates to:
  /// **'Hệ thống'**
  String get settingsThemeSystem;

  /// No description provided for @settingsSecurity.
  ///
  /// In vi, this message translates to:
  /// **'Bảo mật'**
  String get settingsSecurity;

  /// No description provided for @settingsAppLock.
  ///
  /// In vi, this message translates to:
  /// **'Khóa ứng dụng bằng mã PIN'**
  String get settingsAppLock;

  /// No description provided for @settingsAppLockBody.
  ///
  /// In vi, this message translates to:
  /// **'Hỏi mã PIN khi mở app hoặc quay lại sau 1 phút'**
  String get settingsAppLockBody;

  /// No description provided for @settingsBiometric.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa bằng sinh trắc học'**
  String get settingsBiometric;

  /// No description provided for @settingsBiometricUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị này không hỗ trợ hoặc chưa cài sinh trắc học'**
  String get settingsBiometricUnavailable;

  /// No description provided for @settingsChangePin.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mã PIN'**
  String get settingsChangePin;

  /// No description provided for @settingsStorageNote.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu được mã hóa bằng khóa lưu trong kho bí mật của hệ điều hành và không rời khỏi máy.'**
  String get settingsStorageNote;

  /// No description provided for @settingsAbout.
  ///
  /// In vi, this message translates to:
  /// **'Giới thiệu'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản {app} · lõi {core}'**
  String settingsVersion(String app, String core);

  /// No description provided for @settingsLicense.
  ///
  /// In vi, this message translates to:
  /// **'Mã nguồn mở AGPL-3.0'**
  String get settingsLicense;

  /// No description provided for @settingsLicenses.
  ///
  /// In vi, this message translates to:
  /// **'Giấy phép bên thứ ba'**
  String get settingsLicenses;

  /// No description provided for @pinSetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đặt mã PIN'**
  String get pinSetTitle;

  /// No description provided for @pinConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập lại mã PIN'**
  String get pinConfirmTitle;

  /// No description provided for @pinHint.
  ///
  /// In vi, this message translates to:
  /// **'4-12 chữ số'**
  String get pinHint;

  /// No description provided for @pinMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Hai lần nhập không khớp'**
  String get pinMismatch;

  /// No description provided for @pinInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Mã PIN gồm 4-12 chữ số'**
  String get pinInvalid;

  /// No description provided for @lockTitle.
  ///
  /// In vi, this message translates to:
  /// **'TsuScan đang khóa'**
  String get lockTitle;

  /// No description provided for @lockEnterPin.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã PIN'**
  String get lockEnterPin;

  /// No description provided for @lockUnlock.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa'**
  String get lockUnlock;

  /// No description provided for @lockUseBiometric.
  ///
  /// In vi, this message translates to:
  /// **'Dùng sinh trắc học'**
  String get lockUseBiometric;

  /// No description provided for @lockBiometricReason.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa TsuScan'**
  String get lockBiometricReason;

  /// No description provided for @lockBiometricTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cần xác thực'**
  String get lockBiometricTitle;

  /// No description provided for @lockBiometricHint.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh danh tính'**
  String get lockBiometricHint;

  /// No description provided for @lockBiometricCancel.
  ///
  /// In vi, this message translates to:
  /// **'Dùng mã PIN'**
  String get lockBiometricCancel;

  /// No description provided for @lockWrongPin.
  ///
  /// In vi, this message translates to:
  /// **'Sai mã PIN ({count} lần)'**
  String lockWrongPin(int count);

  /// No description provided for @lockWait.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại sau {seconds} giây'**
  String lockWait(int seconds);

  /// No description provided for @startupOpening.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở kho tài liệu…'**
  String get startupOpening;

  /// No description provided for @startupWebNotice.
  ///
  /// In vi, this message translates to:
  /// **'Bản web đang thử nghiệm: dữ liệu chỉ nằm trong bộ nhớ và mất khi đóng tab. Bản web đầy đủ (mã hóa, lưu bền) sẽ có sau.'**
  String get startupWebNotice;

  /// No description provided for @startupErrorTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được kho tài liệu'**
  String get startupErrorTitle;

  /// No description provided for @startupKeyMissing.
  ///
  /// In vi, this message translates to:
  /// **'Khóa giải mã trong kho bí mật của máy không còn (có thể do khôi phục máy hoặc gỡ cài đặt dở). Dữ liệu cũ không thể đọc lại nếu thiếu khóa.'**
  String get startupKeyMissing;

  /// No description provided for @startupResetLibrary.
  ///
  /// In vi, this message translates to:
  /// **'Tạo kho mới (xóa dữ liệu cũ)'**
  String get startupResetLibrary;

  /// No description provided for @startupResetConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Toàn bộ tài liệu cũ trên máy này sẽ bị xóa hẳn. Tiếp tục?'**
  String get startupResetConfirm;

  /// No description provided for @errorWrongKey.
  ///
  /// In vi, this message translates to:
  /// **'Khóa giải mã không khớp với kho trên máy.'**
  String get errorWrongKey;

  /// No description provided for @errorNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Mục này không còn tồn tại.'**
  String get errorNotFound;

  /// No description provided for @errorInvalidInput.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu nhập không hợp lệ.'**
  String get errorInvalidInput;

  /// No description provided for @errorUnsupportedImage.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh không đọc được hoặc định dạng chưa hỗ trợ (JPEG, PNG, WebP).'**
  String get errorUnsupportedImage;

  /// No description provided for @errorImageTooLarge.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh quá lớn (tối đa 100 megapixel).'**
  String get errorImageTooLarge;

  /// No description provided for @errorStorage.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi lưu trữ trên máy (đầy bộ nhớ hoặc thiếu quyền).'**
  String get errorStorage;

  /// No description provided for @errorUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Đã xảy ra lỗi không mong muốn.'**
  String get errorUnknown;

  /// No description provided for @pagerItems.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{{count} mục}}'**
  String pagerItems(int count);

  /// No description provided for @pagerAnnounce.
  ///
  /// In vi, this message translates to:
  /// **'Đang hiển thị {from} đến {to} trong {total} mục'**
  String pagerAnnounce(int from, int to, int total);

  /// No description provided for @pagerFiltered.
  ///
  /// In vi, this message translates to:
  /// **'{range} (lọc từ {all})'**
  String pagerFiltered(String range, int all);

  /// No description provided for @scanIntro.
  ///
  /// In vi, this message translates to:
  /// **'Chọn chế độ rồi chụp. Mép giấy được dò và nắn thẳng ngay trên máy; ảnh không rời khỏi máy và được mã hóa khi lưu.'**
  String get scanIntro;

  /// No description provided for @scanStartCamera.
  ///
  /// In vi, this message translates to:
  /// **'Chụp bằng camera'**
  String get scanStartCamera;

  /// No description provided for @scanImport.
  ///
  /// In vi, this message translates to:
  /// **'Nhập ảnh có sẵn'**
  String get scanImport;

  /// No description provided for @scanCameraUnsupported.
  ///
  /// In vi, this message translates to:
  /// **'Máy này chưa quét bằng camera trong app được. Hãy nhập ảnh có sẵn - mép giấy vẫn được dò và nắn thẳng.'**
  String get scanCameraUnsupported;

  /// No description provided for @scanModeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ quét'**
  String get scanModeLabel;

  /// No description provided for @scanModeDocument.
  ///
  /// In vi, this message translates to:
  /// **'Tài liệu'**
  String get scanModeDocument;

  /// No description provided for @scanModeIdCard.
  ///
  /// In vi, this message translates to:
  /// **'CCCD 2 mặt'**
  String get scanModeIdCard;

  /// No description provided for @scanModeBusinessCard.
  ///
  /// In vi, this message translates to:
  /// **'Danh thiếp'**
  String get scanModeBusinessCard;

  /// No description provided for @scanModeWhiteboard.
  ///
  /// In vi, this message translates to:
  /// **'Bảng trắng'**
  String get scanModeWhiteboard;

  /// No description provided for @scanModePhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh'**
  String get scanModePhoto;

  /// No description provided for @scanPermissionDenied.
  ///
  /// In vi, this message translates to:
  /// **'TsuScan chưa được phép dùng camera. Bật quyền Camera cho TsuScan trong Cài đặt của máy rồi thử lại, hoặc nhập ảnh có sẵn.'**
  String get scanPermissionDenied;

  /// No description provided for @scanOpenSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở Cài đặt'**
  String get scanOpenSettings;

  /// No description provided for @scanModeBook.
  ///
  /// In vi, this message translates to:
  /// **'Sách'**
  String get scanModeBook;

  /// No description provided for @scanModeCodes.
  ///
  /// In vi, this message translates to:
  /// **'QR/mã vạch'**
  String get scanModeCodes;

  /// No description provided for @scanHintBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt hai trang sách nằm ngang trong khung'**
  String get scanHintBook;

  /// No description provided for @scanHintCodes.
  ///
  /// In vi, this message translates to:
  /// **'Đưa mã QR hoặc mã vạch vào khung'**
  String get scanHintCodes;

  /// No description provided for @scanCodeCopy.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép'**
  String get scanCodeCopy;

  /// No description provided for @scanCodeCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép'**
  String get scanCodeCopied;

  /// No description provided for @scanCodesNone.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy mã QR hay mã vạch nào.'**
  String get scanCodesNone;

  /// No description provided for @scanCodesTitle.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Đọc được {count} mã}}'**
  String scanCodesTitle(int count);

  /// No description provided for @scanNoCamera.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy camera trên máy này.'**
  String get scanNoCamera;

  /// No description provided for @scanCameraError.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được camera. Đóng các app khác đang dùng camera rồi thử lại.'**
  String get scanCameraError;

  /// No description provided for @scanHintFind.
  ///
  /// In vi, this message translates to:
  /// **'Đưa tài liệu vào khung'**
  String get scanHintFind;

  /// No description provided for @scanHintHold.
  ///
  /// In vi, this message translates to:
  /// **'Giữ yên…'**
  String get scanHintHold;

  /// No description provided for @scanHintNext.
  ///
  /// In vi, this message translates to:
  /// **'Đã chụp - đặt trang tiếp theo'**
  String get scanHintNext;

  /// No description provided for @scanHintManual.
  ///
  /// In vi, this message translates to:
  /// **'Bấm nút chụp khi sẵn sàng'**
  String get scanHintManual;

  /// No description provided for @scanSideFront.
  ///
  /// In vi, this message translates to:
  /// **'Mặt trước'**
  String get scanSideFront;

  /// No description provided for @scanSideBack.
  ///
  /// In vi, this message translates to:
  /// **'Mặt sau'**
  String get scanSideBack;

  /// No description provided for @scanAutoCapture.
  ///
  /// In vi, this message translates to:
  /// **'Tự chụp'**
  String get scanAutoCapture;

  /// No description provided for @scanFlashOff.
  ///
  /// In vi, this message translates to:
  /// **'Đèn: tắt'**
  String get scanFlashOff;

  /// No description provided for @scanFlashAuto.
  ///
  /// In vi, this message translates to:
  /// **'Đèn: tự động'**
  String get scanFlashAuto;

  /// No description provided for @scanFlashTorch.
  ///
  /// In vi, this message translates to:
  /// **'Đèn: luôn bật'**
  String get scanFlashTorch;

  /// No description provided for @scanShutter.
  ///
  /// In vi, this message translates to:
  /// **'Chụp'**
  String get scanShutter;

  /// No description provided for @scanPageCount.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{{count} trang}}'**
  String scanPageCount(int count);

  /// No description provided for @scanDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get scanDone;

  /// No description provided for @scanDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ các trang đã chụp?'**
  String get scanDiscardTitle;

  /// No description provided for @scanDiscardBody.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{{count} trang chưa lưu sẽ bị xóa khỏi máy.}}'**
  String scanDiscardBody(int count);

  /// No description provided for @scanDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get scanDiscard;

  /// No description provided for @scanReviewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt trang'**
  String get scanReviewTitle;

  /// No description provided for @scanAddMore.
  ///
  /// In vi, this message translates to:
  /// **'Chụp thêm'**
  String get scanAddMore;

  /// No description provided for @scanSaveDocument.
  ///
  /// In vi, this message translates to:
  /// **'Lưu tài liệu'**
  String get scanSaveDocument;

  /// No description provided for @scanSaving.
  ///
  /// In vi, this message translates to:
  /// **'Đang lưu {done}/{total}…'**
  String scanSaving(int done, int total);

  /// No description provided for @scanProcessing.
  ///
  /// In vi, this message translates to:
  /// **'Đang xử lý ảnh…'**
  String get scanProcessing;

  /// No description provided for @scanPageN.
  ///
  /// In vi, this message translates to:
  /// **'Trang {n}'**
  String scanPageN(int n);

  /// No description provided for @scanEmptyReview.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có trang nào.'**
  String get scanEmptyReview;

  /// No description provided for @scanEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh trang'**
  String get scanEditTitle;

  /// No description provided for @scanEditPage.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh góc và bộ lọc'**
  String get scanEditPage;

  /// No description provided for @scanDeletePage.
  ///
  /// In vi, this message translates to:
  /// **'Xóa trang'**
  String get scanDeletePage;

  /// No description provided for @scanMoveUp.
  ///
  /// In vi, this message translates to:
  /// **'Lên trước'**
  String get scanMoveUp;

  /// No description provided for @scanMoveDown.
  ///
  /// In vi, this message translates to:
  /// **'Xuống sau'**
  String get scanMoveDown;

  /// No description provided for @scanFullFrame.
  ///
  /// In vi, this message translates to:
  /// **'Cả khung'**
  String get scanFullFrame;

  /// No description provided for @scanRedetect.
  ///
  /// In vi, this message translates to:
  /// **'Dò lại'**
  String get scanRedetect;

  /// No description provided for @scanNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không dò được mép giấy - kéo bốn góc bằng tay.'**
  String get scanNotFound;

  /// No description provided for @scanInvalidQuad.
  ///
  /// In vi, this message translates to:
  /// **'Bốn góc phải tạo thành một tứ giác lồi.'**
  String get scanInvalidQuad;

  /// No description provided for @scanShowResult.
  ///
  /// In vi, this message translates to:
  /// **'Xem kết quả'**
  String get scanShowResult;

  /// No description provided for @scanShowCorners.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh góc'**
  String get scanShowCorners;

  /// No description provided for @scanFilterLabel.
  ///
  /// In vi, this message translates to:
  /// **'Bộ lọc'**
  String get scanFilterLabel;

  /// No description provided for @scanFilterOriginal.
  ///
  /// In vi, this message translates to:
  /// **'Gốc'**
  String get scanFilterOriginal;

  /// No description provided for @scanFilterAuto.
  ///
  /// In vi, this message translates to:
  /// **'Tự động'**
  String get scanFilterAuto;

  /// No description provided for @scanFilterColor.
  ///
  /// In vi, this message translates to:
  /// **'Màu'**
  String get scanFilterColor;

  /// No description provided for @scanFilterGray.
  ///
  /// In vi, this message translates to:
  /// **'Xám'**
  String get scanFilterGray;

  /// No description provided for @scanFilterBw.
  ///
  /// In vi, this message translates to:
  /// **'Đen trắng'**
  String get scanFilterBw;

  /// No description provided for @scanFilterShadow.
  ///
  /// In vi, this message translates to:
  /// **'Khử bóng'**
  String get scanFilterShadow;

  /// No description provided for @scanFilterWhiteboard.
  ///
  /// In vi, this message translates to:
  /// **'Bảng trắng'**
  String get scanFilterWhiteboard;

  /// No description provided for @scanCornerTopLeft.
  ///
  /// In vi, this message translates to:
  /// **'Góc trên bên trái'**
  String get scanCornerTopLeft;

  /// No description provided for @scanCornerTopRight.
  ///
  /// In vi, this message translates to:
  /// **'Góc trên bên phải'**
  String get scanCornerTopRight;

  /// No description provided for @scanCornerBottomRight.
  ///
  /// In vi, this message translates to:
  /// **'Góc dưới bên phải'**
  String get scanCornerBottomRight;

  /// No description provided for @scanCornerBottomLeft.
  ///
  /// In vi, this message translates to:
  /// **'Góc dưới bên trái'**
  String get scanCornerBottomLeft;

  /// No description provided for @scanCornerHint.
  ///
  /// In vi, this message translates to:
  /// **'Kéo để chỉnh; dùng phím mũi tên khi đang chọn'**
  String get scanCornerHint;

  /// No description provided for @confirmTrashDocumentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển vào thùng rác?'**
  String get confirmTrashDocumentTitle;

  /// No description provided for @confirmTrashDocumentBody.
  ///
  /// In vi, this message translates to:
  /// **'\"{title}\" sẽ nằm trong thùng rác {days} ngày rồi bị xóa hẳn. Có thể khôi phục trước đó.'**
  String confirmTrashDocumentBody(String title, int days);

  /// No description provided for @actionMoveToTrash.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển vào thùng rác'**
  String get actionMoveToTrash;

  /// No description provided for @actionUndo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tác'**
  String get actionUndo;

  /// No description provided for @actionRestore.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục'**
  String get actionRestore;

  /// No description provided for @actionDeleteForever.
  ///
  /// In vi, this message translates to:
  /// **'Xóa vĩnh viễn'**
  String get actionDeleteForever;

  /// No description provided for @trashMoved.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển \"{title}\" vào thùng rác'**
  String trashMoved(String title);

  /// No description provided for @trashRestored.
  ///
  /// In vi, this message translates to:
  /// **'Đã khôi phục \"{title}\"'**
  String trashRestored(String title);

  /// No description provided for @trashTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thùng rác'**
  String get trashTitle;

  /// No description provided for @trashEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Thùng rác trống'**
  String get trashEmpty;

  /// No description provided for @trashHint.
  ///
  /// In vi, this message translates to:
  /// **'Tài liệu trong thùng rác tự xóa hẳn sau {days} ngày.'**
  String trashHint(int days);

  /// No description provided for @trashPurgeOn.
  ///
  /// In vi, this message translates to:
  /// **'Xóa hẳn ngày {date}'**
  String trashPurgeOn(String date);

  /// No description provided for @trashEmptyAll.
  ///
  /// In vi, this message translates to:
  /// **'Dọn sạch thùng rác'**
  String get trashEmptyAll;

  /// No description provided for @confirmEmptyTrashTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dọn sạch thùng rác?'**
  String get confirmEmptyTrashTitle;

  /// No description provided for @confirmEmptyTrashBody.
  ///
  /// In vi, this message translates to:
  /// **'{count} tài liệu sẽ bị xóa hẳn khỏi máy này. Không thể hoàn tác.'**
  String confirmEmptyTrashBody(int count);

  /// No description provided for @confirmPurgeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa vĩnh viễn?'**
  String get confirmPurgeTitle;

  /// No description provided for @confirmPurgeBody.
  ///
  /// In vi, this message translates to:
  /// **'\"{title}\" và mọi trang của nó sẽ bị xóa hẳn khỏi máy này. Không thể hoàn tác.'**
  String confirmPurgeBody(String title);

  /// No description provided for @pageActions.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác với trang'**
  String get pageActions;

  /// No description provided for @pageRotateRight.
  ///
  /// In vi, this message translates to:
  /// **'Xoay phải'**
  String get pageRotateRight;

  /// No description provided for @pageRotateLeft.
  ///
  /// In vi, this message translates to:
  /// **'Xoay trái'**
  String get pageRotateLeft;

  /// No description provided for @pageMoveEarlier.
  ///
  /// In vi, this message translates to:
  /// **'Đưa lên trước'**
  String get pageMoveEarlier;

  /// No description provided for @pageMoveLater.
  ///
  /// In vi, this message translates to:
  /// **'Đưa ra sau'**
  String get pageMoveLater;

  /// No description provided for @pageMoveToDocument.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển sang tài liệu khác…'**
  String get pageMoveToDocument;

  /// No description provided for @pageSplitFromHere.
  ///
  /// In vi, this message translates to:
  /// **'Tách từ trang này thành tài liệu mới'**
  String get pageSplitFromHere;

  /// No description provided for @pageMovedTo.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển trang sang \"{title}\"'**
  String pageMovedTo(String title);

  /// No description provided for @documentSplitTitle.
  ///
  /// In vi, this message translates to:
  /// **'{title} (phần 2)'**
  String documentSplitTitle(String title);

  /// No description provided for @documentSplitDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã tách {count} trang sang \"{title}\"'**
  String documentSplitDone(int count, String title);

  /// No description provided for @documentMergeInto.
  ///
  /// In vi, this message translates to:
  /// **'Ghép tài liệu khác vào đây…'**
  String get documentMergeInto;

  /// No description provided for @documentPickTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tài liệu'**
  String get documentPickTitle;

  /// No description provided for @documentNoOthers.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài liệu nào khác'**
  String get documentNoOthers;

  /// No description provided for @documentMerged.
  ///
  /// In vi, this message translates to:
  /// **'Đã ghép {count} trang từ \"{title}\"'**
  String documentMerged(int count, String title);

  /// No description provided for @pageAnnotate.
  ///
  /// In vi, this message translates to:
  /// **'Chú thích & ký'**
  String get pageAnnotate;

  /// No description provided for @pageRedact.
  ///
  /// In vi, this message translates to:
  /// **'Che thông tin'**
  String get pageRedact;

  /// No description provided for @annotateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chú thích trang {page}'**
  String annotateTitle(int page);

  /// No description provided for @toolPen.
  ///
  /// In vi, this message translates to:
  /// **'Bút'**
  String get toolPen;

  /// No description provided for @toolHighlighter.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu'**
  String get toolHighlighter;

  /// No description provided for @toolText.
  ///
  /// In vi, this message translates to:
  /// **'Văn bản'**
  String get toolText;

  /// No description provided for @toolSignature.
  ///
  /// In vi, this message translates to:
  /// **'Chữ ký'**
  String get toolSignature;

  /// No description provided for @toolSelect.
  ///
  /// In vi, this message translates to:
  /// **'Chọn & di chuyển'**
  String get toolSelect;

  /// No description provided for @toolEraser.
  ///
  /// In vi, this message translates to:
  /// **'Tẩy'**
  String get toolEraser;

  /// No description provided for @toolRedact.
  ///
  /// In vi, this message translates to:
  /// **'Che'**
  String get toolRedact;

  /// No description provided for @annotateRedo.
  ///
  /// In vi, this message translates to:
  /// **'Làm lại'**
  String get annotateRedo;

  /// No description provided for @annotateColor.
  ///
  /// In vi, this message translates to:
  /// **'Màu {name}'**
  String annotateColor(String name);

  /// No description provided for @colorBlack.
  ///
  /// In vi, this message translates to:
  /// **'đen'**
  String get colorBlack;

  /// No description provided for @colorBlue.
  ///
  /// In vi, this message translates to:
  /// **'xanh dương'**
  String get colorBlue;

  /// No description provided for @colorRed.
  ///
  /// In vi, this message translates to:
  /// **'đỏ'**
  String get colorRed;

  /// No description provided for @colorGreen.
  ///
  /// In vi, this message translates to:
  /// **'xanh lá'**
  String get colorGreen;

  /// No description provided for @colorYellow.
  ///
  /// In vi, this message translates to:
  /// **'vàng'**
  String get colorYellow;

  /// No description provided for @annotateThickness.
  ///
  /// In vi, this message translates to:
  /// **'Độ dày'**
  String get annotateThickness;

  /// No description provided for @annotateSize.
  ///
  /// In vi, this message translates to:
  /// **'Cỡ'**
  String get annotateSize;

  /// No description provided for @annotateTextPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung văn bản'**
  String get annotateTextPrompt;

  /// No description provided for @annotateDeleteItem.
  ///
  /// In vi, this message translates to:
  /// **'Xóa đối tượng'**
  String get annotateDeleteItem;

  /// No description provided for @annotateSelectHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm vào chữ hoặc chữ ký để chọn, kéo để di chuyển'**
  String get annotateSelectHint;

  /// No description provided for @annotateFlatten.
  ///
  /// In vi, this message translates to:
  /// **'Làm phẳng vào ảnh'**
  String get annotateFlatten;

  /// No description provided for @annotateFlattenTitle.
  ///
  /// In vi, this message translates to:
  /// **'Làm phẳng chú thích?'**
  String get annotateFlattenTitle;

  /// No description provided for @annotateFlattenBody.
  ///
  /// In vi, this message translates to:
  /// **'Chú thích và chữ ký sẽ được in hẳn vào ảnh trang, không sửa hay gỡ được nữa.'**
  String get annotateFlattenBody;

  /// No description provided for @annotateFlattenDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã làm phẳng chú thích vào ảnh'**
  String get annotateFlattenDone;

  /// No description provided for @annotateDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thay đổi?'**
  String get annotateDiscardTitle;

  /// No description provided for @annotateDiscardBody.
  ///
  /// In vi, this message translates to:
  /// **'Các chú thích chưa lưu sẽ mất.'**
  String get annotateDiscardBody;

  /// No description provided for @annotateDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get annotateDiscard;

  /// No description provided for @annotateSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu chú thích'**
  String get annotateSaved;

  /// No description provided for @redactHint.
  ///
  /// In vi, this message translates to:
  /// **'Kéo để khoanh vùng cần che'**
  String get redactHint;

  /// No description provided for @redactApply.
  ///
  /// In vi, this message translates to:
  /// **'Che {count} vùng'**
  String redactApply(int count);

  /// No description provided for @redactClear.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ các vùng đã khoanh'**
  String get redactClear;

  /// No description provided for @redactConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Che vĩnh viễn {count} vùng?'**
  String redactConfirmTitle(int count);

  /// No description provided for @redactConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Điểm ảnh trong vùng che bị xóa hẳn và thay bằng màu đen. Chữ nhận dạng (OCR) của trang cũng bị xóa để không còn chữ trong vùng che. Không thể hoàn tác.'**
  String get redactConfirmBody;

  /// No description provided for @redactConfirmAction.
  ///
  /// In vi, this message translates to:
  /// **'Che vĩnh viễn'**
  String get redactConfirmAction;

  /// No description provided for @redactDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã che {count} vùng'**
  String redactDone(int count);

  /// No description provided for @signaturesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chữ ký của tôi'**
  String get signaturesTitle;

  /// No description provided for @signaturesEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có chữ ký'**
  String get signaturesEmpty;

  /// No description provided for @signaturesEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Vẽ chữ ký hoặc chụp chữ ký trên giấy. Chữ ký được mã hóa trong kho trên máy này.'**
  String get signaturesEmptyBody;

  /// No description provided for @signaturesBody.
  ///
  /// In vi, this message translates to:
  /// **'Chữ ký được mã hóa trong kho trên máy. Đây là chữ ký hình (như ký tay lên bản in), không phải chữ ký số.'**
  String get signaturesBody;

  /// No description provided for @signatureDraw.
  ///
  /// In vi, this message translates to:
  /// **'Vẽ chữ ký'**
  String get signatureDraw;

  /// No description provided for @signatureFromPhoto.
  ///
  /// In vi, this message translates to:
  /// **'Từ ảnh chụp chữ ký'**
  String get signatureFromPhoto;

  /// No description provided for @signatureName.
  ///
  /// In vi, this message translates to:
  /// **'Tên chữ ký'**
  String get signatureName;

  /// No description provided for @signatureDefaultName.
  ///
  /// In vi, this message translates to:
  /// **'Chữ ký'**
  String get signatureDefaultName;

  /// No description provided for @signatureClear.
  ///
  /// In vi, this message translates to:
  /// **'Xóa nét'**
  String get signatureClear;

  /// No description provided for @signaturePadHint.
  ///
  /// In vi, this message translates to:
  /// **'Ký vào khung bên dưới'**
  String get signaturePadHint;

  /// No description provided for @signatureDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa chữ ký \"{name}\"?'**
  String signatureDeleteTitle(String name);

  /// No description provided for @signatureDeleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Chữ ký đã chèn vào tài liệu không bị ảnh hưởng.'**
  String get signatureDeleteBody;

  /// No description provided for @signatureSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu chữ ký'**
  String get signatureSaved;

  /// No description provided for @signaturePick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn chữ ký để chèn'**
  String get signaturePick;

  /// No description provided for @errorModelMissing.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải mô hình nhận dạng chữ.'**
  String get errorModelMissing;

  /// No description provided for @errorModelIntegrity.
  ///
  /// In vi, this message translates to:
  /// **'Tệp mô hình bị hỏng hoặc không khớp, hãy tải lại.'**
  String get errorModelIntegrity;

  /// No description provided for @errorDownloadNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được do lỗi mạng. Hãy thử lại.'**
  String get errorDownloadNetwork;

  /// No description provided for @errorDownloadInsecure.
  ///
  /// In vi, this message translates to:
  /// **'Đã chặn tải: máy chủ chuyển hướng không an toàn.'**
  String get errorDownloadInsecure;

  /// No description provided for @settingsOcr.
  ///
  /// In vi, this message translates to:
  /// **'Nhận dạng chữ (OCR)'**
  String get settingsOcr;

  /// No description provided for @settingsOcrReady.
  ///
  /// In vi, this message translates to:
  /// **'Đã sẵn sàng, nhận dạng ngay trên máy'**
  String get settingsOcrReady;

  /// No description provided for @settingsOcrNotReady.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải mô hình ({size})'**
  String settingsOcrNotReady(String size);

  /// No description provided for @settingsAutoOcr.
  ///
  /// In vi, this message translates to:
  /// **'Tự nhận dạng sau khi quét'**
  String get settingsAutoOcr;

  /// No description provided for @settingsAutoOcrBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhận dạng chữ ngay sau khi lưu bản quét (cần mô hình).'**
  String get settingsAutoOcrBody;

  /// No description provided for @ocrModelsIntro.
  ///
  /// In vi, this message translates to:
  /// **'TsuScan nhận dạng chữ ngay trên máy: ảnh và chữ không gửi đi đâu. Cần tải một lần các mô hình dưới đây; tệp được kiểm tra toàn vẹn (SHA-256) trước khi dùng.'**
  String get ocrModelsIntro;

  /// No description provided for @ocrModelsTotal.
  ///
  /// In vi, this message translates to:
  /// **'Dung lượng cần tải: {size}'**
  String ocrModelsTotal(String size);

  /// No description provided for @ocrDownload.
  ///
  /// In vi, this message translates to:
  /// **'Tải mô hình'**
  String get ocrDownload;

  /// No description provided for @ocrDownloading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải {percent}%'**
  String ocrDownloading(int percent);

  /// No description provided for @ocrDownloaded.
  ///
  /// In vi, this message translates to:
  /// **'Đã tải xong mô hình nhận dạng chữ'**
  String get ocrDownloaded;

  /// No description provided for @ocrRemove.
  ///
  /// In vi, this message translates to:
  /// **'Xóa mô hình'**
  String get ocrRemove;

  /// No description provided for @ocrRemoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa mô hình nhận dạng chữ?'**
  String get ocrRemoveTitle;

  /// No description provided for @ocrRemoveBody.
  ///
  /// In vi, this message translates to:
  /// **'Chữ đã nhận dạng vẫn được giữ. Muốn nhận dạng tiếp phải tải lại ({size}).'**
  String ocrRemoveBody(String size);

  /// No description provided for @ocrModelInstalled.
  ///
  /// In vi, this message translates to:
  /// **'Đã tải'**
  String get ocrModelInstalled;

  /// No description provided for @ocrModelNotInstalled.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải'**
  String get ocrModelNotInstalled;

  /// No description provided for @ocrModelLicense.
  ///
  /// In vi, this message translates to:
  /// **'Giấy phép {license} · {source}'**
  String ocrModelLicense(String license, String source);

  /// No description provided for @ocrRecognizePage.
  ///
  /// In vi, this message translates to:
  /// **'Nhận dạng chữ trang này'**
  String get ocrRecognizePage;

  /// No description provided for @ocrRecognizeDocument.
  ///
  /// In vi, this message translates to:
  /// **'Nhận dạng chữ cả tài liệu'**
  String get ocrRecognizeDocument;

  /// No description provided for @ocrQueued.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Đã thêm {count} trang vào hàng nhận dạng}}'**
  String ocrQueued(int count);

  /// No description provided for @ocrProgress.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Đang nhận dạng chữ, còn {count} trang}}'**
  String ocrProgress(int count);

  /// No description provided for @ocrAllDone.
  ///
  /// In vi, this message translates to:
  /// **'Mọi trang đã có chữ.'**
  String get ocrAllDone;

  /// No description provided for @ocrRecognizeAgain.
  ///
  /// In vi, this message translates to:
  /// **'Nhận dạng lại'**
  String get ocrRecognizeAgain;

  /// No description provided for @ocrRecognizeAgainTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhận dạng lại trang?'**
  String get ocrRecognizeAgainTitle;

  /// No description provided for @ocrRecognizeAgainBody.
  ///
  /// In vi, this message translates to:
  /// **'Chữ hiện có của trang (kể cả phần đã sửa) sẽ bị thay bằng kết quả mới.'**
  String get ocrRecognizeAgainBody;

  /// No description provided for @pageText.
  ///
  /// In vi, this message translates to:
  /// **'Chữ'**
  String get pageText;

  /// No description provided for @pageTextTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chữ · Trang {number}'**
  String pageTextTitle(int number);

  /// No description provided for @pageTextEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Trang này chưa có chữ.'**
  String get pageTextEmpty;

  /// No description provided for @pageTextHint.
  ///
  /// In vi, this message translates to:
  /// **'Sửa chỗ nhận dạng sai rồi bấm Lưu'**
  String get pageTextHint;

  /// No description provided for @pageTextSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu chữ'**
  String get pageTextSaved;

  /// No description provided for @pageTextCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã chép chữ'**
  String get pageTextCopied;

  /// No description provided for @actionCopy.
  ///
  /// In vi, this message translates to:
  /// **'Chép'**
  String get actionCopy;

  /// No description provided for @actionShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ'**
  String get actionShare;

  /// No description provided for @smartRenameSuggestion.
  ///
  /// In vi, this message translates to:
  /// **'Gợi ý tên: {title}'**
  String smartRenameSuggestion(String title);

  /// No description provided for @docKindCitizenId.
  ///
  /// In vi, this message translates to:
  /// **'CCCD'**
  String get docKindCitizenId;

  /// No description provided for @docKindPassport.
  ///
  /// In vi, this message translates to:
  /// **'Hộ chiếu'**
  String get docKindPassport;

  /// No description provided for @docKindDriverLicense.
  ///
  /// In vi, this message translates to:
  /// **'Giấy phép lái xe'**
  String get docKindDriverLicense;

  /// No description provided for @docKindInvoice.
  ///
  /// In vi, this message translates to:
  /// **'Hóa đơn'**
  String get docKindInvoice;

  /// No description provided for @docKindContract.
  ///
  /// In vi, this message translates to:
  /// **'Hợp đồng'**
  String get docKindContract;

  /// No description provided for @docKindBusinessCard.
  ///
  /// In vi, this message translates to:
  /// **'Danh thiếp'**
  String get docKindBusinessCard;

  /// No description provided for @saveToContacts.
  ///
  /// In vi, this message translates to:
  /// **'Lưu vào danh bạ'**
  String get saveToContacts;

  /// No description provided for @vcardEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không tách được tên, số điện thoại hay email từ danh thiếp.'**
  String get vcardEmpty;

  /// No description provided for @errorWrongPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu không đúng.'**
  String get errorWrongPassword;

  /// No description provided for @errorWeakPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu quá ngắn.'**
  String get errorWeakPassword;

  /// No description provided for @errorCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy.'**
  String get errorCancelled;

  /// No description provided for @errorBackupCorrupt.
  ///
  /// In vi, this message translates to:
  /// **'Tệp sao lưu bị hỏng, bị sửa hoặc không phải tệp .tsubak.'**
  String get errorBackupCorrupt;

  /// No description provided for @errorBackupWrongApp.
  ///
  /// In vi, this message translates to:
  /// **'Tệp sao lưu này của ứng dụng khác.'**
  String get errorBackupWrongApp;

  /// No description provided for @errorBackupNewerVersion.
  ///
  /// In vi, this message translates to:
  /// **'Tệp được tạo bởi bản TsuScan mới hơn. Cập nhật app rồi thử lại.'**
  String get errorBackupNewerVersion;

  /// No description provided for @errorBackupTooLarge.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu vượt giới hạn sao lưu của bản này.'**
  String get errorBackupTooLarge;

  /// No description provided for @errorBackupClockDrift.
  ///
  /// In vi, this message translates to:
  /// **'Đồng hồ của máy tạo tệp lệch quá xa. Chỉnh lại giờ trên máy đó rồi xuất lại.'**
  String get errorBackupClockDrift;

  /// No description provided for @settingsBackup.
  ///
  /// In vi, this message translates to:
  /// **'Sao lưu'**
  String get settingsBackup;

  /// No description provided for @backupExport.
  ///
  /// In vi, this message translates to:
  /// **'Xuất dữ liệu'**
  String get backupExport;

  /// No description provided for @backupExportBody.
  ///
  /// In vi, this message translates to:
  /// **'Lưu toàn bộ thư viện ra một tệp .tsubak'**
  String get backupExportBody;

  /// No description provided for @backupImport.
  ///
  /// In vi, this message translates to:
  /// **'Nhập dữ liệu'**
  String get backupImport;

  /// No description provided for @backupImportBody.
  ///
  /// In vi, this message translates to:
  /// **'Gộp dữ liệu từ tệp .tsubak vào thư viện'**
  String get backupImportBody;

  /// No description provided for @backupEncrypt.
  ///
  /// In vi, this message translates to:
  /// **'Mã hóa bằng mật khẩu'**
  String get backupEncrypt;

  /// No description provided for @backupEncryptBody.
  ///
  /// In vi, this message translates to:
  /// **'Không có mật khẩu thì không ai mở được tệp, kể cả TsuScan. Hãy ghi nhớ mật khẩu.'**
  String get backupEncryptBody;

  /// No description provided for @backupPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get backupPassword;

  /// No description provided for @backupPasswordRepeat.
  ///
  /// In vi, this message translates to:
  /// **'Nhập lại mật khẩu'**
  String get backupPasswordRepeat;

  /// No description provided for @backupPasswordShow.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mật khẩu'**
  String get backupPasswordShow;

  /// No description provided for @backupPasswordHide.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn mật khẩu'**
  String get backupPasswordHide;

  /// No description provided for @backupPasswordTooShort.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu cần ít nhất {min} ký tự.'**
  String backupPasswordTooShort(int min);

  /// No description provided for @backupPasswordMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Hai mật khẩu không khớp.'**
  String get backupPasswordMismatch;

  /// No description provided for @backupPlainTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xuất không mã hóa?'**
  String get backupPlainTitle;

  /// No description provided for @backupPlainBody.
  ///
  /// In vi, this message translates to:
  /// **'Ai có tệp sẽ đọc được giấy tờ của bạn: căn cước, hợp đồng, hồ sơ… Chỉ chọn khi bạn tự giữ tệp ở nơi an toàn.'**
  String get backupPlainBody;

  /// No description provided for @backupPlainConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Vẫn xuất không mã hóa'**
  String get backupPlainConfirm;

  /// No description provided for @backupPlainWarning.
  ///
  /// In vi, this message translates to:
  /// **'Tệp sẽ không được mã hóa.'**
  String get backupPlainWarning;

  /// No description provided for @backupExportAction.
  ///
  /// In vi, this message translates to:
  /// **'Xuất'**
  String get backupExportAction;

  /// No description provided for @backupImportAction.
  ///
  /// In vi, this message translates to:
  /// **'Nhập'**
  String get backupImportAction;

  /// No description provided for @backupImportTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập dữ liệu'**
  String get backupImportTitle;

  /// No description provided for @backupImportExplain.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu trong tệp được gộp vào thư viện hiện có: mục mới được thêm, mỗi mục giữ bản sửa gần nhất (kể cả khi bản đó là xóa). Mục bạn đã xóa hẳn trên máy này không quay lại.'**
  String get backupImportExplain;

  /// No description provided for @backupImportPlain.
  ///
  /// In vi, this message translates to:
  /// **'Tệp này không được mã hóa.'**
  String get backupImportPlain;

  /// No description provided for @backupStageCollect.
  ///
  /// In vi, this message translates to:
  /// **'Đang đọc thư viện…'**
  String get backupStageCollect;

  /// No description provided for @backupStageWrite.
  ///
  /// In vi, this message translates to:
  /// **'Đang ghi tệp…'**
  String get backupStageWrite;

  /// No description provided for @backupStageRead.
  ///
  /// In vi, this message translates to:
  /// **'Đang kiểm tra tệp…'**
  String get backupStageRead;

  /// No description provided for @backupStageMerge.
  ///
  /// In vi, this message translates to:
  /// **'Đang gộp dữ liệu…'**
  String get backupStageMerge;

  /// No description provided for @backupStageSave.
  ///
  /// In vi, this message translates to:
  /// **'Đang lưu vào nơi đã chọn…'**
  String get backupStageSave;

  /// No description provided for @backupStageKdf.
  ///
  /// In vi, this message translates to:
  /// **'Đang xử lý mật khẩu, có thể mất vài giây…'**
  String get backupStageKdf;

  /// No description provided for @backupExported.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Đã xuất bản sao lưu ({count} tệp)}}'**
  String backupExported(int count);

  /// No description provided for @backupImported.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhập: thêm {added}, cập nhật {updated}, giữ nguyên {kept}'**
  String backupImported(int added, int updated, int kept);

  /// No description provided for @backupImportedCycles.
  ///
  /// In vi, this message translates to:
  /// **'{count} thư mục được đưa lên cấp gốc để tránh vòng lặp thư mục'**
  String backupImportedCycles(int count);

  /// No description provided for @backupCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy, thư viện không đổi.'**
  String get backupCancelled;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cần cập nhật ứng dụng'**
  String get updateRequiredTitle;

  /// Nguyên văn APP_INTEGRITY.md mục 2.2 - KHÔNG sửa câu chữ.
  ///
  /// In vi, this message translates to:
  /// **'Đã có phiên bản {latest}. Để bảo vệ an toàn cho bạn và hệ thống, phiên bản {current} không còn được sử dụng. Vui lòng cập nhật lên phiên bản mới nhất.'**
  String updateRequiredBody(String latest, String current);

  /// No description provided for @updateNow.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật ngay'**
  String get updateNow;

  /// No description provided for @updateExportData.
  ///
  /// In vi, this message translates to:
  /// **'Xuất dữ liệu'**
  String get updateExportData;

  /// No description provided for @updateOpenFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được trang tải bản mới. Hãy tải bản mới nhất tại scan.tsumind.com.'**
  String get updateOpenFailed;

  /// No description provided for @updateBadgeWarning.
  ///
  /// In vi, this message translates to:
  /// **'Có phiên bản mới - cần cập nhật'**
  String get updateBadgeWarning;

  /// No description provided for @updateBadgeCritical.
  ///
  /// In vi, this message translates to:
  /// **'Đã cũ nhiều phiên bản - cần cập nhật ngay'**
  String get updateBadgeCritical;

  /// No description provided for @updateDownloading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải bản cập nhật: {percent}% ({received} / {total})'**
  String updateDownloading(int percent, String received, String total);

  /// No description provided for @updateCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get updateCancel;

  /// No description provided for @updateInstalling.
  ///
  /// In vi, this message translates to:
  /// **'Đang cài đặt - hãy xác nhận trên màn hình cài của Android.'**
  String get updateInstalling;

  /// No description provided for @updateRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get updateRetry;

  /// No description provided for @updateReconfirm.
  ///
  /// In vi, this message translates to:
  /// **'Mở lại màn xác nhận cài'**
  String get updateReconfirm;

  /// No description provided for @updateManualDownload.
  ///
  /// In vi, this message translates to:
  /// **'Tải thủ công'**
  String get updateManualDownload;

  /// No description provided for @updateErrorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được bản cập nhật - hãy kiểm tra kết nối mạng rồi thử lại.'**
  String get updateErrorNetwork;

  /// No description provided for @updateErrorVerify.
  ///
  /// In vi, this message translates to:
  /// **'Bản cập nhật tải về không qua được bước kiểm tra an toàn nên chưa được cài.'**
  String get updateErrorVerify;

  /// No description provided for @updateErrorIo.
  ///
  /// In vi, this message translates to:
  /// **'Không ghi được tệp cập nhật - bộ nhớ máy có thể đã đầy.'**
  String get updateErrorIo;

  /// No description provided for @updateErrorNotNewer.
  ///
  /// In vi, this message translates to:
  /// **'Bản cập nhật không mới hơn phiên bản đang chạy nên chưa được cài.'**
  String get updateErrorNotNewer;

  /// No description provided for @updateErrorPermission.
  ///
  /// In vi, this message translates to:
  /// **'Cần cho phép TsuScan cài ứng dụng (màn cài đặt vừa mở) rồi bấm Thử lại.'**
  String get updateErrorPermission;

  /// No description provided for @updateErrorStorePending.
  ///
  /// In vi, this message translates to:
  /// **'Cửa hàng chưa có bản mới - thường chỉ chậm vài giờ, hãy thử lại sau.'**
  String get updateErrorStorePending;

  /// No description provided for @unofficialTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản không chính thức'**
  String get unofficialTitle;

  /// Nguyên văn APP_INTEGRITY.md mục 2.3 - KHÔNG sửa câu chữ.
  ///
  /// In vi, this message translates to:
  /// **'Ứng dụng này đã bị sửa đổi hoặc không được tải từ nguồn chính thức nên không thể kết nối với hệ thống TsuMIND. Hãy tải bản chính thức tại tsumind.com.'**
  String get unofficialBody;

  /// No description provided for @unofficialDownload.
  ///
  /// In vi, this message translates to:
  /// **'Tải bản chính thức'**
  String get unofficialDownload;

  /// No description provided for @unofficialOpenFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được trang tải. Hãy tải bản chính thức tại scan.tsumind.com.'**
  String get unofficialOpenFailed;

  /// No description provided for @externalTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở {dich} trên {mien}?'**
  String externalTitle(String dich, String mien);

  /// No description provided for @externalBodyBrowser.
  ///
  /// In vi, this message translates to:
  /// **'{app} sẽ mở trình duyệt của bạn tới địa chỉ dưới đây. Bạn có thể quay lại {app} bất cứ lúc nào.'**
  String externalBodyBrowser(String app);

  /// No description provided for @externalBodyStore.
  ///
  /// In vi, this message translates to:
  /// **'{app} sẽ mở cửa hàng ứng dụng của bạn tới địa chỉ dưới đây. Bạn có thể quay lại {app} bất cứ lúc nào.'**
  String externalBodyStore(String app);

  /// No description provided for @externalOpen.
  ///
  /// In vi, this message translates to:
  /// **'Mở {dich}'**
  String externalOpen(String dich);

  /// No description provided for @externalCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get externalCancel;

  /// No description provided for @externalOpenFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được địa chỉ này.'**
  String get externalOpenFailed;

  /// No description provided for @externalDestSupport.
  ///
  /// In vi, this message translates to:
  /// **'trang ủng hộ'**
  String get externalDestSupport;

  /// No description provided for @externalDestSite.
  ///
  /// In vi, this message translates to:
  /// **'trang sản phẩm'**
  String get externalDestSite;

  /// No description provided for @externalDestRelease.
  ///
  /// In vi, this message translates to:
  /// **'ghi chú phát hành'**
  String get externalDestRelease;

  /// No description provided for @supportTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ủng hộ tính năng mới'**
  String get supportTitle;

  /// No description provided for @supportBody1.
  ///
  /// In vi, this message translates to:
  /// **'{app} được tác giả xây dựng từ nhu cầu thực tế hằng ngày và phát hành miễn phí, không quảng cáo, không thu thập dữ liệu.'**
  String supportBody1(String app);

  /// No description provided for @supportBody2.
  ///
  /// In vi, this message translates to:
  /// **'Nếu {app} có ích với bạn, khoản ủng hộ giúp tác giả có thêm thời gian phát triển tính năng mới cho {app}. Ủng hộ là tự nguyện và không mở khoá gì thêm: mọi tính năng vẫn miễn phí cho tất cả mọi người.'**
  String supportBody2(String app);

  /// No description provided for @supportBody3.
  ///
  /// In vi, this message translates to:
  /// **'Kênh ủng hộ được công bố duy nhất tại tsumind.com.'**
  String get supportBody3;

  /// No description provided for @supportOpen.
  ///
  /// In vi, this message translates to:
  /// **'Mở trang ủng hộ'**
  String get supportOpen;

  /// No description provided for @supportClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get supportClose;

  /// No description provided for @settingsSupport.
  ///
  /// In vi, this message translates to:
  /// **'Ủng hộ'**
  String get settingsSupport;

  /// No description provided for @settingsSupportBody.
  ///
  /// In vi, this message translates to:
  /// **'Ủng hộ tính năng mới (tự nguyện, không mở khoá gì thêm)'**
  String get settingsSupportBody;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
