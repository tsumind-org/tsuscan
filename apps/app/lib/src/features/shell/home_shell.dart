import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_scope.dart';
import '../../services/update_gate.dart';
import '../../ui/theme/app_theme.dart';
import '../library/document_page.dart';
import '../library/library_page.dart';
import '../scan/scan_page.dart';
import '../search/search_page.dart';
import '../settings/settings_page.dart';
import '../update/update_lock.dart';

/// Khung 4 mục: Tài liệu · Quét · Tìm kiếm · Cài đặt. Hẹp: thanh dưới; rộng (≥ 840): thanh bên.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // Mỗi mục giữ Navigator riêng để mở tài liệu không mất thanh điều hướng.
  final _keys = List.generate(4, (_) => GlobalKey<NavigatorState>());

  static const _pages = <Widget>[LibraryPage(), ScanPage(), SearchPage(), SettingsPage()];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = AppScope.maybeOf(context)?.settings;
    if (settings == null || _restored) return;
    _restored = true;
    // Lần mở đầu sau cập nhật: về đúng mục đang mở lúc giao gói cho trình cài (`resume_route`).
    _index = settings.takeResumeTab(_pages.length) ?? _index;
    settings.currentTab = _index;
    final doc = settings.takeResumeDocument();
    if (doc != null) WidgetsBinding.instance.addPostFrameCallback((_) => _resumeDocument(doc));
  }

  /// Mở lại tài liệu đang xem lúc cập nhật (APP_INTEGRITY.md 2.7.2) - chỉ khi còn (đã xoá/không đọc được ⇒ ở lại mục).
  Future<void> _resumeDocument(String id) async {
    final app = AppScope.maybeOf(context);
    if (app == null) return;
    try {
      await app.repository.document(id);
    } on Object {
      return;
    }
    if (!mounted) return;
    unawaited(_keys[_index].currentState?.push(MaterialPageRoute<void>(builder: (_) => DocumentScreen(documentId: id))));
  }

  bool _restored = false;

  void _select(int i) {
    if (i == _index) {
      _keys[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _index = i);
      AppScope.maybeOf(context)?.settings.currentTab = i;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final items = [
      (Icons.folder_copy_outlined, Icons.folder_copy, l.navLibrary),
      (Icons.document_scanner_outlined, Icons.document_scanner, l.navScan),
      (Icons.search, Icons.search, l.navSearch),
      (Icons.settings_outlined, Icons.settings, l.navSettings),
    ];
    // Huy hiệu "bản cũ" (`APP_INTEGRITY.md` 2.6) gắn ở mục Cài đặt: chấm than vàng/đỏ, có nhãn trợ năng.
    final badge = UpdateGateScope.badgeOf(context);
    Widget icon(int i, IconData data) => i == 3 && badge != UpdateBadge.none
        ? Badge(
            backgroundColor: Colors.transparent,
            padding: EdgeInsets.zero,
            offset: const Offset(8, -8),
            label: UpdateBadgeIcon(badge: badge, size: 16),
            child: Icon(data),
          )
        : Icon(data);
    final stack = IndexedStack(
      index: _index,
      children: [
        for (var i = 0; i < 4; i++)
          HeroControllerScope.none(
            child: Navigator(
              key: _keys[i],
              onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _pages[i]),
            ),
          ),
      ],
    );
    final body = NavigatorPopHandler(onPopWithResult: (_) => _keys[_index].currentState?.maybePop(), child: stack);
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 840) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final (i, (normal, selected, label)) in items.indexed)
                      NavigationRailDestination(
                        icon: icon(i, normal),
                        selectedIcon: icon(i, selected),
                        label: Text(label),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: p.border),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: [
              for (final (i, (normal, selected, label)) in items.indexed)
                NavigationDestination(icon: icon(i, normal), selectedIcon: icon(i, selected), label: label),
            ],
          ),
        );
      },
    );
  }
}
