import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../services/url_opener.dart';
import '../theme/app_theme.dart';
import 'feedback.dart';

/// MỌI lối ra ngoài app đi qua đây (`PRODUCT_POLICY.md` 3.9): kiểm danh sách trắng TRƯỚC (trượt ⇒ không modal, chỉ log
/// scheme + host), rồi modal xác nhận (focus mặc định "Huỷ"; Esc/quay lại/chạm ngoài = Huỷ), rồi mở đúng chuỗi đã tuần tự hoá lại.
/// [dich] là danh từ đích ("trang sản phẩm"...). Trả `true` khi hệ điều hành đã mở.
Future<bool> confirmAndOpenExternal(BuildContext context, UrlOpener urls, String rawUrl, {required String dich}) async {
  final uri = allowedExternalUri(rawUrl);
  if (uri == null) {
    final head = '${Uri.tryParse(rawUrl)?.scheme}://${Uri.tryParse(rawUrl)?.host}';
    debugPrint('Từ chối mở URL ngoài danh sách trắng: ${head.length > 100 ? head.substring(0, 100) : head}');
    return false;
  }
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _OpenExternalDialog(uri: uri, dich: dich),
  );
  if (ok != true) return false;
  final opened = await urls.open(uri.toString());
  if (!opened && context.mounted) showWarning(context, AppLocalizations.of(context).externalOpenFailed);
  return opened;
}

class _OpenExternalDialog extends StatelessWidget {
  const _OpenExternalDialog({required this.uri, required this.dich});
  final Uri uri;
  final String dich;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final store = uri.scheme == 'market';
    final title = l.externalTitle(dich, uri.host);
    final url = uri.toString();
    final mono = Theme.of(context).textTheme.bodyMedium?.copyWith(fontFamily: 'monospace');
    final hostAt = url.indexOf(uri.host);
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: AlertDialog(
        key: const ValueKey('external-dialog'),
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(store ? l.externalBodyStore(l.appTitle) : l.externalBodyBrowser(l.appTitle)),
              const SizedBox(height: TsSpace.s3),
              SelectableText.rich(
                key: const ValueKey('external-url'),
                TextSpan(
                  style: mono,
                  children: [
                    TextSpan(text: url.substring(0, hostAt)),
                    TextSpan(
                      text: uri.host,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: url.substring(hostAt + uri.host.length)),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('external-cancel'),
            autofocus: true,
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.externalCancel),
          ),
          FilledButton(
            key: const ValueKey('external-open'),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.externalOpen(dich)),
          ),
        ],
      ),
    );
  }
}
