import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../data/ocr.dart';
import '../../ui/widgets/feedback.dart';
import 'ocr_models_page.dart';

/// Bảo đảm đã có mô hình OCR: chưa có ⇒ mở màn tải; trả `true` khi sẵn sàng.
Future<bool> ensureOcrReady(BuildContext context) async {
  final backend = AppScope.of(context).platform.ocr;
  if (!backend.supported) return false;
  if (await backend.ready()) return true;
  if (!context.mounted) return false;
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OcrModelsScreen()));
  return backend.ready();
}

/// Đưa các trang vào hàng nhận dạng (sau khi bảo đảm có mô hình) và báo số trang đã thêm.
Future<void> recognizePages(BuildContext context, String documentId, List<String> pageIds, {DocKind? hint}) async {
  if (pageIds.isEmpty) return;
  final app = AppScope.of(context);
  final l = AppLocalizations.of(context);
  if (!await ensureOcrReady(context) || !context.mounted) return;
  app.ocrQueue.enqueue(documentId, pageIds, hint: hint);
  showInfo(context, l.ocrQueued(pageIds.length));
}

String docKindLabel(AppLocalizations l, DocKind kind) => switch (kind) {
  DocKind.citizenId => l.docKindCitizenId,
  DocKind.passport => l.docKindPassport,
  DocKind.driverLicense => l.docKindDriverLicense,
  DocKind.invoice => l.docKindInvoice,
  DocKind.contract => l.docKindContract,
  DocKind.businessCard => l.docKindBusinessCard,
  DocKind.unknown => '',
};

/// Tên do app tự đặt lúc tạo (`<chế độ> HH:mm dd/MM/yyyy` hoặc `Tài liệu HH:mm dd/MM/yyyy`) - chỉ những tên này mới
/// được gợi ý đổi; tên người dùng tự gõ không bị làm phiền.
bool isDefaultDocumentTitle(String title) => RegExp(r'^.{0,40}\d{2}:\d{2} \d{2}/\d{2}/\d{4}$').hasMatch(title.trim());

/// Tên gợi ý từ [info]: `<loại> <chủ thể> <dd/MM/yyyy>` (bỏ phần không có); `null` khi không đủ thông tin.
String? suggestedTitle(AppLocalizations l, SmartInfo info) {
  final kind = docKindLabel(l, info.kind);
  final subject = info.subject?.trim();
  final date = switch (info.date?.split('-')) {
    [final y, final m, final d] => '$d/$m/$y',
    _ => null,
  };
  if ((subject == null || subject.isEmpty) && kind.isEmpty) return null;
  final title = [kind, ?subject, ?date].where((s) => s.isNotEmpty).join(' ');
  return title.characters.take(200).toString();
}

/// Danh thiếp → tệp `.vcf` tạm → bảng chia sẻ của hệ điều hành (người dùng chọn Danh bạ). Không xin quyền danh bạ.
Future<void> shareBusinessCard(BuildContext context, String text, {required String name}) async {
  final l = AppLocalizations.of(context);
  final vcard = AppScope.of(context).platform.ocr.businessCardVcard(text);
  if (vcard == null) {
    showInfo(context, l.vcardEmpty);
    return;
  }
  final safe = name.replaceAll(RegExp(r'[^\p{L}\p{N} _-]', unicode: true), '').trim();
  final fileName = '${safe.isEmpty ? 'contact' : safe}.vcf';
  // share_plus ghi tệp tạm trong thư mục cache riêng của app rồi trao quyền đọc cho app được chọn.
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(utf8.encode(vcard), mimeType: 'text/vcard', name: fileName)],
      fileNameOverrides: [fileName],
      title: name,
    ),
  );
}

/// Chia sẻ chữ trang qua bảng chia sẻ hệ thống (người dùng chủ động bấm).
Future<void> shareText(String text, {required String subject}) =>
    SharePlus.instance.share(ShareParams(text: text, subject: subject));
