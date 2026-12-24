import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../services/device_guard.dart';
import '../../services/url_opener.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/external_link.dart';
import '../../ui/widgets/feedback.dart';
import '../settings/backup_flow.dart';
import 'update_lock.dart';

/// Trang tải bản chính thức (nút chính của modal - `APP_INTEGRITY.md` 2.3). Nằm trong danh sách trắng (`*.tsumind.com`).
const String officialDownloadUrl = 'https://scan.tsumind.com/';

/// Modal "Phiên bản không chính thức" (`APP_INTEGRITY.md` 2.3): gói đang chạy ký bằng chứng thư khác vân tay ghim lúc dựng
/// (Android) ⇒ phủ toàn bộ app, không đóng được, đúng hai nút. Chỉ hiện khi kiểm trả `false`; `null` (không kiểm được) không
/// bao giờ khoá. Đặt DƯỚI màn khoá app như modal cập nhật: **Xuất dữ liệu** không vượt PIN.
class UnofficialGate extends StatefulWidget {
  const UnofficialGate({super.key, required this.guard, required this.urls, required this.child});
  final DeviceGuard guard;
  final UrlOpener urls;
  final Widget child;

  @override
  State<UnofficialGate> createState() => _UnofficialGateState();
}

class _UnofficialGateState extends State<UnofficialGate> {
  bool _unofficial = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      widget.guard.official().then((ok) {
        if (ok == false && mounted) setState(() => _unofficial = true);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ExcludeFocus(
          excluding: _unofficial,
          child: ExcludeSemantics(excluding: _unofficial, child: widget.child),
        ),
        if (_unofficial)
          Positioned.fill(
            child: ScaffoldMessenger(
              child: HeroControllerScope.none(
                child: Navigator(
                  onGenerateRoute: (_) =>
                      PageRouteBuilder<void>(pageBuilder: (_, _, _) => UnofficialModal(urls: widget.urls)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class UnofficialModal extends StatefulWidget {
  const UnofficialModal({super.key, required this.urls});
  final UrlOpener urls;

  @override
  State<UnofficialModal> createState() => _UnofficialModalState();
}

class _UnofficialModalState extends State<UnofficialModal> {
  bool _busy = false;

  Future<void> _download() async {
    final l = AppLocalizations.of(context);
    final kq = await confirmAndOpenExternal(context, widget.urls, officialDownloadUrl, dich: l.externalDestSite);
    if (kq == KetQuaMo.loi && mounted) showWarning(context, l.unofficialOpenFailed);
  }

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await exportBackup(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final canExport = AppScope.maybeOf(context)?.repository.backup != null;
    return LockedModalFrame(
      key: const ValueKey('unofficial-lock'),
      title: l.unofficialTitle,
      icon: Icon(Icons.gpp_bad_outlined, size: 48, color: Theme.of(context).colorScheme.error),
      body: l.unofficialBody,
      children: [
        FilledButton(
          key: const ValueKey('unofficial-download'),
          autofocus: true,
          onPressed: _download,
          child: Text(l.unofficialDownload),
        ),
        const SizedBox(height: TsSpace.s2),
        OutlinedButton(
          key: const ValueKey('unofficial-export'),
          onPressed: !canExport || _busy ? null : _export,
          child: Text(l.updateExportData),
        ),
      ],
    );
  }
}
