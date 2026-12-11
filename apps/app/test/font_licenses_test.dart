import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tsuscan/src/bootstrap/font_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('giấy phép OFL của Inter và Lexend có trong trang Giấy phép', () async {
    registerFontLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final byPackage = {for (final e in entries) e.packages.join(','): e.paragraphs.map((p) => p.text).join('\n')};
    for (final name in ['Inter', 'Lexend']) {
      expect(byPackage[name], isNotNull, reason: name);
      expect(byPackage[name], contains('SIL OPEN FONT LICENSE'), reason: name);
    }
  });
}
