import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Đăng ký giấy phép SIL OFL 1.1 của phông nhúng (Inter, Lexend) vào trang "Giấy phép" của Flutter. OFL buộc kèm văn bản
/// giấy phép khi phân phối; tệp nằm cạnh phông ở `assets/fonts/` và là assets của app.
const _fontLicenses = {'Inter': 'assets/fonts/Inter-LICENSE.txt', 'Lexend': 'assets/fonts/Lexend-LICENSE.txt'};

void registerFontLicenses({AssetBundle? bundle}) {
  LicenseRegistry.addLicense(() async* {
    final source = bundle ?? rootBundle;
    for (final MapEntry(key: name, value: path) in _fontLicenses.entries) {
      yield LicenseEntryWithLineBreaks([name], await source.loadString(path));
    }
  });
}
