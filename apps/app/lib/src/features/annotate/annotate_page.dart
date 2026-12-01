import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../data/annotations.dart';
import '../../data/library_repository.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/feedback.dart';
import '../library/page_thumbnail.dart';
import 'annotation_painter.dart';
import 'signatures_page.dart';

/// Công cụ của màn chú thích.
enum AnnotateTool { pen, highlighter, text, signature, select, eraser, redact }

/// Màu mực (ARGB) - bút đánh dấu dùng bản trong suốt của cùng màu.
const annotateColors = <int>[0xFF111111, 0xFF1565C0, 0xFFC62828, 0xFF2E7D32, 0xFFF9A825];
const _penWidths = [0.002, 0.004, 0.008];
const _highlightWidths = [0.015, 0.025, 0.04];
const _textSizes = [0.025, 0.035, 0.05];

/// Cạnh dài tối đa khi vẽ lớp để làm phẳng (bộ nhớ GPU di động); lõi Rust co về đúng cỡ trang.
const _maxFlattenSide = 4096;

/// Màn chú thích một trang: bút, đánh dấu, văn bản, chữ ký (lớp vector tách khỏi ảnh gốc), che thông tin xóa hẳn.
class AnnotatePage extends StatefulWidget {
  const AnnotatePage({super.key, required this.page, this.initialTool = AnnotateTool.pen});
  final PageInfo page;
  final AnnotateTool initialTool;

  @override
  State<AnnotatePage> createState() => _AnnotatePageState();
}

class _AnnotatePageState extends State<AnnotatePage> {
  late AnnotateTool _tool = widget.initialTool;
  var _items = <AnnotationItem>[];
  final _undo = <List<AnnotationItem>>[];
  final _redo = <List<AnnotationItem>>[];
  final _redacts = <Rect>[];
  final _images = SignatureImages();
  var _imagesRev = 0;
  var _color = annotateColors.first;
  var _thickness = 1;
  var _dirty = false;
  var _busy = false;
  var _loaded = false;
  Future<Uint8List>? _image;

  // Thao tác đang diễn ra.
  List<Offset>? _stroke;
  Offset? _dragFrom;
  Rect? _dragRect;
  int? _selected;

  LibraryRepository get _repo => AppScope.of(context).repository;
  double get _aspect => pageAspect(widget.page.width, widget.page.height);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _reloadImage();
      _repo.pageAnnotations(widget.page.id).then((json) {
        if (!mounted) return;
        setState(() => _items = [...AnnotationLayer.parse(json).items]);
        _ensureImages();
      }, onError: (Object e) => mounted ? showError(context, e) : null);
    }
  }

  @override
  void dispose() {
    _images.dispose();
    super.dispose();
  }

  void _reloadImage() => _image = _repo.pageThumbnail(widget.page.id, 1024);

  void _ensureImages() => _images.ensure(AnnotationLayer(_items), () {
    if (mounted) setState(() => _imagesRev++);
  });

  // ------------------------------------------------------------ lịch sử

  void _commit(List<AnnotationItem> next) {
    setState(() {
      _undo.add(_items);
      if (_undo.length > 100) _undo.removeAt(0);
      _redo.clear();
      _items = next;
      _dirty = true;
    });
    _ensureImages();
  }

  void _undoStep() {
    if (_undo.isEmpty) return;
    setState(() {
      _redo.add(_items);
      _items = _undo.removeLast();
      _selected = null;
      _dirty = true;
    });
  }

  void _redoStep() {
    if (_redo.isEmpty) return;
    setState(() {
      _undo.add(_items);
      _items = _redo.removeLast();
      _selected = null;
      _dirty = true;
    });
  }

  // ------------------------------------------------------------ cử chỉ (tọa độ chuẩn hóa 0..1)

  Offset _norm(Offset local, Size size) => Offset(local.dx / size.width, local.dy / size.height);

  int? _hit(Offset n) {
    for (var i = _items.length - 1; i >= 0; i--) {
      if (_items[i].bounds(aspect: _aspect).inflate(0.01).contains(n)) return i;
    }
    return null;
  }

  void _panStart(Offset n) {
    switch (_tool) {
      case AnnotateTool.pen || AnnotateTool.highlighter:
        setState(() => _stroke = [n]);
      case AnnotateTool.redact:
        setState(() {
          _dragFrom = n;
          _dragRect = Rect.fromPoints(n, n);
        });
      case AnnotateTool.select:
        final hit = _hit(n);
        setState(() {
          _selected = hit;
          _dragFrom = hit == null ? null : n;
        });
        if (hit != null) {
          _undo.add(_items);
          _redo.clear();
        }
      case AnnotateTool.eraser:
        _eraseAt(n);
      case AnnotateTool.text || AnnotateTool.signature:
        break;
    }
  }

  void _panUpdate(Offset n) {
    switch (_tool) {
      case AnnotateTool.pen || AnnotateTool.highlighter:
        final s = _stroke;
        if (s == null) return;
        // Bỏ điểm quá sát điểm trước (≈ 0,2% trang) ⇒ lớp gọn, nét vẫn mượt.
        if ((s.last - n).distance < 0.002) return;
        setState(() => s.add(n));
      case AnnotateTool.redact:
        final from = _dragFrom;
        if (from != null) setState(() => _dragRect = Rect.fromPoints(from, n));
      case AnnotateTool.select:
        final from = _dragFrom;
        final sel = _selected;
        if (from == null || sel == null) return;
        final d = n - from;
        setState(() {
          _items = [..._items]..[sel] = _items[sel].translated(d.dx, d.dy);
          _dragFrom = n;
          _dirty = true;
        });
      case AnnotateTool.eraser:
        _eraseAt(n);
      case AnnotateTool.text || AnnotateTool.signature:
        break;
    }
  }

  void _panEnd() {
    switch (_tool) {
      case AnnotateTool.pen || AnnotateTool.highlighter:
        final s = _stroke;
        _stroke = null;
        if (s == null || s.isEmpty) return;
        final hl = _tool == AnnotateTool.highlighter;
        _commit([
          ..._items,
          InkStroke(
            highlighter: hl,
            color: hl ? Color(_color).withAlpha(0x88) : Color(_color),
            width: (hl ? _highlightWidths : _penWidths)[_thickness],
            points: s.length == 1 ? [s.first, s.first] : s,
          ),
        ]);
      case AnnotateTool.redact:
        final r = _dragRect;
        setState(() {
          _dragRect = null;
          _dragFrom = null;
          final clipped = r?.intersect(const Rect.fromLTWH(0, 0, 1, 1));
          if (clipped != null && clipped.width > 0.005 && clipped.height > 0.005) _redacts.add(clipped);
        });
      case AnnotateTool.select:
        setState(() => _dragFrom = null);
      case _:
        break;
    }
  }

  void _eraseAt(Offset n) {
    final hit = _hit(n);
    if (hit != null) _commit([..._items]..removeAt(hit));
  }

  Future<void> _tap(Offset n) async {
    switch (_tool) {
      case AnnotateTool.text:
        final l = AppLocalizations.of(context);
        final text = await _askText(l.annotateTextPrompt);
        if (text == null || !mounted) return;
        _commit([
          ..._items,
          TextNote(color: Color(_color), position: n, size: _textSizes[_thickness], text: text),
        ]);
        setState(() {
          _tool = AnnotateTool.select;
          _selected = _items.length - 1;
        });
      case AnnotateTool.select:
        setState(() => _selected = _hit(n));
      case AnnotateTool.eraser:
        _eraseAt(n);
      case AnnotateTool.signature:
        await _insertSignature(at: n);
      case AnnotateTool.pen || AnnotateTool.highlighter:
        // Chạm một cái = một chấm.
        _panStart(n);
        _panEnd();
      case AnnotateTool.redact:
        break;
    }
  }

  Future<String?> _askText(String label, {String initial = ''}) {
    final ctrl = TextEditingController(text: initial);
    final l = AppLocalizations.of(context);
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.toolText),
        content: SizedBox(
          width: 440,
          child: TextField(
            controller: ctrl,
            autofocus: true,
            maxLines: 4,
            minLines: 1,
            maxLength: 2000,
            decoration: InputDecoration(labelText: label),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(), child: Text(l.actionCancel)),
          FilledButton(
            onPressed: () {
              final t = ctrl.text.trim();
              Navigator.of(c).pop(t.isEmpty ? null : t);
            },
            child: Text(l.actionSave),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  Future<void> _insertSignature({Offset? at}) async {
    final png = await pickSignature(context);
    if (png == null || !mounted) return;
    final img = await SignatureImages.decode(png);
    if (img == null || !mounted) return;
    // Rộng 35% trang, giữ tỉ lệ ảnh chữ ký (cao chuẩn hóa theo cao trang).
    const w = 0.35;
    final h = w * _aspect * img.height / math.max(img.width, 1);
    img.dispose();
    final c = at ?? const Offset(0.5, 0.75);
    final rect = Rect.fromCenter(center: c, width: w, height: h);
    _commit([..._items, SignatureStamp(rect: rect, png: png)]);
    setState(() {
      _tool = AnnotateTool.select;
      _selected = _items.length - 1;
    });
  }

  void _resizeSelected(double factor) {
    final sel = _selected;
    if (sel == null) return;
    final it = _items[sel];
    final next = switch (it) {
      SignatureStamp() => it.scaled(factor),
      TextNote(:final size) => it.copyWith(size: (size * factor).clamp(0.01, 0.2)),
      _ => it,
    };
    _commit([..._items]..[sel] = next);
  }

  Future<void> _editSelectedText() async {
    final sel = _selected;
    if (sel == null) return;
    final it = _items[sel];
    if (it is! TextNote) return;
    final l = AppLocalizations.of(context);
    final text = await _askText(l.annotateTextPrompt, initial: it.text);
    if (text == null || !mounted) return;
    _commit([..._items]..[sel] = it.copyWith(text: text));
  }

  void _deleteSelected() {
    final sel = _selected;
    if (sel == null) return;
    _commit([..._items]..removeAt(sel));
    setState(() => _selected = null);
  }

  // ------------------------------------------------------------ lưu, làm phẳng, che

  Future<bool> _save({bool pop = true}) async {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    setState(() => _busy = true);
    try {
      final layer = AnnotationLayer(_items);
      await _repo.setPageAnnotations(widget.page.id, layer.isEmpty ? null : layer.toJsonString());
      app.changes.touchPage(widget.page.id);
      if (!mounted) return true;
      setState(() => _dirty = false);
      if (pop) {
        showInfo(context, l.annotateSaved);
        Navigator.of(context).pop(true);
      }
      return true;
    } on Object catch (e) {
      if (mounted) showError(context, e);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _flatten() async {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    if (_items.isEmpty) return;
    final ok = await confirmDanger(
      context,
      title: l.annotateFlattenTitle,
      body: l.annotateFlattenBody,
      action: l.annotateFlatten,
    );
    if (!ok || !mounted) return;
    if (_dirty && !await _save(pop: false)) return;
    setState(() => _busy = true);
    try {
      final (w, h) = _flattenSize(widget.page.width, widget.page.height);
      final png = await renderAnnotationsPng(AnnotationLayer(_items), _images, w, h);
      await _repo.flattenPage(widget.page.id, png);
      app.changes.touchPage(widget.page.id);
      if (!mounted) return;
      setState(() {
        _items = [];
        _undo.clear();
        _redo.clear();
        _selected = null;
        _dirty = false;
        _reloadImage();
      });
      showInfo(context, l.annotateFlattenDone);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyRedactions() async {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final n = _redacts.length;
    if (n == 0) return;
    final ok = await confirmDanger(
      context,
      title: l.redactConfirmTitle(n),
      body: l.redactConfirmBody,
      action: l.redactConfirmAction,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final done = await _repo.redactPage(widget.page.id, [
        for (final r in _redacts) ...[r.left, r.top, r.width, r.height],
      ]);
      app.changes.touchPage(widget.page.id);
      if (!mounted) return;
      setState(() {
        _redacts.clear();
        _reloadImage();
      });
      showInfo(context, l.redactDone(done));
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmLeave() async {
    final l = AppLocalizations.of(context);
    final nav = Navigator.of(context);
    final ok = await confirmDanger(
      context,
      title: l.annotateDiscardTitle,
      body: l.annotateDiscardBody,
      action: l.annotateDiscard,
    );
    if (ok && mounted) {
      setState(() {
        _dirty = false;
        _redacts.clear();
      });
      nav.pop(false);
    }
  }

  // ------------------------------------------------------------ giao diện

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final pending = _dirty || _redacts.isNotEmpty;
    return PopScope(
      canPop: !pending,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.annotateTitle(widget.page.position + 1)),
          actions: [
            IconButton(
              tooltip: l.actionUndo,
              icon: const Icon(Icons.undo),
              onPressed: _undo.isEmpty || _busy ? null : _undoStep,
            ),
            IconButton(
              tooltip: l.annotateRedo,
              icon: const Icon(Icons.redo),
              onPressed: _redo.isEmpty || _busy ? null : _redoStep,
            ),
            PopupMenuButton<String>(
              enabled: !_busy,
              onSelected: (_) => _flatten(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'flatten',
                  enabled: _items.isNotEmpty,
                  child: Text(l.annotateFlatten),
                ),
              ],
            ),
            IconButton(
              tooltip: l.actionSave,
              icon: const Icon(Icons.check),
              onPressed: _busy || !_dirty ? null : _save,
            ),
          ],
        ),
        body: Column(
          children: [
            if (_busy) const LinearProgressIndicator(minHeight: 2),
            Expanded(child: _canvas(p)),
            _contextBar(l, p),
            _toolbar(l, p),
          ],
        ),
      ),
    );
  }

  Widget _canvas(TsPalette p) => ColoredBox(
    color: p.bgSubtle,
    child: LayoutBuilder(
      builder: (context, box) {
        final maxW = box.maxWidth - 2 * TsSpace.s4;
        final maxH = box.maxHeight - 2 * TsSpace.s4;
        var w = maxW;
        var h = w / _aspect;
        if (h > maxH) {
          h = maxH;
          w = h * _aspect;
        }
        final size = Size(math.max(w, 1), math.max(h, 1));
        final preview = _stroke == null
            ? null
            : InkStroke(
                highlighter: _tool == AnnotateTool.highlighter,
                color: _tool == AnnotateTool.highlighter ? Color(_color).withAlpha(0x88) : Color(_color),
                width: (_tool == AnnotateTool.highlighter ? _highlightWidths : _penWidths)[_thickness],
                points: _stroke!.length == 1 ? [_stroke!.first, _stroke!.first] : List.of(_stroke!),
              );
        final layer = AnnotationLayer([..._items, ?preview]);
        return Center(
          child: SizedBox.fromSize(
            size: size,
            child: GestureDetector(
              key: const ValueKey('annotate-canvas'),
              behavior: HitTestBehavior.opaque,
              onPanStart: _busy ? null : (d) => _panStart(_norm(d.localPosition, size)),
              onPanUpdate: _busy ? null : (d) => _panUpdate(_norm(d.localPosition, size)),
              onPanEnd: _busy ? null : (_) => _panEnd(),
              onTapUp: _busy ? null : (d) => _tap(_norm(d.localPosition, size)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: p.border)),
                    child: FutureBuilder<Uint8List>(
                      future: _image,
                      builder: (_, snap) => snap.hasData
                          ? Image.memory(snap.data!, fit: BoxFit.fill, gaplessPlayback: true)
                          : const SizedBox.shrink(),
                    ),
                  ),
                  CustomPaint(painter: AnnotationPainter(layer, _images, revision: _imagesRev)),
                  CustomPaint(
                    painter: _OverlayPainter(
                      redacts: [..._redacts, ?_dragRect],
                      selection: _selected != null && _selected! < _items.length
                          ? _items[_selected!].bounds(aspect: _aspect)
                          : null,
                      danger: p.danger,
                      focus: p.focusRing,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  /// Thanh theo ngữ cảnh: màu + độ dày (vẽ), đối tượng đang chọn, hoặc nút áp dụng che.
  Widget _contextBar(AppLocalizations l, TsPalette p) {
    Widget bar(List<Widget> children) => Material(
      color: p.bgSurface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TsSpace.s3, vertical: TsSpace.s2),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: children),
        ),
      ),
    );
    final colorNames = [l.colorBlack, l.colorBlue, l.colorRed, l.colorGreen, l.colorYellow];
    switch (_tool) {
      case AnnotateTool.pen || AnnotateTool.highlighter || AnnotateTool.text:
        return bar([
          for (var i = 0; i < annotateColors.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: TsSpace.s2),
              child: Semantics(
                selected: _color == annotateColors[i],
                button: true,
                label: l.annotateColor(colorNames[i]),
                child: Tooltip(
                  message: l.annotateColor(colorNames[i]),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _color = annotateColors[i]),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(annotateColors[i]),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _color == annotateColors[i] ? p.focusRing : p.border,
                          width: _color == annotateColors[i] ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(width: TsSpace.s2),
          Text(l.annotateThickness, style: TextStyle(color: p.textSecondary)),
          const SizedBox(width: TsSpace.s2),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (var i = 0; i < 3; i++)
                ButtonSegment(
                  value: i,
                  label: Container(
                    width: 6.0 + i * 6,
                    height: 6.0 + i * 6,
                    decoration: BoxDecoration(color: p.textPrimary, shape: BoxShape.circle),
                  ),
                ),
            ],
            selected: {_thickness},
            onSelectionChanged: (s) => setState(() => _thickness = s.first),
          ),
        ]);
      case AnnotateTool.select:
        final sel = _selected;
        if (sel == null || sel >= _items.length) {
          return bar([Text(l.annotateSelectHint, style: TextStyle(color: p.textSecondary))]);
        }
        final it = _items[sel];
        return bar([
          if (it is SignatureStamp || it is TextNote) ...[
            Text(l.annotateSize, style: TextStyle(color: p.textSecondary)),
            IconButton(
              tooltip: '−',
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: () => _resizeSelected(1 / 1.15),
            ),
            IconButton(
              tooltip: '+',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => _resizeSelected(1.15),
            ),
          ],
          if (it is TextNote)
            TextButton.icon(onPressed: _editSelectedText, icon: const Icon(Icons.edit_outlined), label: Text(l.toolText)),
          TextButton.icon(
            onPressed: _deleteSelected,
            style: TextButton.styleFrom(foregroundColor: p.danger),
            icon: const Icon(Icons.delete_outline),
            label: Text(l.annotateDeleteItem),
          ),
        ]);
      case AnnotateTool.redact:
        return bar([
          if (_redacts.isEmpty)
            Text(l.redactHint, style: TextStyle(color: p.textSecondary))
          else ...[
            FilledButton.icon(
              key: const ValueKey('redact-apply'),
              style: FilledButton.styleFrom(backgroundColor: p.danger, foregroundColor: p.onStatus),
              onPressed: _busy ? null : _applyRedactions,
              icon: const Icon(Icons.format_color_fill),
              label: Text(l.redactApply(_redacts.length)),
            ),
            const SizedBox(width: TsSpace.s2),
            TextButton(onPressed: () => setState(_redacts.clear), child: Text(l.redactClear)),
          ],
        ]);
      case AnnotateTool.signature || AnnotateTool.eraser:
        return const SizedBox.shrink();
    }
  }

  Widget _toolbar(AppLocalizations l, TsPalette p) {
    final tools = [
      (AnnotateTool.pen, Icons.edit, l.toolPen),
      (AnnotateTool.highlighter, Icons.border_color, l.toolHighlighter),
      (AnnotateTool.text, Icons.text_fields, l.toolText),
      (AnnotateTool.signature, Icons.draw_outlined, l.toolSignature),
      (AnnotateTool.select, Icons.pan_tool_alt_outlined, l.toolSelect),
      (AnnotateTool.eraser, Icons.cleaning_services_outlined, l.toolEraser),
      (AnnotateTool.redact, Icons.hide_source, l.toolRedact),
    ];
    return Material(
      color: p.bgSurface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: TsSpace.s1),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (tool, icon, label) in tools)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: TsSpace.s1),
                    child: _ToolButton(
                      icon: icon,
                      label: label,
                      selected: _tool == tool,
                      danger: tool == AnnotateTool.redact,
                      onTap: _busy
                          ? null
                          : () {
                              setState(() {
                                _tool = tool;
                                if (tool != AnnotateTool.select) _selected = null;
                              });
                              if (tool == AnnotateTool.signature) _insertSignature();
                            },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

(int, int) _flattenSize(int w, int h) {
  final side = math.max(w, h);
  if (side <= _maxFlattenSide) return (w, h);
  final s = _maxFlattenSide / side;
  return (math.max((w * s).round(), 1), math.max((h * s).round(), 1));
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final bool danger;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.onPrimary : (danger ? p.danger : p.textPrimary);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? (danger ? p.danger : p.primary) : Colors.transparent,
        borderRadius: BorderRadius.circular(TsSpace.s2),
        child: InkWell(
          borderRadius: BorderRadius.circular(TsSpace.s2),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: TsSpace.s2, vertical: TsSpace.s1),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: fg, size: 22),
                  const SizedBox(height: 2),
                  Text(label, style: TextStyle(color: fg, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Vùng che đang khoanh (đen mờ + viền đỏ) và khung đối tượng đang chọn.
class _OverlayPainter extends CustomPainter {
  _OverlayPainter({required this.redacts, required this.selection, required this.danger, required this.focus});
  final List<Rect> redacts;
  final Rect? selection;
  final Color danger;
  final Color focus;

  Rect _px(Rect n, Size s) => Rect.fromLTRB(n.left * s.width, n.top * s.height, n.right * s.width, n.bottom * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = const Color(0xCC000000);
    final border = Paint()
      ..color = danger
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final r in redacts) {
      final px = _px(r, size);
      canvas
        ..drawRect(px, fill)
        ..drawRect(px, border);
    }
    final sel = selection;
    if (sel != null) {
      canvas.drawRect(
        _px(sel, size).inflate(4),
        Paint()
          ..color = focus
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.redacts.length != redacts.length ||
      old.selection != selection ||
      (redacts.isNotEmpty && old.redacts.last != redacts.last);
}
