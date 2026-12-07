// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TsuScan';

  @override
  String get navLibrary => 'Documents';

  @override
  String get navScan => 'Scan';

  @override
  String get navSearch => 'Search';

  @override
  String get navSettings => 'Settings';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCreate => 'Create';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionRename => 'Rename';

  @override
  String get actionMove => 'Move to folder';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionClose => 'Close';

  @override
  String get libraryAllDocuments => 'All documents';

  @override
  String get libraryRootFolder => 'Unfiled';

  @override
  String get libraryFolders => 'Folders';

  @override
  String get libraryTags => 'Tags';

  @override
  String get libraryNewDocument => 'New document';

  @override
  String get libraryNewFolder => 'New folder';

  @override
  String get libraryNewTag => 'New tag';

  @override
  String get libraryImportImages => 'Import images';

  @override
  String get libraryEmptyTitle => 'No documents yet';

  @override
  String get libraryEmptyBody =>
      'Create a new document or import existing images. Everything is encrypted and stays on this device.';

  @override
  String get libraryNoMatch => 'No documents match this filter';

  @override
  String get libraryClearFilter => 'Clear filter';

  @override
  String libraryPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: 'No pages',
    );
    return '$_temp0';
  }

  @override
  String libraryUpdated(String time) {
    return 'Edited $time';
  }

  @override
  String get dialogDocumentTitle => 'Document name';

  @override
  String get dialogFolderName => 'Folder name';

  @override
  String get dialogTagName => 'Tag name';

  @override
  String dialogDefaultDocumentTitle(String date) {
    return 'Document $date';
  }

  @override
  String get dialogNameRequired => 'Enter a name (up to 200 characters)';

  @override
  String get confirmDeleteDocumentTitle => 'Delete document?';

  @override
  String confirmDeleteDocumentBody(String title) {
    return '\"$title\" and all of its pages will be permanently deleted from this device. This cannot be undone.';
  }

  @override
  String get confirmDeleteFolderTitle => 'Delete folder?';

  @override
  String confirmDeleteFolderBody(String name) {
    return 'Documents in \"$name\" are kept and moved to the parent folder.';
  }

  @override
  String get confirmDeleteTagTitle => 'Delete tag?';

  @override
  String confirmDeleteTagBody(String name) {
    return 'The tag \"$name\" will be removed from every document.';
  }

  @override
  String get confirmDeletePageTitle => 'Delete page?';

  @override
  String get confirmDeletePageBody => 'This page will be permanently deleted from this device. This cannot be undone.';

  @override
  String get documentNoPages => 'This document has no pages yet. Add images to get started.';

  @override
  String get documentAddPages => 'Add pages from images';

  @override
  String documentPageLabel(int number) {
    return 'Page $number';
  }

  @override
  String get documentTagsTitle => 'Tags';

  @override
  String get documentMoveRoot => 'Top level';

  @override
  String documentImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Added $count pages', one: 'Added 1 page');
    return '$_temp0';
  }

  @override
  String documentImportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unreadable images were skipped',
      one: '1 unreadable image was skipped',
    );
    return '$_temp0';
  }

  @override
  String get documentOcrPending => 'No recognized text yet.';

  @override
  String get pagerPerPage => '/ page';

  @override
  String pagerSummary(int from, int to, int total) {
    final intl.NumberFormat fromNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String fromString = fromNumberFormat.format(from);
    final intl.NumberFormat toNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String toString = toNumberFormat.format(to);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$fromString-$toString of $totalString';
  }

  @override
  String get pagerEmpty => '0 of 0';

  @override
  String get pagerPrevious => 'Previous';

  @override
  String get pagerNext => 'Next';

  @override
  String get pagerPageSizeLabel => 'Records per page';

  @override
  String get scanTitle => 'Scan documents';

  @override
  String get searchHint => 'Search titles or page text (accents optional)';

  @override
  String get searchMinChars => 'Type at least 2 characters';

  @override
  String searchNoResults(String query) {
    return 'No results for \"$query\"';
  }

  @override
  String get searchAccentLess => 'Accent-insensitive match';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsAppLock => 'Lock app with a PIN';

  @override
  String get settingsAppLockBody => 'Ask for the PIN on launch or after 1 minute in the background';

  @override
  String get settingsBiometric => 'Unlock with biometrics';

  @override
  String get settingsBiometricUnavailable => 'Biometrics are unavailable or not set up on this device';

  @override
  String get settingsChangePin => 'Change PIN';

  @override
  String get settingsStorageNote =>
      'Your data is encrypted with a key kept in the operating system\'s secure storage and never leaves this device.';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String app, String core) {
    return 'Version $app · core $core';
  }

  @override
  String get settingsLicense => 'Open source under AGPL-3.0';

  @override
  String get settingsLicenses => 'Third-party licenses';

  @override
  String get pinSetTitle => 'Set a PIN';

  @override
  String get pinConfirmTitle => 'Confirm your PIN';

  @override
  String get pinHint => '4-12 digits';

  @override
  String get pinMismatch => 'The PINs do not match';

  @override
  String get pinInvalid => 'A PIN must be 4-12 digits';

  @override
  String get lockTitle => 'TsuScan is locked';

  @override
  String get lockEnterPin => 'Enter your PIN';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockUseBiometric => 'Use biometrics';

  @override
  String get lockBiometricReason => 'Unlock TsuScan';

  @override
  String lockWrongPin(int count) {
    return 'Wrong PIN ($count attempts)';
  }

  @override
  String lockWait(int seconds) {
    return 'Try again in $seconds seconds';
  }

  @override
  String get startupOpening => 'Opening your library…';

  @override
  String get startupWebNotice =>
      'The web version is a preview: data lives in memory only and is lost when the tab closes. The full web version (encrypted, persistent) comes later.';

  @override
  String get startupErrorTitle => 'Could not open your library';

  @override
  String get startupKeyMissing =>
      'The decryption key in this device\'s secure storage is gone (for example after a device restore or an incomplete uninstall). The old data cannot be read without it.';

  @override
  String get startupResetLibrary => 'Create a new library (erase old data)';

  @override
  String get startupResetConfirm => 'All old documents on this device will be permanently erased. Continue?';

  @override
  String get errorWrongKey => 'The decryption key does not match the library on this device.';

  @override
  String get errorNotFound => 'This item no longer exists.';

  @override
  String get errorInvalidInput => 'The input is not valid.';

  @override
  String get errorUnsupportedImage => 'The image is unreadable or its format is not supported (JPEG, PNG, WebP).';

  @override
  String get errorImageTooLarge => 'The image is too large (100 megapixels max).';

  @override
  String get errorStorage => 'A storage error occurred (disk full or no permission).';

  @override
  String get errorUnknown => 'An unexpected error occurred.';

  @override
  String pagerItems(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countString items', one: '1 item');
    return '$_temp0';
  }

  @override
  String pagerAnnounce(int from, int to, int total) {
    return 'Showing $from to $to of $total items';
  }

  @override
  String pagerFiltered(String range, int all) {
    final intl.NumberFormat allNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String allString = allNumberFormat.format(all);

    return '$range (filtered from $allString)';
  }

  @override
  String get scanIntro =>
      'Pick a mode and shoot. Page edges are detected and straightened on this device; images never leave it and are encrypted when saved.';

  @override
  String get scanStartCamera => 'Scan with camera';

  @override
  String get scanImport => 'Import existing photos';

  @override
  String get scanCameraUnsupported =>
      'In-app camera scanning is not available on this device yet. Import existing photos instead - edges are still detected and straightened.';

  @override
  String get scanModeLabel => 'Scan mode';

  @override
  String get scanModeDocument => 'Document';

  @override
  String get scanModeIdCard => 'ID card (2 sides)';

  @override
  String get scanModeBusinessCard => 'Business card';

  @override
  String get scanModeWhiteboard => 'Whiteboard';

  @override
  String get scanModePhoto => 'Photo';

  @override
  String get scanPermissionDenied =>
      'TsuScan is not allowed to use the camera. Turn on the Camera permission for TsuScan in your device settings and try again, or import existing photos.';

  @override
  String get scanOpenSettings => 'Open settings';

  @override
  String get scanModeBook => 'Book';

  @override
  String get scanModeCodes => 'QR/barcode';

  @override
  String get scanHintBook => 'Place both book pages side by side in the frame';

  @override
  String get scanHintCodes => 'Point at a QR code or barcode';

  @override
  String get scanCodeCopy => 'Copy';

  @override
  String get scanCodeCopied => 'Copied';

  @override
  String get scanCodesNone => 'No QR code or barcode found.';

  @override
  String scanCodesTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count codes found', one: '1 code found');
    return '$_temp0';
  }

  @override
  String get scanNoCamera => 'No camera found on this device.';

  @override
  String get scanCameraError => 'Could not open the camera. Close other apps using it and try again.';

  @override
  String get scanHintFind => 'Fit the document in the frame';

  @override
  String get scanHintHold => 'Hold still…';

  @override
  String get scanHintNext => 'Captured - place the next page';

  @override
  String get scanHintManual => 'Press the shutter when ready';

  @override
  String get scanSideFront => 'Front side';

  @override
  String get scanSideBack => 'Back side';

  @override
  String get scanAutoCapture => 'Auto capture';

  @override
  String get scanFlashOff => 'Flash: off';

  @override
  String get scanFlashAuto => 'Flash: auto';

  @override
  String get scanFlashTorch => 'Flash: always on';

  @override
  String get scanShutter => 'Capture';

  @override
  String scanPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pages', one: '1 page');
    return '$_temp0';
  }

  @override
  String get scanDone => 'Done';

  @override
  String get scanDiscardTitle => 'Discard captured pages?';

  @override
  String scanDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unsaved pages will be deleted.',
      one: '1 unsaved page will be deleted.',
    );
    return '$_temp0';
  }

  @override
  String get scanDiscard => 'Discard';

  @override
  String get scanReviewTitle => 'Review pages';

  @override
  String get scanAddMore => 'Capture more';

  @override
  String get scanSaveDocument => 'Save document';

  @override
  String scanSaving(int done, int total) {
    return 'Saving $done/$total…';
  }

  @override
  String get scanProcessing => 'Processing images…';

  @override
  String scanPageN(int n) {
    return 'Page $n';
  }

  @override
  String get scanEmptyReview => 'No pages yet.';

  @override
  String get scanEditTitle => 'Edit page';

  @override
  String get scanEditPage => 'Adjust corners and filter';

  @override
  String get scanDeletePage => 'Delete page';

  @override
  String get scanMoveUp => 'Move up';

  @override
  String get scanMoveDown => 'Move down';

  @override
  String get scanFullFrame => 'Full frame';

  @override
  String get scanRedetect => 'Detect again';

  @override
  String get scanNotFound => 'No page edges found - drag the four corners by hand.';

  @override
  String get scanInvalidQuad => 'The four corners must form a convex shape.';

  @override
  String get scanShowResult => 'Show result';

  @override
  String get scanShowCorners => 'Adjust corners';

  @override
  String get scanFilterLabel => 'Filter';

  @override
  String get scanFilterOriginal => 'Original';

  @override
  String get scanFilterAuto => 'Auto';

  @override
  String get scanFilterColor => 'Color';

  @override
  String get scanFilterGray => 'Grayscale';

  @override
  String get scanFilterBw => 'Black & white';

  @override
  String get scanFilterShadow => 'Remove shadows';

  @override
  String get scanFilterWhiteboard => 'Whiteboard';

  @override
  String get scanCornerTopLeft => 'Top-left corner';

  @override
  String get scanCornerTopRight => 'Top-right corner';

  @override
  String get scanCornerBottomRight => 'Bottom-right corner';

  @override
  String get scanCornerBottomLeft => 'Bottom-left corner';

  @override
  String get scanCornerHint => 'Drag to adjust; use arrow keys when focused';

  @override
  String get confirmTrashDocumentTitle => 'Move to trash?';

  @override
  String confirmTrashDocumentBody(String title, int days) {
    return '\"$title\" stays in the trash for $days days and is then permanently deleted. You can restore it before then.';
  }

  @override
  String get actionMoveToTrash => 'Move to trash';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionRestore => 'Restore';

  @override
  String get actionDeleteForever => 'Delete forever';

  @override
  String trashMoved(String title) {
    return 'Moved \"$title\" to the trash';
  }

  @override
  String trashRestored(String title) {
    return 'Restored \"$title\"';
  }

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashEmpty => 'The trash is empty';

  @override
  String trashHint(int days) {
    return 'Documents in the trash are permanently deleted after $days days.';
  }

  @override
  String trashPurgeOn(String date) {
    return 'Deleted for good on $date';
  }

  @override
  String get trashEmptyAll => 'Empty trash';

  @override
  String get confirmEmptyTrashTitle => 'Empty the trash?';

  @override
  String confirmEmptyTrashBody(int count) {
    return '$count documents will be permanently deleted from this device. This cannot be undone.';
  }

  @override
  String get confirmPurgeTitle => 'Delete forever?';

  @override
  String confirmPurgeBody(String title) {
    return '\"$title\" and all of its pages will be permanently deleted from this device. This cannot be undone.';
  }

  @override
  String get pageActions => 'Page actions';

  @override
  String get pageRotateRight => 'Rotate right';

  @override
  String get pageRotateLeft => 'Rotate left';

  @override
  String get pageMoveEarlier => 'Move earlier';

  @override
  String get pageMoveLater => 'Move later';

  @override
  String get pageMoveToDocument => 'Move to another document…';

  @override
  String get pageSplitFromHere => 'Split into a new document from here';

  @override
  String pageMovedTo(String title) {
    return 'Moved the page to \"$title\"';
  }

  @override
  String documentSplitTitle(String title) {
    return '$title (part 2)';
  }

  @override
  String documentSplitDone(int count, String title) {
    return 'Moved $count pages to \"$title\"';
  }

  @override
  String get documentMergeInto => 'Merge another document into this…';

  @override
  String get documentPickTitle => 'Choose a document';

  @override
  String get documentNoOthers => 'There are no other documents';

  @override
  String documentMerged(int count, String title) {
    return 'Merged $count pages from \"$title\"';
  }

  @override
  String get pageAnnotate => 'Annotate & sign';

  @override
  String get pageRedact => 'Redact';

  @override
  String annotateTitle(int page) {
    return 'Annotate page $page';
  }

  @override
  String get toolPen => 'Pen';

  @override
  String get toolHighlighter => 'Highlighter';

  @override
  String get toolText => 'Text';

  @override
  String get toolSignature => 'Signature';

  @override
  String get toolSelect => 'Select & move';

  @override
  String get toolEraser => 'Eraser';

  @override
  String get toolRedact => 'Redact';

  @override
  String get annotateRedo => 'Redo';

  @override
  String annotateColor(String name) {
    return 'Color $name';
  }

  @override
  String get colorBlack => 'black';

  @override
  String get colorBlue => 'blue';

  @override
  String get colorRed => 'red';

  @override
  String get colorGreen => 'green';

  @override
  String get colorYellow => 'yellow';

  @override
  String get annotateThickness => 'Thickness';

  @override
  String get annotateSize => 'Size';

  @override
  String get annotateTextPrompt => 'Text';

  @override
  String get annotateDeleteItem => 'Delete item';

  @override
  String get annotateSelectHint => 'Tap a text or signature to select, drag to move';

  @override
  String get annotateFlatten => 'Flatten into image';

  @override
  String get annotateFlattenTitle => 'Flatten annotations?';

  @override
  String get annotateFlattenBody =>
      'Annotations and signatures will be burned into the page image and can no longer be edited or removed.';

  @override
  String get annotateFlattenDone => 'Annotations flattened into the image';

  @override
  String get annotateDiscardTitle => 'Discard changes?';

  @override
  String get annotateDiscardBody => 'Unsaved annotations will be lost.';

  @override
  String get annotateDiscard => 'Discard';

  @override
  String get annotateSaved => 'Annotations saved';

  @override
  String get redactHint => 'Drag to mark areas to redact';

  @override
  String redactApply(int count) {
    return 'Redact $count areas';
  }

  @override
  String get redactClear => 'Clear marked areas';

  @override
  String redactConfirmTitle(int count) {
    return 'Permanently redact $count areas?';
  }

  @override
  String get redactConfirmBody =>
      'Pixels in the marked areas are erased and replaced with black. The page\'s recognized text (OCR) is removed too so no hidden text remains. This cannot be undone.';

  @override
  String get redactConfirmAction => 'Redact permanently';

  @override
  String redactDone(int count) {
    return 'Redacted $count areas';
  }

  @override
  String get signaturesTitle => 'My signatures';

  @override
  String get signaturesEmpty => 'No signatures yet';

  @override
  String get signaturesEmptyBody =>
      'Draw a signature or use a photo of one on paper. Signatures are encrypted in the vault on this device.';

  @override
  String get signaturesBody =>
      'Signatures are encrypted in the vault on this device. They are images (like signing a printout), not digital signatures.';

  @override
  String get signatureDraw => 'Draw signature';

  @override
  String get signatureFromPhoto => 'From a photo';

  @override
  String get signatureName => 'Signature name';

  @override
  String get signatureDefaultName => 'Signature';

  @override
  String get signatureClear => 'Clear';

  @override
  String get signaturePadHint => 'Sign in the box below';

  @override
  String signatureDeleteTitle(String name) {
    return 'Delete signature \"$name\"?';
  }

  @override
  String get signatureDeleteBody => 'Signatures already placed in documents are not affected.';

  @override
  String get signatureSaved => 'Signature saved';

  @override
  String get signaturePick => 'Choose a signature to insert';

  @override
  String get errorModelMissing => 'The text recognition model is not downloaded.';

  @override
  String get errorModelIntegrity => 'The model file is damaged or does not match. Download it again.';

  @override
  String get errorDownloadNetwork => 'Download failed because of a network error. Try again.';

  @override
  String get errorDownloadInsecure => 'Download blocked: the server redirected insecurely.';

  @override
  String get settingsOcr => 'Text recognition (OCR)';

  @override
  String get settingsOcrReady => 'Ready, recognizes text on this device';

  @override
  String settingsOcrNotReady(String size) {
    return 'Model not downloaded ($size)';
  }

  @override
  String get settingsAutoOcr => 'Recognize text after scanning';

  @override
  String get settingsAutoOcrBody => 'Recognize text right after saving a scan (needs the model).';

  @override
  String get ocrModelsIntro =>
      'TsuScan recognizes text on this device: images and text are never sent anywhere. Download the models below once; each file is integrity-checked (SHA-256) before use.';

  @override
  String ocrModelsTotal(String size) {
    return 'Download size: $size';
  }

  @override
  String get ocrDownload => 'Download model';

  @override
  String ocrDownloading(int percent) {
    return 'Downloading $percent%';
  }

  @override
  String get ocrDownloaded => 'Text recognition model downloaded';

  @override
  String get ocrRemove => 'Remove model';

  @override
  String get ocrRemoveTitle => 'Remove the text recognition model?';

  @override
  String ocrRemoveBody(String size) {
    return 'Recognized text is kept. To recognize more you will need to download it again ($size).';
  }

  @override
  String get ocrModelInstalled => 'Downloaded';

  @override
  String get ocrModelNotInstalled => 'Not downloaded';

  @override
  String ocrModelLicense(String license, String source) {
    return 'License $license · $source';
  }

  @override
  String get ocrRecognizePage => 'Recognize text on this page';

  @override
  String get ocrRecognizeDocument => 'Recognize text in the whole document';

  @override
  String ocrQueued(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count pages to the recognition queue',
      one: 'Added 1 page to the recognition queue',
    );
    return '$_temp0';
  }

  @override
  String ocrProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recognizing text, $count pages left',
      one: 'Recognizing text, 1 page left',
    );
    return '$_temp0';
  }

  @override
  String get ocrAllDone => 'Every page already has text.';

  @override
  String get ocrRecognizeAgain => 'Recognize again';

  @override
  String get ocrRecognizeAgainTitle => 'Recognize this page again?';

  @override
  String get ocrRecognizeAgainBody =>
      'The page\'s current text, including your edits, will be replaced by the new result.';

  @override
  String get pageText => 'Text';

  @override
  String pageTextTitle(int number) {
    return 'Text · Page $number';
  }

  @override
  String get pageTextEmpty => 'This page has no text yet.';

  @override
  String get pageTextHint => 'Fix misrecognized text, then tap Save';

  @override
  String get pageTextSaved => 'Text saved';

  @override
  String get pageTextCopied => 'Text copied';

  @override
  String get actionCopy => 'Copy';

  @override
  String get actionShare => 'Share';

  @override
  String smartRenameSuggestion(String title) {
    return 'Suggested name: $title';
  }

  @override
  String get docKindCitizenId => 'Citizen ID';

  @override
  String get docKindPassport => 'Passport';

  @override
  String get docKindDriverLicense => 'Driver\'s license';

  @override
  String get docKindInvoice => 'Invoice';

  @override
  String get docKindContract => 'Contract';

  @override
  String get docKindBusinessCard => 'Business card';

  @override
  String get saveToContacts => 'Save to contacts';

  @override
  String get vcardEmpty => 'Could not find a name, phone number or email on this card.';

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
}
