import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../data/library_repository.dart';
import '../../data/ocr.dart';
import '../../services/ocr_queue.dart';
import '../../services/settings_store.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/feedback.dart';
import '../../utils/format.dart';
import '../annotate/annotate_page.dart';
import '../ocr/ocr_actions.dart';
import '../ocr/page_text_page.dart';
import 'import_images.dart';
import 'page_thumbnail.dart';

/// Chi tiết tài liệu: lưới trang, nhãn, đổi tên/chuyển thư mục/xóa, thêm trang từ ảnh.
class DocumentScreen extends StatefulWidget {
  const DocumentScreen({super.key, required this.documentId});
  final String documentId;

  @override
  State<DocumentScreen> createState() => _DocumentPageState();
}

class _DocumentPageState extends State<DocumentScreen> {
  Document? _doc;
  List<PageInfo> _pages = const [];
  List<TagDto> _tags = const [];
  Object? _error;
  LibraryChanges? _changes;
  StreamSubscription<OcrPageDone>? _ocrDone;
  StreamSubscription<Object>? _ocrFailures;

  /// Loại giấy tờ đoán từ chữ trang 1 (chip cạnh tiêu đề; danh thiếp ⇒ nút "Lưu vào danh bạ").
  SmartInfo _smart = SmartInfo.unknown;

  AppScope get _app => AppScope.of(context);

  /// Cài đặt giữ để xoá `currentDocumentId` lúc đóng (không đọc `context` trong `dispose`).
  SettingsStore? _settings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tài liệu đang mở ⇒ cập nhật một chạm lưu kèm `resume_route`, mở lại đúng tài liệu (APP_INTEGRITY.md 2.7.2).
    _settings ??= _app.settings..documentOpened(widget.documentId);
    final changes = _app.changes;
    if (!identical(changes, _changes)) {
      _changes?.removeListener(_reload);
      _changes = changes..addListener(_reload);
      _reload();
    }
    if (_ocrDone == null) {
      final queue = _app.ocrQueue;
      _ocrDone = queue.completed.where((e) => e.documentId == widget.documentId).listen(_onPageRecognized);
      _ocrFailures = queue.failures.listen((e) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) showError(context, e);
      });
    }
  }

  @override
  void dispose() {
    _settings?.documentClosed(widget.documentId);
    _changes?.removeListener(_reload);
    unawaited(_ocrDone?.cancel());
    unawaited(_ocrFailures?.cancel());
    super.dispose();
  }

  /// Trang 1 của tài liệu còn tên mặc định vừa có chữ ⇒ GỢI Ý tên (không tự đổi im lặng).
  void _onPageRecognized(OcrPageDone done) {
    final doc = _doc;
    if (!mounted || doc == null || _pages.isEmpty || _pages.first.id != done.pageId) return;
    final info = _app.platform.ocr.smartInfo(done.text, hint: done.hint);
    setState(() => _smart = info);
    if (!isDefaultDocumentTitle(doc.title)) return;
    final l = AppLocalizations.of(context);
    final title = suggestedTitle(l, info);
    if (title == null || title == doc.title) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          persist: MediaQuery.accessibleNavigationOf(context),
          content: Text(l.smartRenameSuggestion(title)),
          action: SnackBarAction(
            label: l.actionRename,
            onPressed: () => _run(() => _app.repository.renameDocument(widget.documentId, title)),
          ),
        ),
      );
  }

  /// Nhận dạng các trang chưa có chữ.
  Future<void> _recognizeDocument() async {
    final l = AppLocalizations.of(context);
    final ids = [
      for (final p in _pages)
        if (p.ocrText.isEmpty) p.id,
    ];
    if (ids.isEmpty) {
      showInfo(context, l.ocrAllDone);
      return;
    }
    await recognizePages(context, widget.documentId, ids);
  }

  void _openText(PageInfo page) {
    _app.ocrQueue.prioritize(page.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PageTextScreen(documentId: widget.documentId, pageId: page.id, pageNumber: page.position + 1),
      ),
    );
  }

  Future<void> _reload() async {
    final repo = _app.repository;
    try {
      final doc = await repo.document(widget.documentId);
      final pages = await repo.listPages(widget.documentId);
      final tags = await repo.documentTags(widget.documentId);
      if (!mounted) return;
      final firstText = pages.isEmpty ? '' : pages.first.ocrText;
      final hint = _app.ocrQueue.hintFor(widget.documentId);
      final smart = firstText.isEmpty ? SmartInfo.unknown : _app.platform.ocr.smartInfo(firstText, hint: hint);
      setState(() {
        _doc = doc;
        _pages = pages;
        _tags = tags;
        _smart = smart;
        _error = null;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      // Tài liệu bị xóa (ở màn này hoặc nơi khác) ⇒ đóng màn.
      if (e.kind == ApiErrorKind.notFound) {
        Navigator.of(context).maybePop();
        return;
      }
      setState(() => _error = e);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      _app.changes.bump();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _rename() async {
    final l = AppLocalizations.of(context);
    final title = await askName(context, title: l.actionRename, label: l.dialogDocumentTitle, initial: _doc!.title);
    if (title != null) await _run(() => _app.repository.renameDocument(widget.documentId, title));
  }

  Future<void> _move() async {
    final l = AppLocalizations.of(context);
    final folders = await _app.repository.listFolders();
    if (!mounted) return;
    final current = _doc!.folderId;
    final choice = await showDialog<(String?,)>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l.actionMove),
        children: [
          _choice(c, l.documentMoveRoot, Icons.inbox_outlined, current == null, (null,)),
          for (final f in folders) _choice(c, f.name, Icons.folder_outlined, current == f.id, (f.id,)),
        ],
      ),
    );
    if (choice != null && choice.$1 != current) {
      await _run(() => _app.repository.moveDocument(widget.documentId, choice.$1));
    }
  }

  Widget _choice(BuildContext c, String label, IconData icon, bool selected, (String?,) value) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    trailing: selected ? Icon(Icons.check, color: c.palette.primary) : null,
    onTap: () => Navigator.of(c).pop(value),
  );

  Future<void> _editTags() async {
    final l = AppLocalizations.of(context);
    final repo = _app.repository;
    final all = await repo.listTags();
    if (!mounted) return;
    final on = {for (final t in _tags) t.id};
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setLocal) => AlertDialog(
          title: Text(l.documentTagsTitle),
          content: SizedBox(
            width: 440,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final t in all)
                  CheckboxListTile(
                    value: on.contains(t.id),
                    title: Text(t.name),
                    onChanged: (v) async {
                      try {
                        await repo.setTag(widget.documentId, t.id, on: v ?? false);
                        setLocal(() => (v ?? false) ? on.add(t.id) : on.remove(t.id));
                        _app.changes.bump();
                      } on Object catch (e) {
                        if (mounted) showError(context, e);
                      }
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: Text(l.libraryNewTag),
                  onTap: () async {
                    final name = await askName(c, title: l.libraryNewTag, label: l.dialogTagName);
                    if (name == null) return;
                    try {
                      final id = await repo.createTag(name);
                      await repo.setTag(widget.documentId, id, on: true);
                      final fresh = await repo.listTags();
                      setLocal(() {
                        all
                          ..clear()
                          ..addAll(fresh);
                        on.add(id);
                      });
                      _app.changes.bump();
                    } on Object catch (e) {
                      if (mounted) showError(context, e);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.of(c).pop(), child: Text(l.actionClose))],
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final title = _doc!.title;
    final ok = await confirmDanger(
      context,
      title: l.confirmTrashDocumentTitle,
      body: l.confirmTrashDocumentBody(title, trashRetentionDays),
      action: l.actionMoveToTrash,
    );
    if (!ok || !mounted) return;
    final app = _app;
    final messenger = ScaffoldMessenger.of(context);
    // Flutter >= 3.47: SnackBar có nút mặc định `persist: true` (không tự ẩn, bám qua mọi màn). Chỉ giữ khi dùng trình đọc màn hình.
    final keepSnack = MediaQuery.accessibleNavigationOf(context);
    try {
      await app.repository.trashDocument(widget.documentId);
      if (mounted) Navigator.of(context).pop();
      app.changes.bump();
      final id = widget.documentId;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            persist: keepSnack,
            content: Text(l.trashMoved(title)),
            action: SnackBarAction(
              label: l.actionUndo,
              onPressed: () async {
                await app.repository.restoreDocument(id);
                app.changes.bump();
              },
            ),
          ),
        );
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  // ------------------------------------------------------------ thao tác trang (P7a)

  Future<void> _annotate(PageInfo page, AnnotateTool tool) => Navigator.of(context).push(
    MaterialPageRoute<bool>(
      builder: (_) => AnnotatePage(page: page, initialTool: tool),
    ),
  );

  Future<void> _rotate(PageInfo page, int quarterTurns) =>
      _run(() => _app.repository.rotatePage(page.id, quarterTurns));

  Future<void> _shift(PageInfo page, int delta) async {
    final ids = [for (final p in _pages) p.id];
    final i = ids.indexOf(page.id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= ids.length) return;
    ids
      ..removeAt(i)
      ..insert(j, page.id);
    await _run(() => _app.repository.reorderPages(widget.documentId, ids));
  }

  /// Hộp chọn một tài liệu khác (tối đa 200 tài liệu sửa gần nhất).
  Future<Document?> _pickOtherDocument() async {
    final l = AppLocalizations.of(context);
    final page = await _app.repository.listDocuments(const AllFolders(), limit: 200, offset: 0);
    final others = page.items.where((d) => d.id != widget.documentId).toList();
    if (!mounted) return null;
    if (others.isEmpty) {
      showWarning(context, l.documentNoOthers);
      return null;
    }
    return showDialog<Document>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l.documentPickTitle),
        children: [
          for (final d in others)
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(l.libraryPages(d.pageCount)),
              onTap: () => Navigator.of(c).pop(d),
            ),
        ],
      ),
    );
  }

  Future<void> _moveToDocument(PageInfo page) async {
    final l = AppLocalizations.of(context);
    final target = await _pickOtherDocument();
    if (target == null) return;
    await _run(() => _app.repository.movePages([page.id], target.id));
    if (mounted) showInfo(context, l.pageMovedTo(target.title));
  }

  Future<void> _splitFrom(PageInfo page) async {
    final l = AppLocalizations.of(context);
    final i = _pages.indexWhere((p) => p.id == page.id);
    if (i <= 0) return;
    final ids = [for (final p in _pages.skip(i)) p.id];
    final title = l.documentSplitTitle(_doc!.title);
    final repo = _app.repository;
    final folder = _doc!.folderId;
    await _run(() async {
      final id = await repo.createDocument(title.characters.take(200).toString(), folderId: folder);
      await repo.movePages(ids, id);
    });
    if (mounted) showInfo(context, l.documentSplitDone(ids.length, title));
  }

  Future<void> _mergeOther() async {
    final l = AppLocalizations.of(context);
    final source = await _pickOtherDocument();
    if (source == null) return;
    final repo = _app.repository;
    var count = 0;
    await _run(() async {
      final ids = [for (final p in await repo.listPages(source.id)) p.id];
      count = ids.length;
      if (ids.isNotEmpty) await repo.movePages(ids, widget.documentId);
      // Tài liệu nguồn đã rỗng ⇒ vào thùng rác (khôi phục được nhãn/tên nếu ghép nhầm).
      await repo.trashDocument(source.id);
    });
    if (mounted) showInfo(context, l.documentMerged(count, source.title));
  }

  Future<void> _deletePage(PageInfo page) async {
    final l = AppLocalizations.of(context);
    final ok = await confirmDanger(context, title: l.confirmDeletePageTitle, body: l.confirmDeletePageBody);
    if (ok) await _run(() => _app.repository.deletePage(page.id));
  }

  void _view(PageInfo page) {
    final l = AppLocalizations.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(l.documentPageLabel(page.position + 1)),
            actions: [
              IconButton(tooltip: l.pageText, icon: const Icon(Icons.notes_outlined), onPressed: () => _openText(page)),
              IconButton(
                tooltip: l.pageAnnotate,
                icon: const Icon(Icons.draw_outlined),
                onPressed: () {
                  Navigator.of(context).pop();
                  _annotate(page, AnnotateTool.pen);
                },
              ),
              IconButton(
                tooltip: l.actionDelete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final nav = Navigator.of(context);
                  await _deletePage(page);
                  if (!_pages.any((p) => p.id == page.id)) nav.pop();
                },
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: InteractiveViewer(
                  maxScale: 6,
                  child: Center(
                    child: PageThumbnail(
                      pageId: page.id,
                      maxSide: 1024,
                      fit: BoxFit.contain,
                      aspect: pageAspect(page.width, page.height),
                    ),
                  ),
                ),
              ),
              if (page.ocrText.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(TsSpace.s4),
                  child: _app.platform.ocr.supported
                      ? OutlinedButton.icon(
                          onPressed: () => recognizePages(context, widget.documentId, [page.id]).then((_) {
                            _app.ocrQueue.prioritize(page.id);
                          }),
                          icon: const Icon(Icons.document_scanner_outlined),
                          label: Text(l.ocrRecognizePage),
                        )
                      : Text(l.documentOcrPending, style: TextStyle(color: context.palette.textMuted)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pageMenu(PageInfo page, int index) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final last = index == _pages.length - 1;
    return PopupMenuButton<String>(
      tooltip: l.pageActions,
      icon: Icon(Icons.more_vert, size: 18, color: p.textSecondary),
      onSelected: (v) => switch (v) {
        'text' => _openText(page),
        'ocr' => recognizePages(context, widget.documentId, [page.id]),
        'annotate' => _annotate(page, AnnotateTool.pen),
        'redact' => _annotate(page, AnnotateTool.redact),
        'right' => _rotate(page, 1),
        'left' => _rotate(page, 3),
        'earlier' => _shift(page, -1),
        'later' => _shift(page, 1),
        'move' => _moveToDocument(page),
        'split' => _splitFrom(page),
        _ => _deletePage(page),
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'text', child: _menuRow(Icons.notes_outlined, l.pageText)),
        if (_app.platform.ocr.supported)
          PopupMenuItem(value: 'ocr', child: _menuRow(Icons.document_scanner_outlined, l.ocrRecognizePage)),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'annotate', child: _menuRow(Icons.draw_outlined, l.pageAnnotate)),
        PopupMenuItem(value: 'redact', child: _menuRow(Icons.hide_source, l.pageRedact)),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'right', child: _menuRow(Icons.rotate_right, l.pageRotateRight)),
        PopupMenuItem(value: 'left', child: _menuRow(Icons.rotate_left, l.pageRotateLeft)),
        PopupMenuItem(value: 'earlier', enabled: index > 0, child: _menuRow(Icons.arrow_back, l.pageMoveEarlier)),
        PopupMenuItem(value: 'later', enabled: !last, child: _menuRow(Icons.arrow_forward, l.pageMoveLater)),
        PopupMenuItem(value: 'move', child: _menuRow(Icons.drive_file_move_outline, l.pageMoveToDocument)),
        PopupMenuItem(value: 'split', enabled: index > 0, child: _menuRow(Icons.call_split, l.pageSplitFromHere)),
        PopupMenuItem(
          value: 'delete',
          child: _menuRow(Icons.delete_outline, l.actionDelete, color: p.danger),
        ),
      ],
    );
  }

  static Widget _menuRow(IconData icon, String label, {Color? color}) => Row(
    children: [
      Icon(icon, size: 20, color: color),
      const SizedBox(width: TsSpace.s3),
      Flexible(
        child: Text(label, style: TextStyle(color: color)),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final doc = _doc;
    if (doc == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _error == null
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(
                icon: Icons.error_outline,
                title: describeError(l, _error!),
                action: OutlinedButton(onPressed: _reload, child: Text(l.actionRetry)),
              ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(tooltip: l.documentTagsTitle, onPressed: _editTags, icon: const Icon(Icons.sell_outlined)),
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'rename' => _rename(),
              'move' => _move(),
              'merge' => _mergeOther(),
              'ocr' => _recognizeDocument(),
              _ => _delete(),
            },
            itemBuilder: (_) => [
              if (_app.platform.ocr.supported && _pages.isNotEmpty)
                PopupMenuItem(value: 'ocr', child: Text(l.ocrRecognizeDocument)),
              PopupMenuItem(value: 'rename', child: Text(l.actionRename)),
              PopupMenuItem(value: 'move', child: Text(l.actionMove)),
              PopupMenuItem(value: 'merge', child: Text(l.documentMergeInto)),
              PopupMenuItem(
                value: 'delete',
                child: Text(l.actionMoveToTrash, style: TextStyle(color: p.danger)),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => pickAndImportInto(context, widget.documentId),
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: Text(l.documentAddPages),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _OcrProgress(documentId: widget.documentId)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(TsSpace.s4, TsSpace.s2, TsSpace.s4, TsSpace.s2),
              child: Wrap(
                spacing: TsSpace.s2,
                runSpacing: TsSpace.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${l.libraryPages(doc.pageCount)} · ${l.libraryUpdated(formatDateTimeVN(fromMillis(doc.updatedMs)))}',
                    style: TextStyle(color: p.textSecondary, fontSize: TsFontSize.sm),
                  ),
                  if (_smart.kind != DocKind.unknown)
                    Chip(
                      avatar: const Icon(Icons.badge_outlined, size: 14),
                      label: Text(docKindLabel(l, _smart.kind)),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (_smart.kind == DocKind.businessCard && _pages.isNotEmpty)
                    ActionChip(
                      avatar: const Icon(Icons.contact_page_outlined, size: 16),
                      label: Text(l.saveToContacts),
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          shareBusinessCard(context, _pages.first.ocrText, name: _smart.subject ?? doc.title),
                    ),
                  for (final t in _tags)
                    Chip(
                      avatar: const Icon(Icons.sell_outlined, size: 14),
                      label: Text(t.name),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          ),
          if (_pages.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.add_photo_alternate_outlined,
                title: l.documentNoPages,
                action: FilledButton.icon(
                  onPressed: () => pickAndImportInto(context, widget.documentId),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(l.documentAddPages),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(TsSpace.s4, TsSpace.s2, TsSpace.s4, 96),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: TsSpace.s3,
                  crossAxisSpacing: TsSpace.s3,
                  childAspectRatio: 0.72,
                ),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _PageCard(
                  page: _pages[i],
                  label: l.documentPageLabel(i + 1),
                  onTap: () => _view(_pages[i]),
                  menu: _pageMenu(_pages[i], i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dải tiến độ nhận dạng chữ của tài liệu (ẩn khi không có trang nào trong hàng), có nút Hủy.
class _OcrProgress extends StatelessWidget {
  const _OcrProgress({required this.documentId});
  final String documentId;

  @override
  Widget build(BuildContext context) {
    final queue = AppScope.of(context).ocrQueue;
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: queue,
      builder: (context, _) {
        final remaining = queue.remainingFor(documentId);
        if (remaining == 0) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(TsSpace.s4, TsSpace.s2, TsSpace.s2, 0),
          child: Row(
            children: [
              const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: TsSpace.s3),
              Expanded(child: Text(l.ocrProgress(remaining))),
              TextButton(onPressed: () => queue.cancelDocument(documentId), child: Text(l.actionCancel)),
            ],
          ),
        );
      },
    );
  }
}

class _PageCard extends StatelessWidget {
  const _PageCard({required this.page, required this.label, required this.onTap, required this.menu});
  final PageInfo page;
  final String label;
  final VoidCallback onTap;
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Khóa theo kích thước ⇒ xoay xong ảnh thu nhỏ được tải lại.
              Expanded(
                child: PageThumbnail(
                  key: ValueKey(
                    '${page.id}:${page.width}x${page.height}:${AppScope.of(context).changes.pageRevision(page.id)}',
                  ),
                  pageId: page.id,
                  aspect: pageAspect(page.width, page.height),
                ),
              ),
              Divider(height: 1, color: p.border),
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: TsSpace.s3),
                      child: Text(label, style: const TextStyle(fontSize: TsFontSize.sm)),
                    ),
                  ),
                  menu,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
