// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../l10n/app_localizations.dart';
import 'app_scope.dart';
import 'bootstrap/platform.dart';
import 'data/library_repository.dart';
import 'features/lock/lock_screen.dart';
import 'features/shell/home_shell.dart';
import 'features/update/unofficial_gate.dart';
import 'features/update/update_lock.dart';
import 'services/app_lock.dart';
import 'services/ocr_queue.dart';
import 'services/settings_store.dart';
import 'services/update_gate.dart';
import 'ui/theme/app_theme.dart';
import 'ui/widgets/feedback.dart';

/// Gốc app: giao diện + ngôn ngữ theo cài đặt, mở kho, khóa app.
class TsuScanApp extends StatefulWidget {
  const TsuScanApp({super.key, required this.platform, required this.settings, this.lock, this.clock});
  final PlatformBindings platform;
  final SettingsStore settings;

  /// Cho test truyền bộ khóa có đồng hồ giả.
  final AppLockController? lock;

  /// Đồng hồ của lịch kiểm bản kê (test dùng đồng hồ giả để đo ngưỡng 30 phút ở nền).
  final DateTime Function()? clock;

  @override
  State<TsuScanApp> createState() => _TsuScanAppState();
}

class _TsuScanAppState extends State<TsuScanApp> {
  late final AppLockController _lock =
      widget.lock ??
            AppLockController(
              settings: widget.settings,
              storage: widget.platform.storage,
              crypto: widget.platform.pin,
              biometric: widget.platform.biometric,
            )
        ..attach();
  late final UpdateGateController _updates = UpdateGateController(
    widget.platform.updates,
    now: widget.clock ?? DateTime.now,
  )..attach();
  final _changes = LibraryChanges();
  OcrQueue? _ocrQueue;

  /// Hàng đợi OCR gắn với kho đang mở (kho mở lại ⇒ hàng mới).
  OcrQueue _ocrQueueFor(LibraryRepository repository) {
    final current = _ocrQueue;
    if (current != null && identical(current.repository, repository)) return current;
    current?.dispose();
    return _ocrQueue = OcrQueue(
      backend: widget.platform.ocr,
      repository: repository,
      onLibraryChanged: _changes.touchPage,
    );
  }

  late Future<LibraryOpenResult> _open = widget.platform.openLibrary();

  void _reopen(Future<LibraryOpenResult> Function() action) {
    final next = action();
    setState(() {
      _open = next;
    });
  }

  /// Cổng "bản không chính thức" + cổng phiên bản phủ Navigator gốc (dưới màn khoá app).
  Widget _gates(Widget navigator) => UnofficialGate(
    guard: widget.platform.guard,
    urls: widget.platform.urls,
    child: UpdateGateLayer(
      controller: _updates,
      updater: widget.platform.updater,
      urls: widget.platform.urls,
      child: navigator,
    ),
  );

  @override
  void dispose() {
    _lock.dispose();
    _updates.dispose();
    _ocrQueue?.dispose();
    _changes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) => MaterialApp(
        onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: widget.settings.theme.mode,
        // Chỉ tiếng Việt (ADR-0021 bộ quy ước): luôn `vi` kể cả khi hệ thống là `en`, lựa chọn cũ `en` đã lưu bị bỏ qua.
        locale: kAppLocale,
        supportedLocales: const [kAppLocale],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          // ignore: deprecated_member_use
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          // ignore: deprecated_member_use
          GlobalCupertinoLocalizations.delegate,
        ],
        localeResolutionCallback: (_, _) => kAppLocale,
        // AppScope + màn khóa đặt TRÊN Navigator gốc: route toàn màn hình (camera, duyệt trang) và hộp thoại cũng
        // thấy AppScope, và màn khóa che được cả chúng (trước P6 màn khóa nằm trong route `home` ⇒ hộp thoại đang mở
        // vẫn hiện đè lên màn khóa).
        builder: (context, navigator) => FutureBuilder<LibraryOpenResult>(
          future: _open,
          builder: (context, snap) => switch (snap.data) {
            LibraryReady(:final repository) => AppScope(
              platform: widget.platform,
              settings: widget.settings,
              lock: _lock,
              repository: repository,
              changes: _changes,
              ocrQueue: _ocrQueueFor(repository),
              child: _LockGate(lock: _lock, child: _gates(navigator!)),
            ),
            // Kho chưa mở / lỗi mở kho: cổng phiên bản vẫn chạy (bản cũ không được dùng tiếp), Xuất dữ liệu vô hiệu.
            _ => _gates(navigator!),
          },
        ),
        home: FutureBuilder<LibraryOpenResult>(
          future: _open,
          builder: (context, snap) => switch (snap.data) {
            null => const _Splash(),
            LibraryReady(:final repository) => _Ready(repository: repository),
            final LibraryKeyMissing _ => _StartupError(
              missingKey: true,
              onReset: () => _reopen(widget.platform.resetLibrary),
              onRetry: () => _reopen(widget.platform.openLibrary),
            ),
            LibraryFailed(:final error) => _StartupError(
              error: error,
              onRetry: () => _reopen(widget.platform.openLibrary),
            ),
          },
        ),
      ),
    );
  }
}

/// Ngôn ngữ duy nhất của app (ADR-0021 bộ quy ước, `PRODUCT_POLICY.md` mục 1.4).
const kAppLocale = Locale('vi');

class _Ready extends StatelessWidget {
  const _Ready({required this.repository});
  final LibraryRepository repository;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!repository.persistent) const _WebNotice(),
        const Expanded(child: HomeShell()),
      ],
    );
  }
}

/// Màn khóa phủ lên TOÀN BỘ Navigator (mọi route, hộp thoại); giữ nguyên trạng thái điều hướng khi mở khóa. Phần bị
/// che bị loại khỏi cây ngữ nghĩa để trình đọc màn hình không đọc nội dung tài liệu sau màn khóa.
class _LockGate extends StatelessWidget {
  const _LockGate({required this.lock, required this.child});
  final AppLockController lock;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: lock,
      builder: (context, child) => Stack(
        children: [
          ExcludeSemantics(excluding: lock.locked, child: child!),
          // Overlay riêng: ô nhập PIN cần Overlay (chọn chữ, con trỏ) mà ở đây nằm trên Navigator gốc.
          if (lock.locked)
            Positioned.fill(
              child: Overlay(
                initialEntries: [OverlayEntry(builder: (_) => LockScreen(controller: lock))],
              ),
            ),
        ],
      ),
      child: child,
    );
  }
}

class _WebNotice extends StatelessWidget {
  const _WebNotice();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.bgSubtle,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: TsSpace.s4, vertical: TsSpace.s2),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: p.info),
              const SizedBox(width: TsSpace.s2),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).startupWebNotice,
                  style: TextStyle(fontSize: TsFontSize.sm, color: p.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: TsSpace.s4),
            Text(l.startupOpening),
          ],
        ),
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({this.error, this.missingKey = false, this.onReset, required this.onRetry});
  final Object? error;
  final bool missingKey;
  final VoidCallback? onReset;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    return Scaffold(
      body: EmptyState(
        icon: missingKey ? Icons.key_off_outlined : Icons.error_outline,
        title: l.startupErrorTitle,
        body: missingKey ? l.startupKeyMissing : describeError(l, error ?? Object()),
        action: Wrap(
          spacing: TsSpace.s2,
          runSpacing: TsSpace.s2,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton(onPressed: onRetry, child: Text(l.actionRetry)),
            if (onReset != null)
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: p.danger, foregroundColor: p.onStatus),
                onPressed: () async {
                  final ok = await confirmDanger(
                    context,
                    title: l.startupResetLibrary,
                    body: l.startupResetConfirm,
                    action: l.startupResetLibrary,
                  );
                  if (ok) onReset!();
                },
                child: Text(l.startupResetLibrary),
              ),
          ],
        ),
      ),
    );
  }
}
