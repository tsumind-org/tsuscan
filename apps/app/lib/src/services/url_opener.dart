import 'package:url_launcher/url_launcher.dart';

/// Mở trang ngoài app bằng trình duyệt/cửa hàng của hệ điều hành; test thay bằng bản giả.
abstract interface class UrlOpener {
  /// Trả `false` khi địa chỉ ngoài danh sách trắng hoặc hệ điều hành không mở được.
  Future<bool> open(String url);
}

/// Mã ứng dụng trên cửa hàng (trang cửa hàng của chính app - `PRODUCT_POLICY.md` 3.9 điểm 2).
const kAndroidPackage = 'com.tsumind.tsuscan';

/// Danh sách trắng ghim trong mã (`PRODUCT_POLICY.md` 3.9 điểm 2): `https` tới `tsumind.com` / `*.tsumind.com` (so theo nhãn
/// tên miền), trang Play của chính app; hoặc `market://details?id=<chính app>`. Không cổng, không
/// thông tin đăng nhập. Trả URL ĐÃ TUẦN TỰ HOÁ LẠI từ bản phân tích - nơi gọi mở đúng chuỗi này, không mở chuỗi gốc. Áp cả
/// cho URL tới từ bản kê có chữ ký (lọc hai lớp: lõi + đây).
Uri? allowedExternalUri(String raw) {
  // Kiểm CHUỖI GỐC trước khi phân tích (thư viện chuẩn tự giải mã/chuẩn hoá nên không thấy các mánh này): ký tự điều khiển,
  // khoảng trắng, `\`, ký tự ngoài ASCII ⇒ trượt (`PRODUCT_POLICY.md` 3.9, mẫu MO_NGOAI_APP mục 3 điểm 5).
  for (final c in raw.codeUnits) {
    if (c <= 0x20 || c >= 0x7f || c == 0x5c) return null;
  }
  final u = Uri.tryParse(raw);
  if (u == null || u.userInfo.isNotEmpty || u.fragment.isNotEmpty) return null;
  switch (u.scheme) {
    case 'https':
      // Authority gốc (giữa `//` và `/`, `?`, `#` đầu tiên): `@` (kể cả rỗng), `%` ⇒ trượt.
      final start = raw.indexOf('//');
      if (start < 0) return null;
      final rest = raw.substring(start + 2);
      final end = rest.indexOf(RegExp(r'[/?#]'));
      final authority = end < 0 ? rest : rest.substring(0, end);
      if (authority.contains('@') || authority.contains('%')) return null;
      if (u.hasPort && u.port != 443) return null;
      final host = u.host.toLowerCase();
      final labels = host.split('.');
      // Rỗng ⇒ dấu chấm cuối/kép; `xn--` ⇒ tên miền đồng hình (hệ không dùng IDN).
      if (labels.any((l) => l.isEmpty || l.startsWith('xn--'))) return null;
      // `%2e`, `%2f`, `%5c` trong đường dẫn: trình duyệt hiểu khác bản phân tích ⇒ trượt. Kiểm trên chuỗi gốc vì `Uri` đã
      // giải mã `%2e` và rút gọn `..` trước khi trả `path`.
      final rawPath = rest.substring(authority.length).split(RegExp(r'[?#]')).first;
      if (RegExp(r'%(2e|2f|5c)', caseSensitive: false).hasMatch(rawPath)) return null;
      if (u.pathSegments.any((s) => s == '.' || s == '..')) return null;
      final ok = switch (host) {
        'tsumind.com' => true,
        _ when labels.length > 2 && labels[labels.length - 2] == 'tsumind' && labels.last == 'com' => true,
        'play.google.com' => u.path == '/store/apps/details' && _onlyOwnId(u),
        _ => false,
      };
      if (!ok) return null;
      return Uri(scheme: 'https', host: host, path: u.path, query: u.hasQuery ? u.query : null);
    case 'market':
      if (u.hasPort || u.host != 'details' || u.path.isNotEmpty || !_onlyOwnId(u)) return null;
      return Uri(scheme: 'market', host: 'details', queryParameters: {'id': kAndroidPackage});
    default:
      return null;
  }
}

bool _onlyOwnId(Uri u) {
  final q = u.queryParametersAll;
  return q.length == 1 && q['id']?.length == 1 && q['id']!.single == kAndroidPackage;
}

final class SystemUrlOpener implements UrlOpener {
  const SystemUrlOpener();

  @override
  Future<bool> open(String url) async {
    final uri = allowedExternalUri(url);
    if (uri == null) return false;
    try {
      // Trình duyệt/cửa hàng ngoài app (không WebView nhúng - không giữ cookie, không chạy trong tiến trình app).
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }
}
