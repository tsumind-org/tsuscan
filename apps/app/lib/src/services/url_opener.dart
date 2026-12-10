import 'package:url_launcher/url_launcher.dart';

/// Mở trang ngoài app bằng trình duyệt/cửa hàng của hệ điều hành; test thay bằng bản giả.
abstract interface class UrlOpener {
  /// Trả `false` khi địa chỉ ngoài danh sách trắng hoặc hệ điều hành không mở được.
  Future<bool> open(String url);
}

/// Mã ứng dụng trên cửa hàng (trang cửa hàng của chính app - `PRODUCT_POLICY.md` 3.9 điểm 2).
const kAndroidPackage = 'com.tsumind.tsuscan';

/// Danh sách trắng ghim trong mã (`PRODUCT_POLICY.md` 3.9 điểm 2): `https` tới `tsumind.com` / `*.tsumind.com` (so theo nhãn
/// tên miền), `github.com/tsumind-org/...`, trang Play của chính app; hoặc `market://details?id=<chính app>`. Không cổng, không
/// thông tin đăng nhập. Trả URL ĐÃ TUẦN TỰ HOÁ LẠI từ bản phân tích - nơi gọi mở đúng chuỗi này, không mở chuỗi gốc. Áp cả
/// cho URL tới từ bản kê có chữ ký (lọc hai lớp: lõi + đây).
Uri? allowedExternalUri(String raw) {
  final u = Uri.tryParse(raw.trim());
  if (u == null || u.userInfo.isNotEmpty || u.hasPort || u.fragment.isNotEmpty) return null;
  switch (u.scheme) {
    case 'https':
      final host = u.host.toLowerCase();
      final labels = host.split('.');
      if (labels.any((l) => l.isEmpty)) return null;
      // `%2E%2E` còn nguyên sau khi phân tích, trình duyệt lại hiểu là `..` ⇒ thoát khỏi `tsumind-org`.
      if (u.pathSegments.any((s) => s == '.' || s == '..')) return null;
      final ok = switch (host) {
        'tsumind.com' => true,
        _ when labels.length > 2 && labels[labels.length - 2] == 'tsumind' && labels.last == 'com' => true,
        'github.com' => u.pathSegments.length >= 2 && u.pathSegments.first == 'tsumind-org',
        'play.google.com' => u.path == '/store/apps/details' && _onlyOwnId(u),
        _ => false,
      };
      if (!ok) return null;
      return Uri(scheme: 'https', host: host, path: u.path, query: u.hasQuery ? u.query : null);
    case 'market':
      if (u.host != 'details' || u.path.isNotEmpty || !_onlyOwnId(u)) return null;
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
