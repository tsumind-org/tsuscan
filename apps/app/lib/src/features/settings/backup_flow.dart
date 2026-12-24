import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../data/library_repository.dart';
import '../../services/backup_files.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/feedback.dart';

/// Lựa chọn trong hộp thoại: [password] = `null` ⇒ không mã hóa (xuất) / tệp không mã hóa (nhập).
typedef _Choice = ({String? password});

/// Xuất toàn thư viện ra `.tsubak` (P8): mật khẩu (hoặc xác nhận không mã hóa) → hộp "Lưu thành" → tiến độ + hủy.
Future<void> exportBackup(BuildContext context) async {
  final scope = AppScope.of(context);
  final backup = scope.repository.backup;
  if (backup == null) return;
  final choice = await showDialog<_Choice>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ExportDialog(minLength: backup.minPasswordLength),
  );
  if (choice == null || !context.mounted) return;

  final ExportTarget? target;
  try {
    target = await scope.platform.backupFiles.chooseExport(suggestedBackupName(DateTime.now()));
  } on Object catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (target == null) return;
  if (!context.mounted) {
    await _quietly(target.discard);
    return;
  }

  final cancel = backup.newCancel();
  final outcome = await _runWithProgress(
    context,
    title: AppLocalizations.of(context).backupExport,
    encrypted: choice.password != null,
    cancel: cancel,
    start: () => backup.exportTo(target!.path, password: choice.password, cancel: cancel),
    afterFinish: target.commit,
  );
  if (outcome.error != null) await _quietly(target.discard);
  if (!context.mounted) return;
  switch (outcome) {
    case (error: final Object e, last: _):
      _report(context, e);
    case (error: null, last: final last):
      showInfo(context, AppLocalizations.of(context).backupExported(last?.files ?? 0));
  }
}

/// Nhập + gộp `.tsubak`: chọn tệp → giải thích cách gộp (+ mật khẩu nếu tệp mã hóa, sai thì hỏi lại) → tiến độ + hủy.
Future<void> importBackup(BuildContext context) async {
  final scope = AppScope.of(context);
  final backup = scope.repository.backup;
  if (backup == null) return;
  final ImportSource? source;
  try {
    source = await scope.platform.backupFiles.chooseImport();
  } on Object catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (source == null) return;
  try {
    final encrypted = await backup.isEncrypted(source.path);
    var wrongPassword = false;
    while (true) {
      if (!context.mounted) return;
      final choice = await showDialog<_Choice>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ImportDialog(encrypted: encrypted, wrongPassword: wrongPassword),
      );
      if (choice == null || !context.mounted) return;
      final cancel = backup.newCancel();
      final outcome = await _runWithProgress(
        context,
        title: AppLocalizations.of(context).backupImportTitle,
        encrypted: encrypted,
        cancel: cancel,
        start: () => backup.importFrom(source!.path, password: choice.password, cancel: cancel),
      );
      if (!context.mounted) return;
      switch (outcome) {
        case (error: ApiError(kind: ApiErrorKind.wrongPassword), last: _):
          wrongPassword = true;
          continue;
        case (error: final Object e, last: _):
          _report(context, e);
        case (error: null, last: final last):
          scope.changes.bump();
          final m = last?.merge ?? const BackupMergeResult(added: 0, updated: 0, kept: 0);
          final l = AppLocalizations.of(context);
          final summary = l.backupImported(m.added, m.updated, m.kept);
          showInfo(context, m.cyclesBroken > 0 ? '$summary. ${l.backupImportedCycles(m.cyclesBroken)}' : summary);
      }
      return;
    }
  } on Object catch (e) {
    if (context.mounted) showError(context, e);
  } finally {
    await _quietly(source.release);
  }
}

Future<void> _quietly(Future<void> Function() f) async {
  try {
    await f();
  } on Object catch (e) {
    debugPrint('dọn tệp sao lưu tạm lỗi: ${e.runtimeType}');
  }
}

void _report(BuildContext context, Object e) {
  if (e is ApiError && e.kind == ApiErrorKind.cancelled) {
    showInfo(context, AppLocalizations.of(context).backupCancelled);
  } else {
    showError(context, e);
  }
}

typedef _Outcome = ({Object? error, BackupProgress? last});

Future<_Outcome> _runWithProgress(
  BuildContext context, {
  required String title,
  required bool encrypted,
  required BackupCancel cancel,
  required Stream<BackupProgress> Function() start,
  Future<void> Function()? afterFinish,
}) async {
  final r = await showDialog<_Outcome>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _ProgressDialog(title: title, encrypted: encrypted, cancel: cancel, start: start, afterFinish: afterFinish),
  );
  return r ?? (error: const ApiError(kind: ApiErrorKind.cancelled, detail: 'đóng hộp tiến độ'), last: null);
}

class _ProgressDialog extends StatefulWidget {
  const _ProgressDialog({
    required this.title,
    required this.encrypted,
    required this.cancel,
    required this.start,
    this.afterFinish,
  });
  final String title;
  final bool encrypted;
  final BackupCancel cancel;
  final Stream<BackupProgress> Function() start;
  final Future<void> Function()? afterFinish;

  @override
  State<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<_ProgressDialog> {
  StreamSubscription<BackupProgress>? _sub;
  BackupProgress? _current;
  BackupProgress? _last;
  bool _saving = false;
  bool _cancelling = false;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _sub = widget.start().listen(
      (e) {
        if (e.finished) {
          _last = e;
        } else if (mounted) {
          setState(() => _current = e);
        }
      },
      onError: (Object e) => _close((error: e, last: null)),
      onDone: _finish,
      cancelOnError: true,
    );
  }

  Future<void> _finish() async {
    if (_closed) return;
    final last = _last;
    if (last == null) {
      _close((
        error: const ApiError(kind: ApiErrorKind.internal, detail: 'luồng sao lưu thiếu sự kiện cuối'),
        last: null,
      ));
      return;
    }
    final after = widget.afterFinish;
    if (after != null) {
      if (mounted) setState(() => _saving = true);
      try {
        await after();
      } on Object catch (e) {
        _close((error: e, last: null));
        return;
      }
    }
    _close((error: null, last: last));
  }

  void _close(_Outcome outcome) {
    if (_closed) return;
    _closed = true;
    if (mounted) Navigator.of(context).pop(outcome);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  String _label(AppLocalizations l) {
    if (_saving) return l.backupStageSave;
    final c = _current;
    if (c == null) return widget.encrypted ? l.backupStageKdf : l.backupStageCollect;
    return switch (c.phase) {
      BackupPhase.collect => l.backupStageCollect,
      BackupPhase.write => l.backupStageWrite,
      BackupPhase.read => l.backupStageRead,
      BackupPhase.merge => l.backupStageMerge,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fraction = _saving ? null : _current?.fraction;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_label(l)),
              const SizedBox(height: TsSpace.s4),
              LinearProgressIndicator(value: fraction),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving || _cancelling
                ? null
                : () {
                    setState(() => _cancelling = true);
                    widget.cancel.cancel();
                  },
            child: Text(l.actionCancel),
          ),
        ],
      ),
    );
  }
}

/// Ô mật khẩu: không gợi ý, không tự sửa, không lưu lịch sử bàn phím.
class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.obscure,
    this.errorText,
    this.suffix,
    this.autofocus = false,
    this.onSubmitted,
    this.newPassword = true,
  });
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final String? errorText;
  final Widget? suffix;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final bool newPassword;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    obscureText: obscure,
    enableSuggestions: false,
    autocorrect: false,
    enableIMEPersonalizedLearning: false,
    keyboardType: TextInputType.visiblePassword,
    autofillHints: [if (newPassword) AutofillHints.newPassword else AutofillHints.password],
    inputFormatters: [LengthLimitingTextInputFormatter(1024)],
    decoration: InputDecoration(labelText: label, errorText: errorText, suffixIcon: suffix),
    onSubmitted: onSubmitted,
  );
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog({required this.minLength});
  final int minLength;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _encrypt = true;
  bool _obscure = true;
  String? _firstError;
  String? _secondError;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Future<void> _setEncrypt(bool on) async {
    if (on) {
      setState(() => _encrypt = true);
      return;
    }
    final l = AppLocalizations.of(context);
    final ok = await confirmDanger(
      context,
      title: l.backupPlainTitle,
      body: l.backupPlainBody,
      action: l.backupPlainConfirm,
    );
    if (!ok || !mounted) return;
    setState(() {
      _encrypt = false;
      _first.clear();
      _second.clear();
      _firstError = null;
      _secondError = null;
    });
  }

  void _submit() {
    if (!_encrypt) {
      Navigator.of(context).pop<_Choice>((password: null));
      return;
    }
    final l = AppLocalizations.of(context);
    final p = _first.text;
    setState(() {
      // Đếm theo điểm mã; lõi đếm lại sau NFKC và từ chối (`WeakPassword`) nếu vẫn thiếu.
      _firstError = p.runes.length < widget.minLength ? l.backupPasswordTooShort(widget.minLength) : null;
      _secondError = _firstError == null && _second.text != p ? l.backupPasswordMismatch : null;
    });
    if (_firstError == null && _secondError == null) Navigator.of(context).pop<_Choice>((password: p));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pal = context.palette;
    final t = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(l.backupExport),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _encrypt,
                title: Text(l.backupEncrypt),
                onChanged: _setEncrypt,
              ),
              if (_encrypt) ...[
                Text(l.backupEncryptBody, style: t.bodySmall?.copyWith(color: pal.textSecondary)),
                const SizedBox(height: TsSpace.s2),
                AutofillGroup(
                  child: Column(
                    children: [
                      _PasswordField(
                        controller: _first,
                        label: l.backupPassword,
                        obscure: _obscure,
                        autofocus: true,
                        errorText: _firstError,
                        suffix: IconButton(
                          tooltip: _obscure ? l.backupPasswordShow : l.backupPasswordHide,
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      const SizedBox(height: TsSpace.s2),
                      _PasswordField(
                        controller: _second,
                        label: l.backupPasswordRepeat,
                        obscure: _obscure,
                        errorText: _secondError,
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                  ),
                ),
              ] else
                Row(
                  children: [
                    Icon(Icons.warning_amber_outlined, color: pal.warning),
                    const SizedBox(width: TsSpace.s2),
                    Expanded(child: Text(l.backupPlainWarning)),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.actionCancel)),
        FilledButton(onPressed: _submit, child: Text(l.backupExportAction)),
      ],
    );
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({required this.encrypted, required this.wrongPassword});
  final bool encrypted;
  final bool wrongPassword;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _c = TextEditingController();
  bool _obscure = true;
  late bool _showError = widget.wrongPassword;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.encrypted) {
      Navigator.of(context).pop<_Choice>((password: null));
      return;
    }
    if (_c.text.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context).pop<_Choice>((password: _c.text));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pal = context.palette;
    final t = Theme.of(context).textTheme;
    final error = _showError ? l.errorWrongPassword : null;
    return AlertDialog(
      title: Text(l.backupImportTitle),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.backupImportExplain, style: t.bodyMedium),
              const SizedBox(height: TsSpace.s4),
              if (widget.encrypted)
                _PasswordField(
                  controller: _c,
                  label: l.backupPassword,
                  obscure: _obscure,
                  autofocus: true,
                  newPassword: false,
                  errorText: error,
                  onSubmitted: (_) => _submit(),
                  suffix: IconButton(
                    tooltip: _obscure ? l.backupPasswordShow : l.backupPasswordHide,
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                )
              else
                Row(
                  children: [
                    Icon(Icons.info_outline, color: pal.textSecondary),
                    const SizedBox(width: TsSpace.s2),
                    Expanded(child: Text(l.backupImportPlain)),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.actionCancel)),
        FilledButton(onPressed: _submit, child: Text(l.backupImportAction)),
      ],
    );
  }
}
