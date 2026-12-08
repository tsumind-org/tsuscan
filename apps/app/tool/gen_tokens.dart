// Sinh lib/src/ui/theme/tokens.g.dart từ .standards/tokens/design-tokens.json (lớp nền) gộp đè lớp bản sắc
// .standards/tokens/products/scan.json (màu nhấn + bộ bo góc `shape`; DESIGN_SYSTEM.md mục 1.2) - nguồn giá trị duy nhất.
// Chạy: dart run tool/gen_tokens.dart && dart format lib/src/ui/theme (CI so khớp bằng git diff).
import 'dart:convert';
import 'dart:io';

const _out = 'lib/src/ui/theme/tokens.g.dart';
const _src = '../../.standards/tokens/design-tokens.json';
const _product = '../../.standards/tokens/products/scan.json';

/// Bộ bo góc theo `shape` (DESIGN_SYSTEM.md mục 1.2.3, khớp `--radius-*` của tokens/products.css): sm, md, lg, control.
const _shapes = <String, List<String>>{
  'sac': ['2px', '3px', '4px', '3px'],
  'chuan': ['4px', '6px', '8px', '6px'],
  'mem': ['6px', '10px', '14px', '10px'],
  'tron': ['8px', '14px', '20px', '999px'],
};

String _camel(String k) {
  final parts = k.split('-');
  return parts.first + parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

String _color(String v) {
  final hex = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(v);
  if (hex != null) return 'Color(0xFF${hex.group(1)!.toUpperCase()})';
  final rgba = RegExp(r'^rgba\((\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\)$').firstMatch(v);
  if (rgba != null) {
    final a = (double.parse(rgba.group(4)!) * 255).round();
    String h(int x) => x.toRadixString(16).padLeft(2, '0').toUpperCase();
    return 'Color(0x${h(a)}${h(int.parse(rgba.group(1)!))}${h(int.parse(rgba.group(2)!))}${h(int.parse(rgba.group(3)!))})';
  }
  throw FormatException('Màu không đọc được', v);
}

double _px(String v) => double.parse(v.replaceAll('px', '').replaceAll('ms', ''));

String generate(Map<String, Object?> json, Map<String, Object?> product) {
  final color = json['color']! as Map<String, Object?>;
  final pColors = product['colors']! as Map<String, Object?>;
  Map<String, String> merge(String mode) {
    final base = (color[mode]! as Map).cast<String, String>();
    final over = (pColors[mode]! as Map).cast<String, String>();
    final unknown = over.keys.where((k) => !base.containsKey(k));
    if (unknown.isNotEmpty) throw FormatException('Vai trò màu lạ trong lớp bản sắc', unknown.join(', '));
    return {...base, ...over};
  }

  final light = merge('light');
  final dark = merge('dark');
  final keys = light.keys.toList();
  final shape = _shapes[product['shape']] ?? (throw FormatException('shape không hỗ trợ', '${product['shape']}'));
  final radius = {
    ...(json['radius']! as Map).cast<String, Object?>(),
    'sm': shape[0],
    'md': shape[1],
    'lg': shape[2],
    'control': shape[3],
  };
  final b = StringBuffer()
    ..writeln('// TỆP SINH TỰ ĐỘNG bởi tool/gen_tokens.dart - KHÔNG SỬA TAY.')
    ..writeln(
      '// Nguồn: .standards/tokens/design-tokens.json v${(json['meta']! as Map)['version']}'
      ' + products/${product['id']}.json (shape ${product['shape']})',
    )
    ..writeln()
    ..writeln("import 'dart:ui' show Color;")
    ..writeln()
    ..writeln('/// Bảng màu một chế độ (Sáng/Tối). Chế độ Ấm đã ngừng dùng (DESIGN_SYSTEM.md mục 1).')
    ..writeln('final class TsPalette {')
    ..writeln('  const TsPalette({');
  for (final k in keys) {
    b.writeln('    required this.${_camel(k)},');
  }
  b.writeln('  });');
  for (final k in keys) {
    b.writeln('  final Color ${_camel(k)};');
  }
  void palette(String name, Map<String, String> m) {
    b.writeln('  static const $name = TsPalette(');
    for (final k in keys) {
      b.writeln('    ${_camel(k)}: ${_color(m[k]!)},');
    }
    b.writeln('  );');
  }

  palette('light', light);
  palette('dark', dark);
  b.writeln('}');

  void numbers(String cls, String doc, Map<String, Object?> m, {String prefix = ''}) {
    b
      ..writeln()
      ..writeln('/// $doc')
      ..writeln('abstract final class $cls {');
    m.forEach((k, v) {
      if (v is String) b.writeln('  static const double ${prefix.isEmpty ? _camel(k) : '$prefix$k'} = ${_px(v)};');
    });
    b.writeln('}');
  }

  b
    ..writeln()
    ..writeln('/// Phông theo lớp bản sắc: tiêu đề h1-h3 (`fontDisplay`); thân bài giữ Inter của lớp nền.')
    ..writeln('abstract final class TsFont {')
    ..writeln("  static const String display = '${product['fontDisplay']}';")
    ..writeln('}');

  final typo = json['typography']! as Map<String, Object?>;
  numbers('TsRadius', 'Bo góc (px), theo bộ `shape` của lớp bản sắc.', radius);
  numbers('TsSpace', 'Khoảng cách bội số 4px.', (json['spacing']! as Map).cast(), prefix: 's');
  numbers('TsFontSize', 'Cỡ chữ (px).', (typo['font-size']! as Map).cast());
  final motion = (json['motion']! as Map).cast<String, String>()..remove('easing');
  numbers('TsMotion', 'Thời lượng chuyển động (ms).', motion);
  final lh = (typo['line-height']! as Map).cast<String, String>();
  b
    ..writeln()
    ..writeln('/// Chiều cao dòng (hệ số).')
    ..writeln('abstract final class TsLineHeight {');
  lh.forEach((k, v) => b.writeln('  static const double ${_camel(k)} = $v;'));
  b.writeln('}');
  return b.toString();
}

void main() {
  final json = jsonDecode(File(_src).readAsStringSync()) as Map<String, Object?>;
  final product = jsonDecode(File(_product).readAsStringSync()) as Map<String, Object?>;
  final code = generate(json, product);
  File(_out).writeAsStringSync(code);
}
