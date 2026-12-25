import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../app_version.dart';
import '../../services/app_updater.dart';
import '../../services/update_gate.dart';
import '../../services/url_opener.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/external_link.dart';
import '../../ui/widgets/feedback.dart';
import '../settings/backup_flow.dart';

/// Phủ modal khoá cập nhật (`APP_INTEGRITY.md` mục 2.2) lên TOÀN BỘ Navigator gốc khi bản kê có chữ ký cho biết có bản
/// mới hơn. Phần bên dưới bị loại khỏi cây ngữ nghĩa + focus (bẫy focus), bấm nền không tới được (modal đục, toàn màn).
///
/// Đặt DƯỚI màn khoá app: app đang khoá PIN thì người dùng mở khoá trước - nút **Xuất dữ liệu** không được vượt PIN.
/// Chép từ tsutmylink (`features/update/update_lock.dart`), bỏ phần bộ cài Windows/Scoop và overlay thanh tác vụ (P10).
class UpdateGateLayer extends StatelessWidget {
  const UpdateGateLayer({
    super.key,
    required this.controller,
    required this.updater,
    required this.urls,
    required this.child,
  });

  final UpdateGateController controller;
  final AppUpdater updater;
  final UrlOpener urls;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final locked = controller.locked;
        return Stack(
          children: [
            ExcludeFocus(
              excluding: locked,
              child: ExcludeSemantics(
                excluding: locked,
                child: UpdateGateScope(controller: controller, child: child!),
              ),
            ),
            if (locked)
              Positioned.fill(
                // Navigator riêng: hộp thoại xuất dữ liệu (mật khẩu, chọn nơi lưu) mở được PHÍA TRÊN modal.
                child: ScaffoldMessenger(
                  child: HeroControllerScope.none(
                    child: Navigator(
                      onGenerateRoute: (_) => PageRouteBuilder<void>(
                        pageBuilder: (_, _, _) => UpdateLockModal(controller: controller, updater: updater, urls: urls),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: child,
    );
  }
}

/// Modal khoá: không đóng được (Quay lại/Esc vô hiệu), đúng hai nút, nội dung nguyên văn.
class UpdateLockModal extends StatefulWidget {
  const UpdateLockModal({super.key, required this.controller, required this.updater, required this.urls});

  /// Đọc trạng thái mới nhất (route của Navigator riêng chỉ dựng một lần).
  final UpdateGateController controller;
  final AppUpdater updater;
  final UrlOpener urls;

  @override
  State<UpdateLockModal> createState() => _UpdateLockModalState();
}

/// Bước của luồng cập nhật một chạm trong modal (`APP_INTEGRITY.md` mục 2.7).
enum _Step { idle, downloading, installing, failed }

class _UpdateLockModalState extends State<UpdateLockModal> {
  bool _busy = false;
  _Step _step = _Step.idle;
  int _received = 0;
  int _total = 0;
  String? _error;
  StreamSubscription<UpdateProgressEvent>? _sub;

  AppUpdater get _updater => widget.updater;

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  /// **Cập nhật ngay** - KHÔNG modal xác nhận (`PRODUCT_POLICY.md` 3.9 điểm 3): APK ⇒ tải + kiểm + cài (một xác nhận của
  /// Android); Play ⇒ In-App Updates; không cài tại chỗ được ⇒ mở trang tải (qua danh sách trắng).
  Future<void> _update() async {
    switch (_updater.route) {
      case UpdateRoute.apk:
        _download();
      case UpdateRoute.play:
        await _install(null);
      case UpdateRoute.manual:
        await _manual();
    }
  }

  void _download() {
    final latest = widget.controller.status.latest;
    if (latest == null || _step == _Step.downloading) return;
    setState(() {
      _step = _Step.downloading;
      _received = 0;
      _total = 0;
      _error = null;
    });
    _sub = _updater
        .download(latest)
        .listen(
          (e) {
            if (!mounted) return;
            setState(() {
              _received = e.received;
              _total = e.total;
            });
            final pkg = e.package;
            if (pkg != null) unawaited(_install(pkg));
          },
          onError: (Object e) {
            if (!mounted) return;
            final code = updateCodeOf(e);
            // Huỷ ⇒ về modal (vẫn khoá), không báo lỗi.
            setState(() {
              _step = code == UpdateCodes.cancelled ? _Step.idle : _Step.failed;
              _error = code;
            });
          },
          cancelOnError: true,
        );
  }

  Future<void> _install(UpdatePackage? pkg) async {
    setState(() => _step = _Step.installing);
    final settings = AppScope.maybeOf(context)?.settings;
    try {
      // `resume_route` TRƯỚC khi giao gói: hệ điều hành dừng app khi thay gói.
      await settings?.saveResumeTab();
      await _updater.install(pkg);
      // Android trả về ngay sau khi mở màn xác nhận; app bị dừng khi thay gói. Còn chạy ⇒ ở lại bước "đang cài".
    } on Object catch (e) {
      final code = updateCodeOf(e);
      // `busy`: lượt cài trước còn đang chép APK ⇒ không xoá, ở lại bước "đang cài" để mở lại màn xác nhận.
      if (code == UpdateCodes.busy) return;
      _updater.clean();
      if (mounted) {
        setState(() {
          // Người dùng từ chối ở màn xác nhận của hệ điều hành/cửa hàng ⇒ về modal, không báo lỗi.
          _step = code == UpdateCodes.cancelled ? _Step.idle : _Step.failed;
          _error = code;
        });
      }
    }
  }

  /// **Tải thủ công** (và kênh không cài tại chỗ được): trang Release/cửa hàng - chỉ URL trong danh sách trắng.
  Future<void> _manual() async {
    final l = AppLocalizations.of(context);
    final kq = await confirmAndOpenExternal(
      context,
      widget.urls,
      widget.controller.status.updateUrl,
      dich: l.externalDestRelease,
    );
    if (kq == KetQuaMo.loi && mounted) showWarning(context, l.updateOpenFailed);
  }

  String _errorText(AppLocalizations l) => switch (_error) {
    UpdateCodes.network => l.updateErrorNetwork,
    UpdateCodes.io => l.updateErrorIo,
    UpdateCodes.notNewer => l.updateErrorNotNewer,
    UpdateCodes.permission => l.updateErrorPermission,
    UpdateCodes.storePending => l.updateErrorStorePending,
    _ => l.updateErrorVerify,
  };

  String _size(int bytes) => '${NumberFormat('0.0', 'vi').format(bytes / (1024 * 1024))} MB';

  bool get _canExport => AppScope.maybeOf(context)?.repository.backup != null;

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await exportBackup(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _actions(BuildContext context, AppLocalizations l) {
    final export = OutlinedButton(
      key: const ValueKey('update-export'),
      onPressed: !_canExport || _busy ? null : _export,
      child: Text(l.updateExportData),
    );
    const gap = SizedBox(height: TsSpace.s2);
    switch (_step) {
      case _Step.idle:
        return [
          FilledButton(
            key: const ValueKey('update-now'),
            autofocus: true,
            onPressed: _update,
            child: Text(l.updateNow),
          ),
          gap,
          export,
        ];
      case _Step.downloading:
        final value = _total > 0 ? _received / _total : null;
        final percent = value == null ? 0 : (value * 100).floor();
        return [
          LinearProgressIndicator(key: const ValueKey('update-progress'), value: value),
          gap,
          Semantics(
            liveRegion: true,
            child: Text(l.updateDownloading(percent, _size(_received), _size(_total)), textAlign: TextAlign.center),
          ),
          const SizedBox(height: TsSpace.s4),
          OutlinedButton(
            key: const ValueKey('update-cancel'),
            autofocus: true,
            onPressed: _updater.cancel,
            child: Text(l.updateCancel),
          ),
        ];
      case _Step.installing:
        return [
          const LinearProgressIndicator(key: ValueKey('update-installing')),
          gap,
          Semantics(liveRegion: true, child: Text(l.updateInstalling, textAlign: TextAlign.center)),
          const SizedBox(height: TsSpace.s4),
          // Không bao giờ để modal khoá không có lối ra: màn xác nhận có thể không hiện hoặc đã bị bỏ qua.
          if (_updater.route == UpdateRoute.apk) ...[
            FilledButton(
              key: const ValueKey('update-reconfirm'),
              autofocus: true,
              onPressed: _updater.reconfirm,
              child: Text(l.updateReconfirm),
            ),
            gap,
          ],
          OutlinedButton(key: const ValueKey('update-manual'), onPressed: _manual, child: Text(l.updateManualDownload)),
          gap,
          export,
        ];
      case _Step.failed:
        return [
          Semantics(
            liveRegion: true,
            child: Text(
              _errorText(l),
              key: const ValueKey('update-error'),
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          const SizedBox(height: TsSpace.s4),
          FilledButton(
            key: const ValueKey('update-retry'),
            autofocus: true,
            onPressed: _update,
            child: Text(l.updateRetry),
          ),
          gap,
          TextButton(key: const ValueKey('update-manual'), onPressed: _manual, child: Text(l.updateManualDownload)),
          gap,
          export,
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = l.updateRequiredTitle;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => LockedModalFrame(
        key: const ValueKey('update-lock'),
        title: title,
        icon: Icon(Icons.system_update_alt, size: 48, color: context.palette.warning),
        body: l.updateRequiredBody(widget.controller.status.latest ?? '', appVersion),
        children: [..._actions(context, l)],
      ),
    );
  }
}

/// Khung chung của modal khoá (cập nhật, bản không chính thức): không đóng được (Quay lại/Esc vô hiệu), toàn màn hình,
/// bẫy focus, có tên route cho trình đọc màn hình.
class LockedModalFrame extends StatelessWidget {
  const LockedModalFrame({
    super.key,
    required this.title,
    required this.icon,
    required this.body,
    required this.children,
  });

  final String title;
  final Widget icon;
  final String body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Shortcuts(
        shortcuts: const {SingleActivator(LogicalKeyboardKey.escape): DoNothingAndStopPropagationIntent()},
        child: FocusScope(
          autofocus: true,
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(TsSpace.s6),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Semantics(
                      scopesRoute: true,
                      namesRoute: true,
                      explicitChildNodes: true,
                      label: title,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          icon,
                          const SizedBox(height: TsSpace.s4),
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          const SizedBox(height: TsSpace.s3),
                          Text(body, textAlign: TextAlign.center),
                          const SizedBox(height: TsSpace.s6),
                          ...children,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Đưa quyết định cổng xuống cây (huy hiệu ở khung chính, mục Cài đặt) - dùng chung lượt kiểm, không thêm lượt mạng.
class UpdateGateScope extends InheritedNotifier<UpdateGateController> {
  const UpdateGateScope({super.key, required UpdateGateController controller, required super.child})
    : super(notifier: controller);

  /// Bộ điều khiển cổng cho phần giữ thiết bị (camera) tự nhả khi khóa; không đăng ký dựng lại. Ngoài cổng ⇒ `null`.
  static UpdateGateController? controllerOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<UpdateGateScope>()?.notifier;

  /// Mức huy hiệu hiện tại; ngoài cổng (test màn lẻ) ⇒ `none`.
  static UpdateBadge badgeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UpdateGateScope>()?.notifier?.badge ?? UpdateBadge.none;
}

/// Nhãn trợ năng bắt buộc của huy hiệu (mục 2.6).
String updateBadgeLabel(AppLocalizations l, UpdateBadge badge) => switch (badge) {
  UpdateBadge.none => '',
  UpdateBadge.warning => l.updateBadgeWarning,
  UpdateBadge.critical => l.updateBadgeCritical,
};

/// Huy hiệu "bản cũ" trong app (mục 2.6): bộ PNG chung `templates/update-badge/`, bản `-hc` khi tương phản cao; nhãn
/// trợ năng + tooltip bắt buộc. `k` = 0 ⇒ không vẽ gì.
class UpdateBadgeIcon extends StatelessWidget {
  const UpdateBadgeIcon({super.key, required this.badge, this.size = 24});
  final UpdateBadge badge;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (badge == UpdateBadge.none) return const SizedBox.shrink();
    final label = updateBadgeLabel(AppLocalizations.of(context), badge);
    final hc = MediaQuery.highContrastOf(context) ? '-hc' : '';
    final px = size <= 24 ? 24 : 48;
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        image: true,
        child: Image.asset(
          'assets/update-badge/badge-update-${badge.name}$hc-$px.png',
          key: ValueKey('update-badge-${badge.name}'),
          width: size,
          height: size,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
