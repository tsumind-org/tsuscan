import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/annotations.dart';
import '../../ui/theme/app_theme.dart';
import '../annotate/annotation_painter.dart';

/// Ảnh thu nhỏ của một trang, giải mã trong lõi Rust (Dart chỉ nhận JPEG nhỏ). Khi biết tỉ lệ trang ([aspect]) thì vẽ
/// cả lớp chú thích (P7b) lên trên.
/// Tỉ lệ rộng/cao của trang; chưa biết kích thước (0) ⇒ khổ A4 đứng.
double pageAspect(int width, int height) => width > 0 && height > 0 ? width / height : 0.7071;

class PageThumbnail extends StatefulWidget {
  const PageThumbnail({super.key, required this.pageId, this.maxSide = 320, this.fit = BoxFit.cover, this.aspect});
  final String pageId;
  final int maxSide;
  final BoxFit fit;

  /// Rộng/cao của trang; `null` = không vẽ lớp chú thích.
  final double? aspect;

  @override
  State<PageThumbnail> createState() => _PageThumbnailState();
}

class _PageThumbnailState extends State<PageThumbnail> {
  Future<Uint8List>? _bytes;
  AnnotationLayer _layer = AnnotationLayer.empty;
  final _images = SignatureImages();
  var _imagesRev = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bytes == null) _load();
  }

  @override
  void didUpdateWidget(PageThumbnail old) {
    super.didUpdateWidget(old);
    if (old.pageId != widget.pageId || old.maxSide != widget.maxSide || old.aspect != widget.aspect) _load();
  }

  void _load() {
    final repo = AppScope.of(context).repository;
    _bytes = repo.pageThumbnail(widget.pageId, widget.maxSide);
    if (widget.aspect == null) return;
    repo.pageAnnotations(widget.pageId).then((json) {
      if (!mounted) return;
      final layer = AnnotationLayer.parse(json);
      setState(() => _layer = layer);
      _images.ensure(layer, () {
        if (mounted) setState(() => _imagesRev++);
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _images.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return _placeholder(p, snap.hasError ? Icons.broken_image_outlined : Icons.description_outlined);
        }
        final image = Image.memory(
          data,
          fit: _layer.isEmpty ? widget.fit : BoxFit.fill,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _placeholder(p, Icons.broken_image_outlined),
        );
        final aspect = widget.aspect;
        if (aspect == null || _layer.isEmpty) return image;
        // Khung đúng tỉ lệ trang, co giãn theo [fit] ⇒ lớp chú thích khớp ảnh ở mọi kiểu hiển thị.
        return ClipRect(
          child: FittedBox(
            fit: widget.fit,
            child: SizedBox(
              width: 1000 * aspect,
              height: 1000,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  CustomPaint(painter: AnnotationPainter(_layer, _images, revision: _imagesRev)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _placeholder(TsPalette p, IconData icon) => ColoredBox(
    color: p.bgSubtle,
    child: Center(child: Icon(icon, color: p.textMuted)),
  );
}
