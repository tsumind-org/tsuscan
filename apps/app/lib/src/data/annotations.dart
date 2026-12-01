import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Color, Offset, Rect;

/// Lớp chú thích vector của một trang (khớp `crates/tsuscan-ffi/src/api/annotate.rs`, phiên bản 1).
///
/// Tọa độ chuẩn hóa 0..1 theo rộng/cao trang; độ dày nét và cỡ chữ chuẩn hóa theo CẠNH NGẮN của trang (không đổi khi
/// xoay). Lõi Rust kiểm hợp lệ trước khi niêm phong vào kho - Dart không phải nơi duy nhất chặn dữ liệu xấu.
sealed class AnnotationItem {
  const AnnotationItem();

  Map<String, Object?> toJson();

  /// Khung bao (chuẩn hóa) để chọn/tẩy - ước lượng, không cần chính xác tuyệt đối.
  Rect bounds({required double aspect});

  /// Bản dịch chuyển (dx, dy chuẩn hóa).
  AnnotationItem translated(double dx, double dy);

  static AnnotationItem? fromJson(Map<String, Object?> j) {
    double d(String k) => (j[k] as num).toDouble();
    int i(String k) => (j[k] as num).toInt();
    switch (j['t']) {
      case 'pen' || 'hl':
        final pts = [for (final v in j['pts'] as List<Object?>) (v as num).toDouble()];
        return InkStroke(
          highlighter: j['t'] == 'hl',
          color: Color(i('c')),
          width: d('w'),
          points: [for (var k = 0; k + 1 < pts.length; k += 2) Offset(pts[k], pts[k + 1])],
        );
      case 'text':
        return TextNote(
          color: Color(i('c')),
          position: Offset(d('x'), d('y')),
          size: d('s'),
          quarterTurns: i('r'),
          text: j['text'] as String,
        );
      case 'sig':
        return SignatureStamp(
          rect: Rect.fromLTWH(d('x'), d('y'), d('w'), d('h')),
          quarterTurns: i('r'),
          png: base64Decode(j['png'] as String),
        );
    }
    return null;
  }
}

/// Nét bút hoặc bút đánh dấu.
final class InkStroke extends AnnotationItem {
  const InkStroke({required this.highlighter, required this.color, required this.width, required this.points});
  final bool highlighter;
  final Color color;
  final double width;
  final List<Offset> points;

  @override
  Map<String, Object?> toJson() => {
    't': highlighter ? 'hl' : 'pen',
    'c': color.toARGB32(),
    'w': width,
    'pts': [
      for (final p in points) ...[_r(p.dx), _r(p.dy)],
    ],
  };

  @override
  Rect bounds({required double aspect}) {
    var r = Rect.fromPoints(points.first, points.first);
    for (final p in points) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    // Độ dày theo cạnh ngắn ⇒ quy về đơn vị chuẩn hóa theo trục.
    final half = width / 2;
    return r.inflate(half / (aspect >= 1 ? 1 : aspect) + 0.005);
  }

  @override
  InkStroke translated(double dx, double dy) => InkStroke(
    highlighter: highlighter,
    color: color,
    width: width,
    points: [for (final p in points) p.translate(dx, dy)],
  );
}

/// Ô văn bản: [position] là góc trên-trái, [size] là cỡ chữ (theo cạnh ngắn).
final class TextNote extends AnnotationItem {
  const TextNote({
    required this.color,
    required this.position,
    required this.size,
    required this.text,
    this.quarterTurns = 0,
  });
  final Color color;
  final Offset position;
  final double size;
  final int quarterTurns;
  final String text;

  @override
  Map<String, Object?> toJson() => {
    't': 'text',
    'c': color.toARGB32(),
    'x': _r(position.dx),
    'y': _r(position.dy),
    's': size,
    'r': quarterTurns,
    'text': text,
  };

  @override
  Rect bounds({required double aspect}) {
    // Ước lượng: 0,55 cỡ chữ mỗi ký tự, nhiều dòng.
    final lines = text.split('\n');
    final longest = lines.fold<int>(0, (m, s) => s.length > m ? s.length : m);
    final short = aspect >= 1 ? 1 / aspect : 1.0; // cạnh ngắn theo đơn vị rộng
    final w = longest * size * 0.55 * short;
    final h = lines.length * size * 1.25 * (aspect >= 1 ? 1 : aspect);
    final swap = quarterTurns.isOdd;
    return Rect.fromLTWH(position.dx, position.dy, swap ? h : w, swap ? w : h);
  }

  @override
  TextNote translated(double dx, double dy) => copyWith(position: position.translate(dx, dy));

  TextNote copyWith({Offset? position, double? size, String? text, Color? color}) => TextNote(
    color: color ?? this.color,
    position: position ?? this.position,
    size: size ?? this.size,
    text: text ?? this.text,
    quarterTurns: quarterTurns,
  );
}

/// Chữ ký đã chèn: ảnh PNG nhúng (xóa chữ ký lưu sẵn không làm đổi tài liệu đã ký).
final class SignatureStamp extends AnnotationItem {
  const SignatureStamp({required this.rect, required this.png, this.quarterTurns = 0});
  final Rect rect;
  final Uint8List png;
  final int quarterTurns;

  @override
  Map<String, Object?> toJson() => {
    't': 'sig',
    'x': _r(rect.left),
    'y': _r(rect.top),
    'w': _r(rect.width),
    'h': _r(rect.height),
    'r': quarterTurns,
    'png': base64Encode(png),
  };

  @override
  Rect bounds({required double aspect}) => rect;

  @override
  SignatureStamp translated(double dx, double dy) =>
      SignatureStamp(rect: rect.shift(Offset(dx, dy)), png: png, quarterTurns: quarterTurns);

  /// Đổi cỡ quanh tâm, giữ tỉ lệ.
  SignatureStamp scaled(double factor) {
    final c = rect.center;
    return SignatureStamp(
      rect: Rect.fromCenter(center: c, width: rect.width * factor, height: rect.height * factor),
      png: png,
      quarterTurns: quarterTurns,
    );
  }
}

/// Làm tròn 5 chữ số (≈ 0,1 điểm ảnh ở trang 10 000 px) - lớp gọn hơn nhiều.
double _r(double v) => (v * 100000).roundToDouble() / 100000;

/// Lớp chú thích.
final class AnnotationLayer {
  const AnnotationLayer(this.items);
  static const empty = AnnotationLayer([]);

  final List<AnnotationItem> items;
  bool get isEmpty => items.isEmpty;

  String toJsonString() => jsonEncode({
    'v': 1,
    'items': [for (final it in items) it.toJson()],
  });

  /// Đọc lớp; dữ liệu hỏng/phiên bản lạ ⇒ lớp rỗng (không làm sập màn hình), đối tượng lạ bị bỏ.
  static AnnotationLayer parse(String? json) {
    if (json == null || json.isEmpty) return empty;
    try {
      final m = jsonDecode(json) as Map<String, Object?>;
      if (m['v'] != 1) return empty;
      return AnnotationLayer([
        for (final it in m['items'] as List<Object?>) ?AnnotationItem.fromJson(it as Map<String, Object?>),
      ]);
    } on Object {
      return empty;
    }
  }
}
