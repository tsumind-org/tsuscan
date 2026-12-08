import '../bridge/generated/api/backup.dart' as ffi;
import '../bridge/generated/api/library.dart' as ffi_lib;

/// Giai đoạn của một thao tác sao lưu `.tsubak` (P8, ADR-0013 mục 2.3).
enum BackupPhase {
  /// Đọc + giải mã thư viện (xuất).
  collect,

  /// Ghi tệp (xuất).
  write,

  /// Đọc + kiểm tệp (nhập).
  read,

  /// Gộp vào thư viện (nhập).
  merge,
}

/// Kết quả gộp khi nhập.
final class BackupMergeResult {
  const BackupMergeResult({required this.added, required this.updated, required this.kept, this.cyclesBroken = 0});

  /// Bản ghi thêm mới.
  final int added;

  /// Bản ghi cập nhật (bản trong tệp mới hơn).
  final int updated;

  /// Bản ghi giữ nguyên (bản trên máy mới hơn hoặc đã xóa hẳn).
  final int kept;

  /// Thư mục bị đưa lên cấp gốc để phá vòng cha-con sau gộp.
  final int cyclesBroken;
}

/// Sự kiện tiến độ; sự kiện cuối có [finished] = `true`.
final class BackupProgress {
  const BackupProgress({
    required this.phase,
    required this.done,
    required this.total,
    this.finished = false,
    this.files,
    this.merge,
  });

  final BackupPhase phase;
  final int done;
  final int total;
  final bool finished;

  /// Số tệp trong bản sao lưu (sự kiện cuối của xuất).
  final int? files;

  /// Kết quả gộp (sự kiện cuối của nhập).
  final BackupMergeResult? merge;

  /// Tỉ lệ 0..1, `null` khi chưa biết tổng.
  double? get fraction => total > 0 ? (done / total).clamp(0, 1).toDouble() : null;
}

/// Thẻ hủy một thao tác (dừng ở khối/bản ghi kế; không để lại tệp dở, thư viện không đổi).
abstract interface class BackupCancel {
  void cancel();
}

/// Xuất/nhập toàn thư viện ra tệp `.tsubak`. Lỗi đi qua luồng dưới dạng `ApiError`.
abstract interface class LibraryBackup {
  /// Số ký tự tối thiểu của mật khẩu (lõi đếm sau NFKC và là nơi quyết định cuối).
  int get minPasswordLength;

  BackupCancel newCancel();

  /// Tệp có mã hóa (cần mật khẩu) không.
  Future<bool> isEncrypted(String path);

  /// Xuất ra [path] (ghi nguyên tử). [password] = `null` ⇒ KHÔNG mã hóa - chỉ sau hộp xác nhận.
  Stream<BackupProgress> exportTo(String path, {required String? password, required BackupCancel cancel});

  /// Nhập [path] và gộp vào thư viện (bản sửa mới hơn thắng). Lỗi ⇒ thư viện không đổi.
  Stream<BackupProgress> importFrom(String path, {required String? password, required BackupCancel cancel});
}

/// Bản thật qua lõi Rust.
final class RustLibraryBackup implements LibraryBackup {
  RustLibraryBackup(this._h);
  final ffi_lib.LibraryHandle _h;

  @override
  int get minPasswordLength => ffi.backupMinPasswordLength();

  @override
  BackupCancel newCancel() => _RustCancel(ffi.BackupCancelHandle());

  @override
  Future<bool> isEncrypted(String path) async => (await ffi.backupInspect(path: path)).encrypted;

  @override
  Stream<BackupProgress> exportTo(String path, {required String? password, required BackupCancel cancel}) =>
      _h.backupExport(path: path, password: password, cancel: (cancel as _RustCancel).handle).map(_event);

  @override
  Stream<BackupProgress> importFrom(String path, {required String? password, required BackupCancel cancel}) =>
      _h.backupImport(path: path, password: password, cancel: (cancel as _RustCancel).handle).map(_event);

  static BackupProgress _event(ffi.BackupEvent e) => BackupProgress(
    phase: switch (e.stage) {
      ffi.BackupStage.collect => BackupPhase.collect,
      ffi.BackupStage.write => BackupPhase.write,
      ffi.BackupStage.read => BackupPhase.read,
      ffi.BackupStage.merge => BackupPhase.merge,
    },
    done: e.done.toInt(),
    total: e.total.toInt(),
    finished: e.finished,
    files: e.files,
    merge: switch (e.merge) {
      final m? => BackupMergeResult(
        added: m.added.toInt(),
        updated: m.updated.toInt(),
        kept: m.kept.toInt(),
        cyclesBroken: m.cyclesBroken.toInt(),
      ),
      null => null,
    },
  );
}

final class _RustCancel implements BackupCancel {
  _RustCancel(this.handle);
  final ffi.BackupCancelHandle handle;
  @override
  void cancel() => handle.cancel();
}
