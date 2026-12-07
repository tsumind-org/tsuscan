import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/brand_mark.dart';
import '../../ui/widgets/feedback.dart';
import '../annotate/signatures_page.dart';
import '../lock/pin_setup.dart';
import '../ocr/ocr_models_page.dart';
import 'backup_flow.dart';

/// Phiên bản app hiển thị (khớp pubspec `version`).
const appVersion = '26.11.1901';

/// Cài đặt: giao diện, ngôn ngữ, khóa app, giới thiệu.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool? _biometricAvailable;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_biometricAvailable == null) {
      AppScope.of(context).platform.biometric.available().then((v) {
        if (mounted) setState(() => _biometricAvailable = v);
      });
    }
  }

  Future<void> _toggleLock(bool on) async {
    final app = AppScope.of(context);
    try {
      if (on) {
        final pin = await askNewPin(context);
        if (pin != null) await app.lock.setPin(pin);
      } else {
        await app.lock.disable();
      }
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _changePin() async {
    final app = AppScope.of(context);
    final pin = await askNewPin(context);
    if (pin == null) return;
    try {
      await app.lock.setPin(pin);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final s = app.settings;
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(TsSpace.s4, TsSpace.s6, TsSpace.s4, TsSpace.s2),
      child: Text(
        title,
        style: t.titleSmall?.copyWith(color: p.textSecondary, fontWeight: FontWeight.w600),
      ),
    );
    final lockSupported = app.repository.persistent;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(l.navSettings)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.only(bottom: TsSpace.s8),
              children: [
                section(l.settingsAppearance),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: TsSpace.s4),
                  child: SegmentedButton<ThemeChoice>(
                    segments: [
                      ButtonSegment(
                        value: ThemeChoice.light,
                        icon: const Icon(Icons.light_mode_outlined),
                        label: Text(l.settingsThemeLight),
                      ),
                      ButtonSegment(
                        value: ThemeChoice.dark,
                        icon: const Icon(Icons.dark_mode_outlined),
                        label: Text(l.settingsThemeDark),
                      ),
                      ButtonSegment(
                        value: ThemeChoice.system,
                        icon: const Icon(Icons.brightness_auto_outlined),
                        label: Text(l.settingsThemeSystem),
                      ),
                    ],
                    selected: {s.theme},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => s.setTheme(v.first),
                  ),
                ),
                section(l.settingsLanguage),
                RadioGroup<String>(
                  groupValue: s.locale?.languageCode ?? '',
                  onChanged: (v) => s.setLocale(v == null || v.isEmpty ? null : Locale(v)),
                  child: Column(
                    children: [
                      RadioListTile(value: '', title: Text(l.settingsLanguageSystem)),
                      const RadioListTile(value: 'vi', title: Text('Tiếng Việt')),
                      const RadioListTile(value: 'en', title: Text('English')),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.draw_outlined),
                  title: Text(l.signaturesTitle),
                  onTap: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SignaturesPage())),
                ),
                if (lockSupported) ...[
                  section(l.settingsSecurity),
                  SwitchListTile(
                    value: s.lockEnabled,
                    title: Text(l.settingsAppLock),
                    subtitle: Text(l.settingsAppLockBody),
                    onChanged: _toggleLock,
                  ),
                  if (s.lockEnabled) ...[
                    SwitchListTile(
                      value: s.biometricEnabled,
                      title: Text(l.settingsBiometric),
                      subtitle: _biometricAvailable == false ? Text(l.settingsBiometricUnavailable) : null,
                      onChanged: _biometricAvailable == true ? s.setBiometricEnabled : null,
                    ),
                    ListTile(
                      leading: const Icon(Icons.password_outlined),
                      title: Text(l.settingsChangePin),
                      onTap: _changePin,
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.fromLTRB(TsSpace.s4, TsSpace.s2, TsSpace.s4, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.shield_outlined, size: 18, color: p.success),
                        const SizedBox(width: TsSpace.s2),
                        Expanded(child: Text(l.settingsStorageNote, style: t.bodySmall)),
                      ],
                    ),
                  ),
                ],
                if (app.repository.backup != null) ...[
                  section(l.settingsBackup),
                  ListTile(
                    leading: const Icon(Icons.upload_file_outlined),
                    title: Text(l.backupExport),
                    subtitle: Text(l.backupExportBody),
                    onTap: () => exportBackup(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.download_outlined),
                    title: Text(l.backupImport),
                    subtitle: Text(l.backupImportBody),
                    onTap: () => importBackup(context),
                  ),
                ],
                if (app.platform.ocr.supported) ...[
                  section(l.settingsOcr),
                  ListTile(
                    leading: const Icon(Icons.document_scanner_outlined),
                    title: Text(l.settingsOcr),
                    subtitle: _OcrStatus(app: app),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => const OcrModelsScreen()));
                      if (mounted) setState(() {});
                    },
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.auto_awesome_outlined),
                    title: Text(l.settingsAutoOcr),
                    subtitle: Text(l.settingsAutoOcrBody),
                    value: s.autoOcr,
                    onChanged: s.setAutoOcr,
                  ),
                ],
                section(l.settingsAbout),
                ListTile(
                  leading: const BrandMark(size: 40),
                  title: Text(l.appTitle),
                  subtitle: Text('${l.settingsVersion(appVersion, app.platform.coreVersion)}\n${l.settingsLicense}'),
                  isThreeLine: true,
                ),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: Text(l.settingsLicenses),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: l.appTitle,
                    applicationVersion: appVersion,
                    applicationIcon: const BrandMark(size: 64),
                    applicationLegalese: '© TsuMIND · AGPL-3.0-only',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dòng trạng thái mô hình OCR (đã sẵn sàng / dung lượng cần tải).
class _OcrStatus extends StatelessWidget {
  const _OcrStatus({required this.app});
  final AppScope app;

  Future<String> _describe(AppLocalizations l) async {
    final models = await app.platform.ocr.models();
    final required = [
      for (final m in models)
        if (m.required) m,
    ];
    if (required.isNotEmpty && required.every((m) => m.installed)) return l.settingsOcrReady;
    return l.settingsOcrNotReady(formatMegabytes(required.fold(0, (sum, m) => sum + m.sizeBytes)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<String>(future: _describe(l), builder: (context, snap) => Text(snap.data ?? ''));
  }
}
