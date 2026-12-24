import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../services/ocr_queue.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/feedback.dart';
import 'ocr_actions.dart';

/// Ngăn "Chữ" của một trang: xem, sửa (lưu bằng `setPageText`), chép, chia sẻ, nhận dạng (lại).
class PageTextScreen extends StatefulWidget {
  const PageTextScreen({super.key, required this.documentId, required this.pageId, required this.pageNumber});

  final String documentId;
  final String pageId;
  final int pageNumber;

  @override
  State<PageTextScreen> createState() => _PageTextScreenState();
}

class _PageTextScreenState extends State<PageTextScreen> {
  final _controller = TextEditingController();
  String _saved = '';
  bool _loaded = false;
  Object? _error;
  StreamSubscription<OcrPageDone>? _doneSub;

  AppScope get _app => AppScope.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_doneSub == null) {
      _doneSub = _app.ocrQueue.completed.where((e) => e.pageId == widget.pageId).listen((e) {
        if (!mounted) return;
        setState(() {
          _saved = e.text;
          _controller.text = e.text;
        });
      });
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    unawaited(_doneSub?.cancel());
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final text = await _app.repository.pageText(widget.pageId);
      if (!mounted) return;
      setState(() {
        _saved = text;
        _controller.text = text;
        _loaded = true;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  bool get _dirty => _controller.text != _saved;

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final text = _controller.text;
    try {
      await _app.repository.setPageText(widget.pageId, text);
      _app.changes.touchPage(widget.pageId);
      if (!mounted) return;
      setState(() => _saved = text);
      showInfo(context, l.pageTextSaved);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _recognize() async {
    final l = AppLocalizations.of(context);
    if (_saved.isNotEmpty) {
      final ok = await confirmDanger(
        context,
        title: l.ocrRecognizeAgainTitle,
        body: l.ocrRecognizeAgainBody,
        action: l.ocrRecognizeAgain,
      );
      if (!ok || !mounted) return;
    }
    await recognizePages(context, widget.documentId, [widget.pageId]);
    if (mounted) _app.ocrQueue.prioritize(widget.pageId);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final queue = _app.ocrQueue;
    final supported = _app.platform.ocr.supported;
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, queue]),
      builder: (context, _) {
        final busy = queue.isQueued(widget.pageId);
        final text = _controller.text;
        return Scaffold(
          appBar: AppBar(
            title: Text(l.pageTextTitle(widget.pageNumber)),
            actions: [
              IconButton(
                tooltip: l.actionCopy,
                icon: const Icon(Icons.copy_outlined),
                onPressed: text.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) showInfo(context, l.pageTextCopied);
                      },
              ),
              IconButton(
                tooltip: l.actionShare,
                icon: const Icon(Icons.share_outlined),
                onPressed: text.isEmpty ? null : () => shareText(text, subject: l.pageTextTitle(widget.pageNumber)),
              ),
              TextButton(onPressed: _dirty ? _save : null, child: Text(l.actionSave)),
            ],
          ),
          body: switch ((_loaded, _error)) {
            (_, final Object error) => EmptyState(icon: Icons.error_outline, title: describeError(l, error)),
            (false, _) => const Center(child: CircularProgressIndicator()),
            _ => Column(
              children: [
                if (busy) const LinearProgressIndicator(),
                if (supported)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(TsSpace.s4, TsSpace.s2, TsSpace.s4, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : _recognize,
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: Text(_saved.isEmpty ? l.ocrRecognizePage : l.ocrRecognizeAgain),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(TsSpace.s4),
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        hintText: _saved.isEmpty ? l.pageTextEmpty : l.pageTextHint,
                        hintStyle: TextStyle(color: p.textMuted),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          },
        );
      },
    );
  }
}
