import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../data/library_repository.dart';
import '../data/ocr.dart';

/// Một trang vừa nhận dạng xong.
final class OcrPageDone {
  const OcrPageDone({required this.documentId, required this.pageId, required this.text, this.hint});
  final String documentId;
  final String pageId;
  final String text;

  /// Chế độ quét khi tài liệu được tạo (vd. Danh thiếp, CCCD) - ưu tiên hơn loại đoán từ chữ.
  final DocKind? hint;
}

/// Hàng đợi nhận dạng chữ chạy NỀN cho cả app (rời màn tài liệu vẫn chạy tiếp), lần lượt từng trang để không giữ
/// nhiều ảnh trong bộ nhớ. Trang đang xem được ưu tiên ([prioritize]); hủy theo tài liệu hoặc tất cả.
class OcrQueue extends ChangeNotifier {
  OcrQueue({required this.backend, required this.repository, required this.onLibraryChanged});

  final OcrBackend backend;
  final LibraryRepository repository;

  /// Báo dữ liệu thư viện đổi (chữ mới vào chỉ mục tìm kiếm) - `LibraryChanges.touchPage`.
  final void Function(String pageId) onLibraryChanged;

  final _pending = ListQueue<(String documentId, String pageId)>();
  final _hints = <String, DocKind>{};
  final _done = StreamController<OcrPageDone>.broadcast();
  final _failures = StreamController<Object>.broadcast();
  String? _runningPage;
  String? _runningDocument;
  bool _pumping = false;

  /// Phát mỗi khi một trang nhận dạng xong.
  Stream<OcrPageDone> get completed => _done.stream;

  /// Lỗi làm dừng hàng đợi (thiếu/hỏng mô hình) - các trang còn lại bị bỏ.
  Stream<Object> get failures => _failures.stream;

  String? get runningPage => _runningPage;

  /// Gợi ý loại giấy tờ (chế độ quét) đã gắn cho tài liệu trong phiên này.
  DocKind? hintFor(String documentId) => _hints[documentId];

  bool isQueued(String pageId) => _runningPage == pageId || _pending.any((e) => e.$2 == pageId);

  /// Số trang của tài liệu còn chờ hoặc đang chạy.
  int remainingFor(String documentId) =>
      _pending.where((e) => e.$1 == documentId).length + (_runningDocument == documentId ? 1 : 0);

  /// Thêm trang vào cuối hàng (bỏ qua trang đã có trong hàng). [hint] nhớ theo tài liệu cho gợi ý tên.
  void enqueue(String documentId, Iterable<String> pageIds, {DocKind? hint}) {
    if (hint != null) _hints[documentId] = hint;
    var added = false;
    for (final id in pageIds) {
      if (isQueued(id)) continue;
      _pending.add((documentId, id));
      added = true;
    }
    if (added) {
      notifyListeners();
      unawaited(_pump());
    }
  }

  /// Đưa trang lên đầu hàng (trang người dùng đang xem).
  void prioritize(String pageId) {
    final entry = _pending.where((e) => e.$2 == pageId).firstOrNull;
    if (entry == null) return;
    _pending
      ..remove(entry)
      ..addFirst(entry);
  }

  /// Bỏ các trang CHƯA chạy của tài liệu (trang đang chạy chạy nốt vài giây rồi dừng).
  void cancelDocument(String documentId) {
    _pending.removeWhere((e) => e.$1 == documentId);
    notifyListeners();
  }

  void cancelAll() {
    _pending.clear();
    notifyListeners();
  }

  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    try {
      while (_pending.isNotEmpty) {
        final (documentId, pageId) = _pending.removeFirst();
        _runningPage = pageId;
        _runningDocument = documentId;
        notifyListeners();
        try {
          final engine = await backend.engine();
          final text = await repository.recognizePage(pageId, engine);
          onLibraryChanged(pageId);
          _done.add(OcrPageDone(documentId: documentId, pageId: pageId, text: text, hint: _hints[documentId]));
        } on ApiError catch (e) {
          switch (e.kind) {
            // Trang bị xóa/đổi ảnh giữa chừng: bỏ trang này, chạy tiếp.
            case ApiErrorKind.notFound:
              break;
            // Ảnh lỗi ở một trang không làm dừng cả hàng.
            case ApiErrorKind.unsupportedImage || ApiErrorKind.imageTooLarge:
              _failures.add(e);
            default:
              _pending.clear();
              _failures.add(e);
          }
        } on Object catch (e) {
          _pending.clear();
          _failures.add(e);
        }
      }
    } finally {
      _runningPage = null;
      _runningDocument = null;
      _pumping = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _pending.clear();
    unawaited(_done.close());
    unawaited(_failures.close());
    super.dispose();
  }
}
