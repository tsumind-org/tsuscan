import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../data/ocr.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/feedback.dart';

/// Dung lượng dễ đọc (MB thập phân như cửa hàng ứng dụng).
String formatMegabytes(int bytes) => '${(bytes / 1000000).round()} MB';

/// Cài đặt › Nhận dạng chữ (OCR): trạng thái, dung lượng, Tải / Hủy / Xóa mô hình, giấy phép + nguồn từng mô hình.
class OcrModelsScreen extends StatefulWidget {
  const OcrModelsScreen({super.key});

  @override
  State<OcrModelsScreen> createState() => _OcrModelsScreenState();
}

class _OcrModelsScreenState extends State<OcrModelsScreen> {
  List<OcrModel>? _models;
  Object? _error;
  StreamSubscription<OcrDownloadProgress>? _download;
  double? _progress;

  OcrBackend get _backend => AppScope.of(context).platform.ocr;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_models == null && _error == null) unawaited(_load());
  }

  @override
  void dispose() {
    unawaited(_download?.cancel());
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final models = await _backend.models();
      if (mounted) setState(() => _models = models);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<OcrModel> get _required => [
    for (final m in _models ?? const <OcrModel>[])
      if (m.required) m,
  ];

  int get _requiredSize => _required.fold(0, (sum, m) => sum + m.sizeBytes);

  bool get _ready => _required.isNotEmpty && _required.every((m) => m.installed);

  void _start() {
    final l = AppLocalizations.of(context);
    setState(() => _progress = 0);
    _download = _backend.downloadRequired().listen(
      (p) => setState(() => _progress = p.fraction),
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _progress = null;
          _download = null;
        });
        showError(context, e);
      },
      onDone: () async {
        _download = null;
        await _load();
        if (!mounted) return;
        setState(() => _progress = null);
        showInfo(context, l.ocrDownloaded);
      },
      cancelOnError: true,
    );
  }

  Future<void> _cancel() async {
    await _download?.cancel();
    _download = null;
    if (mounted) setState(() => _progress = null);
  }

  Future<void> _remove() async {
    final l = AppLocalizations.of(context);
    final ok = await confirmDanger(
      context,
      title: l.ocrRemoveTitle,
      body: l.ocrRemoveBody(formatMegabytes(_requiredSize)),
      action: l.ocrRemove,
    );
    if (!ok || !mounted) return;
    try {
      AppScope.of(context).ocrQueue.cancelAll();
      await _backend.removeModels();
      await _load();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final models = _models;
    final downloading = _progress != null;
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsOcr)),
      body: switch ((models, _error)) {
        (_, final Object error) => EmptyState(
          icon: Icons.error_outline,
          title: describeError(l, error),
          action: OutlinedButton(
            onPressed: () {
              setState(() => _error = null);
              unawaited(_load());
            },
            child: Text(l.actionRetry),
          ),
        ),
        (null, _) => const Center(child: CircularProgressIndicator()),
        (final List<OcrModel> _, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(TsSpace.s4),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.shield_outlined, color: p.primary),
                    const SizedBox(width: TsSpace.s3),
                    Expanded(child: Text(l.ocrModelsIntro, style: t.bodyMedium)),
                  ],
                ),
                const SizedBox(height: TsSpace.s4),
                for (final m in _required)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      m.installed ? Icons.check_circle_outline : Icons.download_outlined,
                      color: m.installed ? p.success : p.textSecondary,
                    ),
                    title: Text(m.name),
                    subtitle: Text(
                      '${formatMegabytes(m.sizeBytes)} · '
                      '${m.installed ? l.ocrModelInstalled : l.ocrModelNotInstalled}\n'
                      '${l.ocrModelLicense(m.license, m.source)}',
                    ),
                    isThreeLine: true,
                  ),
                const Divider(),
                if (_ready)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.verified_outlined, color: p.success),
                    title: Text(l.settingsOcrReady),
                  )
                else ...[
                  Text(l.ocrModelsTotal(formatMegabytes(_requiredSize)), style: t.titleSmall),
                  const SizedBox(height: TsSpace.s3),
                  if (downloading) ...[
                    LinearProgressIndicator(value: _progress == 0 ? null : _progress),
                    const SizedBox(height: TsSpace.s2),
                    Text(l.ocrDownloading(((_progress ?? 0) * 100).floor()), style: t.bodySmall),
                  ],
                ],
                const SizedBox(height: TsSpace.s4),
                Wrap(
                  spacing: TsSpace.s3,
                  runSpacing: TsSpace.s2,
                  children: [
                    if (!_ready && !downloading)
                      FilledButton.icon(
                        onPressed: _start,
                        icon: const Icon(Icons.download_outlined),
                        label: Text(l.ocrDownload),
                      ),
                    if (downloading) OutlinedButton(onPressed: _cancel, child: Text(l.actionCancel)),
                    if (!downloading && _required.any((m) => m.installed))
                      TextButton.icon(
                        onPressed: _remove,
                        icon: Icon(Icons.delete_outline, color: p.danger),
                        label: Text(l.ocrRemove, style: TextStyle(color: p.danger)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      },
    );
  }
}
