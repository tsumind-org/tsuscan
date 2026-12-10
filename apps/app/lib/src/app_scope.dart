import 'package:flutter/widgets.dart';

import 'bootstrap/platform.dart';
import 'data/library_repository.dart';
import 'services/app_lock.dart';
import 'services/ocr_queue.dart';
import 'services/settings_store.dart';

/// Phụ thuộc dùng chung của app, truyền xuống cây widget.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.platform,
    required this.settings,
    required this.lock,
    required this.repository,
    required this.changes,
    required this.ocrQueue,
    required super.child,
  });

  final PlatformBindings platform;
  final SettingsStore settings;
  final AppLockController lock;
  final LibraryRepository repository;

  /// Tăng mỗi khi dữ liệu thư viện đổi ⇒ các màn đang mở tải lại.
  final LibraryChanges changes;

  /// Hàng đợi nhận dạng chữ chạy nền.
  final OcrQueue ocrQueue;

  static AppScope of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'AppScope chưa được đặt ở gốc cây widget');
    return s!;
  }

  /// `null` khi kho chưa mở (màn khởi động, lỗi mở kho) - cổng cập nhật vẫn chạy ở đó.
  static AppScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>();

  @override
  bool updateShouldNotify(AppScope old) => repository != old.repository || settings != old.settings || lock != old.lock;
}

/// Bộ đếm thay đổi dữ liệu thư viện.
class LibraryChanges extends ChangeNotifier {
  int _rev = 0;
  final _pageRev = <String, int>{};
  int get revision => _rev;

  /// Lần sửa ảnh/lớp chú thích của trang (che, làm phẳng, chú thích) - khóa ảnh thu nhỏ để tải lại khi cùng kích thước.
  int pageRevision(String pageId) => _pageRev[pageId] ?? 0;

  void bump() {
    _rev++;
    notifyListeners();
  }

  /// Báo ảnh/lớp chú thích của trang vừa đổi.
  void touchPage(String pageId) {
    _pageRev[pageId] = pageRevision(pageId) + 1;
    bump();
  }
}
