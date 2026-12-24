import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../data/library_repository.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/feedback.dart';
import '../library/import_images.dart';

/// Mực cho chữ ký vẽ tay / tách từ ảnh: xanh dương đậm (như bút bi) - phân biệt bản ký với bản in đen.
const signatureInk = 0xFF0D2A8A;

/// Quản lý chữ ký lưu sẵn: vẽ, từ ảnh, đổi tên, xóa.
class SignaturesPage extends StatefulWidget {
  const SignaturesPage({super.key});

  @override
  State<SignaturesPage> createState() => _SignaturesPageState();
}

class _SignaturesPageState extends State<SignaturesPage> {
  Future<List<SavedSignature>>? _list;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _list ??= AppScope.of(context).repository.listSignatures();
  }

  void _reload() => setState(() => _list = AppScope.of(context).repository.listSignatures());

  Future<void> _create({required bool fromPhoto}) async {
    final id = await createSignature(context, fromPhoto: fromPhoto);
    if (id != null && mounted) _reload();
  }

  Future<void> _rename(SavedSignature s) async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final name = await askName(context, title: l.actionRename, label: l.signatureName, initial: s.name);
    if (name == null || !mounted) return;
    try {
      await repo.renameSignature(s.id, name);
      _reload();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete(SavedSignature s) async {
    final l = AppLocalizations.of(context);
    final repo = AppScope.of(context).repository;
    final ok = await confirmDanger(context, title: l.signatureDeleteTitle(s.name), body: l.signatureDeleteBody);
    if (!ok || !mounted) return;
    try {
      await repo.deleteSignature(s.id);
      _reload();
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(l.signaturesTitle)),
      floatingActionButton: _AddMenu(onPick: (photo) => _create(fromPhoto: photo)),
      body: FutureBuilder<List<SavedSignature>>(
        future: _list,
        builder: (context, snap) {
          final items = snap.data;
          if (items == null) {
            return snap.hasError
                ? Center(child: Text('${snap.error}'))
                : const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return EmptyState(icon: Icons.draw_outlined, title: l.signaturesEmpty, body: l.signaturesEmptyBody);
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.all(TsSpace.s4),
                child: Text(l.signaturesBody, style: TextStyle(color: p.textSecondary)),
              ),
              for (final s in items)
                ListTile(
                  leading: SizedBox(width: 96, height: 48, child: SignatureThumb(id: s.id)),
                  title: Text(s.name),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) => v == 'rename' ? _rename(s) : _delete(s),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'rename', child: Text(l.actionRename)),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(l.actionDelete, style: TextStyle(color: p.danger)),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AddMenu extends StatelessWidget {
  const _AddMenu({required this.onPick});
  final void Function(bool fromPhoto) onPick;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.gesture),
          onPressed: () => onPick(false),
          child: Text(l.signatureDraw),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.photo_outlined),
          onPressed: () => onPick(true),
          child: Text(l.signatureFromPhoto),
        ),
      ],
      builder: (_, ctrl, _) => FloatingActionButton.extended(
        onPressed: () => ctrl.isOpen ? ctrl.close() : ctrl.open(),
        icon: const Icon(Icons.add),
        label: Text(l.toolSignature),
      ),
    );
  }
}

/// Ảnh chữ ký lưu sẵn (giải mã trong lõi Rust).
class SignatureThumb extends StatefulWidget {
  const SignatureThumb({super.key, required this.id});
  final String id;

  @override
  State<SignatureThumb> createState() => _SignatureThumbState();
}

class _SignatureThumbState extends State<SignatureThumb> {
  Future<Uint8List>? _png;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _png ??= AppScope.of(context).repository.signaturePng(widget.id);
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: context.palette.border),
      borderRadius: BorderRadius.circular(TsSpace.s1),
    ),
    child: FutureBuilder<Uint8List>(
      future: _png,
      builder: (_, snap) => snap.hasData
          ? Padding(
              padding: const EdgeInsets.all(TsSpace.s1),
              child: Image.memory(snap.data!, fit: BoxFit.contain),
            )
          : const SizedBox.shrink(),
    ),
  );
}

/// Tạo chữ ký mới (vẽ hoặc từ ảnh), hỏi tên rồi lưu vào kho. Trả id hoặc `null` khi hủy.
Future<String?> createSignature(BuildContext context, {required bool fromPhoto}) async {
  final l = AppLocalizations.of(context);
  final repo = AppScope.of(context).repository;
  Uint8List? png;
  try {
    if (fromPhoto) {
      final picked = await pickImages();
      if (picked.isEmpty || !context.mounted) return null;
      png = await repo.signatureFromPhoto(picked.first, ink: signatureInk);
      if (!context.mounted) return null;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.signatureFromPhoto),
          content: Container(
            color: Colors.white,
            constraints: const BoxConstraints(maxHeight: 240, maxWidth: 440),
            child: Image.memory(png!, fit: BoxFit.contain),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text(l.actionCancel)),
            FilledButton(onPressed: () => Navigator.of(c).pop(true), child: Text(l.actionSave)),
          ],
        ),
      );
      if (ok != true) return null;
    } else {
      png = await drawSignature(context);
    }
    if (png == null || !context.mounted) return null;
    final name = await askName(
      context,
      title: l.signatureName,
      label: l.signatureName,
      initial: l.signatureDefaultName,
    );
    if (name == null || !context.mounted) return null;
    final id = await repo.addSignature(name, png);
    if (context.mounted) showInfo(context, l.signatureSaved);
    return id;
  } on Object catch (e) {
    if (context.mounted) showError(context, e);
    return null;
  }
}

/// Bảng chọn chữ ký để chèn: chữ ký lưu sẵn + tạo mới. Trả PNG.
Future<Uint8List?> pickSignature(BuildContext context) {
  final l = AppLocalizations.of(context);
  final repo = AppScope.of(context).repository;
  return showModalBottomSheet<Uint8List>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setSheet) => FutureBuilder<List<SavedSignature>>(
        future: repo.listSignatures(),
        builder: (sheet, snap) {
          final items = snap.data ?? const <SavedSignature>[];
          Future<void> create(bool photo) async {
            final id = await createSignature(sheet, fromPhoto: photo);
            if (id == null || !sheet.mounted) return;
            final png = await repo.signaturePng(id);
            if (sheet.mounted) Navigator.of(sheet).pop(png);
          }

          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.7),
              child: ListView(
                shrinkWrap: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: TsSpace.s4),
                    child: Text(l.signaturePick, style: Theme.of(sheet).textTheme.titleMedium),
                  ),
                  for (final s in items)
                    ListTile(
                      leading: SizedBox(width: 96, height: 48, child: SignatureThumb(id: s.id)),
                      title: Text(s.name),
                      onTap: () async {
                        final png = await repo.signaturePng(s.id);
                        if (sheet.mounted) Navigator.of(sheet).pop(png);
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.gesture),
                    title: Text(l.signatureDraw),
                    onTap: () => create(false),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_outlined),
                    title: Text(l.signatureFromPhoto),
                    onTap: () => create(true),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// Khung ký tay toàn màn hình. Trả PNG nền trong suốt (vẽ ở 3× để nét mịn khi chèn lớn), `null` khi hủy/trống.
Future<Uint8List?> drawSignature(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<Uint8List>(fullscreenDialog: true, builder: (_) => const SignaturePad()));

/// Khung ký tay.
class SignaturePad extends StatefulWidget {
  const SignaturePad({super.key});

  @override
  State<SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<SignaturePad> {
  final _strokes = <List<Offset>>[];
  Size _size = Size.zero;

  Future<void> _done() async {
    if (_strokes.isEmpty || _size.isEmpty) return;
    const scale = 3.0;
    final w = (_size.width * scale).round();
    final h = (_size.height * scale).round();
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)..scale(scale);
    _paintStrokes(canvas, _strokes, const Color(signatureInk));
    final pic = rec.endRecording();
    final img = await pic.toImage(w, h);
    pic.dispose();
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    if (data != null && mounted) Navigator.of(context).pop(data.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.signatureDraw),
        actions: [
          TextButton(
            onPressed: _strokes.isEmpty ? null : () => setState(_strokes.clear),
            child: Text(l.signatureClear),
          ),
          IconButton(tooltip: l.actionSave, icon: const Icon(Icons.check), onPressed: _strokes.isEmpty ? null : _done),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(TsSpace.s4),
        child: Column(
          children: [
            Text(l.signaturePadHint, style: TextStyle(color: p.textSecondary)),
            const SizedBox(height: TsSpace.s3),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 2.5,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      _size = box.biggest;
                      return GestureDetector(
                        key: const ValueKey('signature-pad'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
                        onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: p.borderStrong),
                            borderRadius: BorderRadius.circular(TsSpace.s2),
                          ),
                          child: CustomPaint(painter: _PadPainter(_strokes, _strokes.fold(0, (n, s) => n + s.length))),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _paintStrokes(Canvas canvas, List<List<Offset>> strokes, Color ink) {
  final paint = Paint()
    ..color = ink
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  for (final s in strokes) {
    if (s.length == 1) {
      canvas.drawCircle(s.first, 1.5, paint..style = PaintingStyle.fill);
      paint.style = PaintingStyle.stroke;
      continue;
    }
    final path = Path()..moveTo(s.first.dx, s.first.dy);
    for (var i = 1; i < s.length; i++) {
      // Đường cong qua trung điểm ⇒ nét mềm như bút thật.
      final mid = Offset((s[i - 1].dx + s[i].dx) / 2, (s[i - 1].dy + s[i].dy) / 2);
      path.quadraticBezierTo(s[i - 1].dx, s[i - 1].dy, mid.dx, mid.dy);
    }
    path.lineTo(s.last.dx, s.last.dy);
    canvas.drawPath(path, paint);
  }
}

class _PadPainter extends CustomPainter {
  _PadPainter(this.strokes, this.points);
  final List<List<Offset>> strokes;
  final int points;

  @override
  void paint(Canvas canvas, Size size) {
    // Đường ký.
    final base = size.height * 0.75;
    canvas.drawLine(
      Offset(size.width * 0.08, base),
      Offset(size.width * 0.92, base),
      Paint()
        ..color = const Color(0xFFBDBDBD)
        ..strokeWidth = 1,
    );
    _paintStrokes(canvas, strokes, const Color(signatureInk));
  }

  @override
  bool shouldRepaint(_PadPainter old) => old.points != points || old.strokes.length != strokes.length;
}
