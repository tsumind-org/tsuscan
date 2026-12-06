import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../data/library_repository.dart' show ApiError, ApiErrorKind;
import 'backup_files.dart';

Future<void> _noop() async {}

/// Bản thật: Android qua kênh `com.tsumind.tsuscan/backup` (SAF - `file_selector` không có hộp "Lưu thành" trên
/// Android), các nền tảng khác qua `file_selector`.
final class SystemBackupFiles implements BackupFiles {
  const SystemBackupFiles();

  static const _channel = MethodChannel('com.tsumind.tsuscan/backup');
  static const _group = XTypeGroup(
    label: 'TsuScan',
    extensions: [backupExtension],
    uniformTypeIdentifiers: ['public.data'],
  );

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<ExportTarget?> chooseExport(String suggestedName) async {
    if (_android) return _androidExport(suggestedName);
    final loc = await getSaveLocation(suggestedName: suggestedName, acceptedTypeGroups: const [_group]);
    if (loc == null) return null;
    var path = loc.path;
    if (!path.toLowerCase().endsWith('.$backupExtension')) path = '$path.$backupExtension';
    return ExportTarget(path: path, commit: _noop, discard: _noop);
  }

  @override
  Future<ImportSource?> chooseImport() async {
    if (_android) return _androidImport();
    final f = await openFile(acceptedTypeGroups: const [_group]);
    return f == null ? null : ImportSource(path: f.path, release: _noop);
  }

  /// Thư mục tạm riêng; dọn sạch mỗi lần dùng (bản sót lại khi app bị tắt giữa chừng).
  static Future<Directory> _scratch() async {
    final dir = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}backup');
    if (dir.existsSync()) await dir.delete(recursive: true);
    return dir.create(recursive: true);
  }

  static Future<void> _remove(String path) async {
    final f = File(path);
    if (f.existsSync()) await f.delete();
  }

  /// Lỗi kênh ⇒ lỗi lõi tương ứng để giao diện báo cùng một kiểu thông báo.
  static ApiError _mapped(PlatformException e) => ApiError(
    kind: e.code == 'tooLarge' ? ApiErrorKind.backupTooLarge : ApiErrorKind.storage,
    detail: 'kênh sao lưu: ${e.code}',
  );

  Future<ExportTarget?> _androidExport(String name) async {
    final uri = await _channel.invokeMethod<String>('createDocument', {'name': name});
    if (uri == null) return null;
    final local = '${(await _scratch()).path}${Platform.pathSeparator}$name';
    return ExportTarget(
      path: local,
      commit: () async {
        try {
          await _channel.invokeMethod<void>('copyToUri', {'path': local, 'uri': uri});
        } on PlatformException catch (e) {
          throw _mapped(e);
        } finally {
          await _remove(local);
        }
      },
      discard: () async {
        await _remove(local);
        await _channel.invokeMethod<void>('deleteUri', {'uri': uri});
      },
    );
  }

  Future<ImportSource?> _androidImport() async {
    final local = '${(await _scratch()).path}${Platform.pathSeparator}import.$backupExtension';
    final bool ok;
    try {
      ok = await _channel.invokeMethod<bool>('openDocument', {'path': local}) ?? false;
    } on PlatformException catch (e) {
      await _remove(local);
      throw _mapped(e);
    }
    if (!ok) {
      await _remove(local);
      return null;
    }
    return ImportSource(path: local, release: () => _remove(local));
  }
}
