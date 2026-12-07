/// Đuôi tệp sao lưu.
const backupExtension = 'tsubak';

/// Nơi lõi ghi tệp xuất. Xong thì [commit] (Android: chép sang tài liệu người dùng chọn rồi xóa bản tạm), lỗi/hủy thì
/// [discard] (Android: xóa bản tạm + tài liệu rỗng đã tạo). Máy tính ghi thẳng vào chỗ chọn ⇒ cả hai không làm gì.
final class ExportTarget {
  const ExportTarget({required this.path, required this.commit, required this.discard});
  final String path;
  final Future<void> Function() commit;
  final Future<void> Function() discard;
}

/// Tệp để lõi đọc khi nhập; gọi [release] khi xong (Android: xóa bản sao trong bộ nhớ đệm của app).
final class ImportSource {
  const ImportSource({required this.path, required this.release});
  final String path;
  final Future<void> Function() release;
}

/// Bộ chọn tệp của hệ điều hành cho xuất/nhập `.tsubak`. Trả `null` khi người dùng hủy.
abstract interface class BackupFiles {
  Future<ExportTarget?> chooseExport(String suggestedName);
  Future<ImportSource?> chooseImport();
}

/// Tên gợi ý: `tsuscan-YYYY-MM-DD.tsubak`.
String suggestedBackupName(DateTime now) {
  String two(int v) => v.toString().padLeft(2, '0');
  return 'tsuscan-${now.year}-${two(now.month)}-${two(now.day)}.$backupExtension';
}
