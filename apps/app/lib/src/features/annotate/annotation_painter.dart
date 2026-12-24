import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../data/annotations.dart';

/// Ảnh chữ ký đã giải mã, theo đối tượng byte PNG (cùng một chữ ký chèn nhiều lần chỉ giải mã một lần).
final class SignatureImages {
  final _cache = <Uint8List, ui.Image>{};
  final _loading = <Uint8List>{};

  ui.Image? operator [](Uint8List png) => _cache[png];

  /// Giải mã các chữ ký chưa có trong bộ nhớ đệm; gọi [onReady] khi có ảnh mới.
  void ensure(AnnotationLayer layer, VoidCallback onReady) {
    for (final it in layer.items) {
      if (it is SignatureStamp && !_cache.containsKey(it.png) && _loading.add(it.png)) {
        decode(it.png).then((img) {
          _loading.remove(it.png);
          if (img != null) {
            _cache[it.png] = img;
            onReady();
          }
        });
      }
    }
  }

  static Future<ui.Image?> decode(Uint8List png) async {
    try {
      final codec = await ui.instantiateImageCodec(png);
      return (await codec.getNextFrame()).image;
    } on Object {
      return null;
    }
  }

  void dispose() {
    for (final img in _cache.values) {
      img.dispose();
    }
    _cache.clear();
  }
}

/// Vẽ lớp chú thích lên vùng [size] (đúng tỉ lệ trang). Dùng chung cho màn sửa, ảnh thu nhỏ và làm phẳng ⇒ thấy gì
/// được nấy (WYSIWYG).
void paintAnnotations(Canvas canvas, Size size, AnnotationLayer layer, SignatureImages images) {
  final short = math.min(size.width, size.height);
  Offset at(Offset n) => Offset(n.dx * size.width, n.dy * size.height);
  // Bút đánh dấu vẽ trước (dưới nét bút/chữ), màu trong suốt (alpha của nét) phủ thường. KHÔNG dùng BlendMode.multiply:
  // Impeller trên GPU Mali (Galaxy M32, 14/12/2026) vẽ nét rỗng, và bản làm phẳng vẽ lên nền trong suốt nên multiply cũng
  // không có tác dụng ⇒ màn sửa và ảnh đã lưu lệch nhau.
  for (final pass in [true, false]) {
    for (final it in layer.items) {
      switch (it) {
        case InkStroke(:final highlighter) when highlighter != pass:
          continue;
        case InkStroke(:final color, :final width, :final points):
          final paint = Paint()
            ..color = color
            ..strokeWidth = math.max(width * short, 0.5)
            ..strokeCap = pass ? StrokeCap.square : StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke
            ..isAntiAlias = true;
          if (points.length == 1) {
            canvas.drawPoints(ui.PointMode.points, [at(points.first)], paint);
          } else {
            final path = Path()..moveTo(at(points.first).dx, at(points.first).dy);
            for (final p in points.skip(1)) {
              final o = at(p);
              path.lineTo(o.dx, o.dy);
            }
            canvas.drawPath(path, paint);
          }
        case _ when pass:
          continue;
        case TextNote(:final color, :final position, :final size, :final quarterTurns, :final text):
          final tp = TextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(color: color, fontSize: math.max(size * short, 1), height: 1.2, fontFamily: 'Inter'),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          canvas
            ..save()
            ..translate(at(position).dx, at(position).dy)
            ..rotate(quarterTurns * math.pi / 2);
          // Xoay quanh góc trên-trái: dịch để khung chữ vẫn nằm phía dưới-phải của điểm neo.
          final shift = switch (quarterTurns % 4) {
            1 => Offset(0, -tp.height),
            2 => Offset(-tp.width, -tp.height),
            3 => Offset(-tp.width, 0),
            _ => Offset.zero,
          };
          tp.paint(canvas, shift);
          canvas.restore();
          tp.dispose();
        case SignatureStamp(:final rect, :final png, :final quarterTurns):
          final img = images[png];
          if (img == null) continue;
          final dst = Rect.fromLTRB(
            rect.left * size.width,
            rect.top * size.height,
            rect.right * size.width,
            rect.bottom * size.height,
          );
          canvas
            ..save()
            ..translate(dst.center.dx, dst.center.dy)
            ..rotate(quarterTurns * math.pi / 2);
          final w = quarterTurns.isOdd ? dst.height : dst.width;
          final h = quarterTurns.isOdd ? dst.width : dst.height;
          canvas.drawImageRect(
            img,
            Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            Paint()..filterQuality = FilterQuality.medium,
          );
          canvas.restore();
      }
    }
  }
}

/// CustomPainter cho lớp chú thích.
class AnnotationPainter extends CustomPainter {
  AnnotationPainter(this.layer, this.images, {this.revision = 0, super.repaint});
  final AnnotationLayer layer;
  final SignatureImages images;

  /// Tăng khi ảnh chữ ký vừa giải mã xong ⇒ vẽ lại.
  final int revision;

  @override
  void paint(Canvas canvas, Size size) => paintAnnotations(canvas, size, layer, images);

  @override
  bool shouldRepaint(AnnotationPainter old) =>
      !identical(old.layer, layer) || old.revision != revision || old.images != images;
}

/// Vẽ lớp ra PNG trong suốt cỡ [width]×[height] để lõi Rust làm phẳng vào ảnh trang.
Future<Uint8List> renderAnnotationsPng(AnnotationLayer layer, SignatureImages images, int width, int height) async {
  // Bảo đảm mọi chữ ký đã giải mã trước khi vẽ.
  for (final it in layer.items) {
    if (it is SignatureStamp && images[it.png] == null) {
      final img = await SignatureImages.decode(it.png);
      if (img != null) images._cache[it.png] = img;
    }
  }
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  paintAnnotations(canvas, Size(width.toDouble(), height.toDouble()), layer, images);
  final pic = rec.endRecording();
  final img = await pic.toImage(width, height);
  pic.dispose();
  try {
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('render');
    return data.buffer.asUint8List();
  } finally {
    img.dispose();
  }
}
