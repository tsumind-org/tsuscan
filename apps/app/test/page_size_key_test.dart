import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsuscan/src/services/settings_store.dart';

const cu = 'tsudev.pagesize.thu-vien'; // TMNC-EXCEPTION: khoá của bản đã phát hành
const moi = 'tsumind.pagesize.thu-vien';

void main() {
  Future<(int, SharedPreferences)> doc(Map<String, Object> dau) async {
    SharedPreferences.setMockInitialValues(dau);
    final prefs = await SharedPreferences.getInstance();
    final v = SettingsStore(prefs).pageSize('thu-vien');
    await Future<void>.delayed(Duration.zero);
    return (v, prefs);
  }

  test('chỉ có khoá cũ: giữ lựa chọn, chuyển sang khoá mới, xoá khoá cũ', () async {
    final (v, p) = await doc({cu: 50});
    expect(v, 50);
    expect(p.getInt(moi), 50);
    expect(p.containsKey(cu), isFalse);
  });

  test('chỉ có khoá mới', () async => expect((await doc({moi: 20})).$1, 20));

  test('có cả hai: khoá mới thắng, xoá khoá cũ', () async {
    final (v, p) = await doc({cu: 50, moi: 20});
    expect(v, 20);
    expect(p.containsKey(cu), isFalse);
  });

  test('giá trị cũ ngoài bộ mốc: về 10', () async => expect((await doc({cu: 25})).$1, 10));
}
