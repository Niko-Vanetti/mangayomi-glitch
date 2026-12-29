import 'dart:io';
import 'dart:math' show min;

import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi/modules/main_view/providers/tv_mode_provider.dart';
import 'package:mangayomi/modules/more/about/about_screen.dart';
import 'package:mangayomi/modules/more/about/providers/get_package_info.dart';
import 'package:mangayomi/modules/more/data_and_storage/data_and_storage.dart';
import 'package:mangayomi/modules/more/settings/appearance/appearance_screen.dart';
import 'package:mangayomi/modules/more/settings/browse/browse_screen.dart';
import 'package:mangayomi/modules/more/settings/downloads/downloads_screen.dart';
import 'package:mangayomi/modules/more/settings/general/general_screen.dart';
import 'package:mangayomi/modules/more/settings/keyboard_shortcuts/keyboard_shortcuts_screen.dart';
import 'package:mangayomi/modules/more/settings/player/player_overview_screen.dart';
import 'package:mangayomi/modules/more/settings/reader/novel_reader_screen.dart';
import 'package:mangayomi/modules/more/settings/reader/reader_screen.dart';
import 'package:mangayomi/modules/more/settings/security/security_screen.dart';
import 'package:mangayomi/modules/more/settings/settings_search.dart';
import 'package:mangayomi/modules/more/settings/sync/sync.dart';
import 'package:mangayomi/modules/more/settings/track/track.dart';
import 'package:mangayomi/modules/more/widgets/list_tile_widget.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/providers/reader_state_provider.dart';
import 'package:mangayomi/utils/platform_utils.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _selectedKey = 'appearance';

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    if (aniyomiUi) return _buildAniyomiSettings(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        actions: [
          IconButton(
            tooltip: l10n.search_settings,
            onPressed: () => showSearch(
              context: context,
              delegate: SettingsSearchDelegate(l10n),
            ),
            icon: const Icon(Symbols.search_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: pageInsets(context),
        child: Column(
          children: [
            ShioriSettingsGroup(
              title: l10n.group_app,
              children: [
                ListTileWidget(
                  autofocus: isTv,
                  title: l10n.general,
                  subtitle: l10n.settings_general_summary,
                  icon: Symbols.tune_rounded,
                  onTap: () => context.push('/general'),
                ),
                ListTileWidget(
                  title: l10n.appearance,
                  subtitle: l10n.settings_appearance_summary,
                  icon: Symbols.palette_rounded,
                  onTap: () => context.push('/appearance'),
                ),
                if (!Platform.isLinux)
                  ListTileWidget(
                    title: l10n.security,
                    subtitle: l10n.settings_security_summary,
                    icon: Symbols.security_rounded,
                    onTap: () => context.push('/security'),
                  ),
              ],
            ),
            // The readers and the player follow the libraries shown: one
            // that is hidden takes its settings with it. The anime-only TV
            // layout drops the readers and keeps the player (#1069).
            Consumer(
              builder: (context, ref, _) {
                final animeOnly = ref.watch(animeOnlyTvModeProvider);
                final hiddenItems = ref.watch(hideItemsStateProvider);
                return ShioriSettingsGroup(
                  title: l10n.group_reading_watching,
                  children: [
                    if (!animeOnly && !hiddenItems.contains("/MangaLibrary"))
                      ListTileWidget(
                        title: l10n.reader,
                        subtitle: l10n.reader_subtitle,
                        icon: Symbols.chrome_reader_mode_rounded,
                        onTap: () => context.push('/readerMode'),
                      ),
                    if (!animeOnly && !hiddenItems.contains("/NovelLibrary"))
                      ListTileWidget(
                        title: l10n.novel_reader,
                        subtitle: l10n.settings_novel_reader_summary,
                        icon: Symbols.menu_book_rounded,
                        onTap: () => context.push('/novelReaderMode'),
                      ),
                    if (!hiddenItems.contains("/AnimeLibrary"))
                      ListTileWidget(
                        title: l10n.player,
                        subtitle: l10n.settings_player_summary,
                        icon: Symbols.play_circle_rounded,
                        onTap: () => context.push('/playerOverview'),
                      ),
                    // Where a keyboard can be found, its keys.
                    if (isDesktop)
                      ListTileWidget(
                        title: l10n.keyboard_shortcuts,
                        subtitle: l10n.settings_keyboard_shortcuts_summary,
                        icon: Symbols.keyboard_rounded,
                        onTap: () => context.push('/keyboardShortcuts'),
                      ),
                    ListTileWidget(
                      title: l10n.downloads,
                      subtitle: l10n.settings_downloads_summary,
                      icon: Symbols.download_rounded,
                      onTap: () => context.push('/downloads'),
                    ),
                  ],
                );
              },
            ),
            ShioriSettingsGroup(
              title: l10n.group_sources_services,
              children: [
                ListTileWidget(
                  title: l10n.browse,
                  subtitle: l10n.settings_browse_summary,
                  icon: Symbols.explore_rounded,
                  onTap: () => context.push('/browseS'),
                ),
                ListTileWidget(
                  title: l10n.tracking,
                  subtitle: l10n.settings_tracking_summary,
                  icon: Symbols.sync_rounded,
                  onTap: () => context.push('/track'),
                ),
                ListTileWidget(
                  title: l10n.syncing,
                  subtitle: l10n.settings_syncing_summary,
                  icon: Symbols.cloud_sync_rounded,
                  onTap: () => context.push('/sync'),
                ),
              ],
            ),
            ShioriSettingsGroup(
              children: [
                ListTileWidget(
                  title: l10n.about,
                  subtitle: l10n.settings_about_summary,
                  icon: Symbols.info_rounded,
                  onTap: () => context.push('/about'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Aniyomi's getPalerSurface(): shifts surface HSL lightness by -0.05 (dark)
  /// or +0.02 (light) for the two-pane navigation rail.
  Color _palerSurface(BuildContext context) {
    final theme = Theme.of(context);
    final hsl = HSLColor.fromColor(theme.colorScheme.surface);
    final delta = theme.brightness == Brightness.dark ? -0.05 : 0.02;
    return hsl.withLightness((hsl.lightness + delta).clamp(0.0, 1.0)).toColor();
  }

  /// Aniyomi's SettingsMainScreen: flat list on narrow windows, two-pane
  /// split with paler left rail and pill selection on wide windows.
  Widget _buildAniyomiSettings(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final animeOnly = ref.watch(animeOnlyTvModeProvider);
    final hiddenItems = ref.watch(hideItemsStateProvider);
    final pkgInfo = ref.watch(getPackageInfoProvider).asData?.value;
    final aboutSubtitle = pkgInfo != null
        ? '${pkgInfo.appName} ${pkgInfo.version}'
        : l10n.settings_about_summary;

    final items = <_AniyomiSettingsItem>[
      _AniyomiSettingsItem(
        key: 'appearance',
        title: l10n.appearance,
        subtitle: l10n.settings_appearance_summary,
        icon: Symbols.palette_rounded,
        route: '/appearance',
        builder: () => const AppearanceScreen(),
      ),
      _AniyomiSettingsItem(
        key: 'general',
        title: l10n.general,
        subtitle: l10n.settings_general_summary,
        icon: Symbols.tune_rounded,
        route: '/general',
        builder: () => const GeneralScreen(),
      ),
      if (!animeOnly && !hiddenItems.contains('/MangaLibrary'))
        _AniyomiSettingsItem(
          key: 'reader',
          title: l10n.reader,
          subtitle: l10n.reader_subtitle,
          icon: Symbols.chrome_reader_mode_rounded,
          route: '/readerMode',
          builder: () => const ReaderScreen(),
        ),
      if (!animeOnly && !hiddenItems.contains('/NovelLibrary'))
        _AniyomiSettingsItem(
          key: 'novelReader',
          title: l10n.novel_reader,
          subtitle: l10n.settings_novel_reader_summary,
          icon: Symbols.menu_book_rounded,
          route: '/novelReaderMode',
          builder: () => const NovelReaderScreen(),
        ),
      if (!hiddenItems.contains('/AnimeLibrary'))
        _AniyomiSettingsItem(
          key: 'player',
          title: l10n.player,
          subtitle: l10n.settings_player_summary,
          icon: Symbols.video_settings_rounded,
          route: '/playerOverview',
          builder: () => const PlayerOverviewScreen(),
        ),
      if (isDesktop)
        _AniyomiSettingsItem(
          key: 'keyboard',
          title: l10n.keyboard_shortcuts,
          subtitle: l10n.settings_keyboard_shortcuts_summary,
          icon: Symbols.keyboard_rounded,
          route: '/keyboardShortcuts',
          builder: () => const KeyboardShortcutsScreen(),
        ),
      _AniyomiSettingsItem(
        key: 'downloads',
        title: l10n.downloads,
        subtitle: l10n.settings_downloads_summary,
        icon: Symbols.download_rounded,
        route: '/downloads',
        builder: () => const DownloadsScreen(),
      ),
      _AniyomiSettingsItem(
        key: 'tracking',
        title: l10n.tracking,
        subtitle: l10n.settings_tracking_summary,
        icon: Symbols.sync_rounded,
        route: '/track',
        builder: () => const TrackScreen(),
      ),
      _AniyomiSettingsItem(
        key: 'syncing',
        title: l10n.syncing,
        subtitle: l10n.settings_syncing_summary,
        icon: Symbols.cloud_sync_rounded,
        route: '/sync',
        builder: () => const SyncScreen(),
      ),
      _AniyomiSettingsItem(
        key: 'browse',
        title: l10n.browse,
        subtitle: l10n.settings_browse_summary,
        icon: Symbols.explore_rounded,
        route: '/browseS',
        builder: () => const BrowseSScreen(),
      ),
      _AniyomiSettingsItem(
        key: 'data',
        title: l10n.data_and_storage,
        subtitle: l10n.backup_and_restore,
        icon: Symbols.storage_rounded,
        route: '/dataAndStorage',
        builder: () => const DataAndStorage(),
      ),
      if (!Platform.isLinux)
        _AniyomiSettingsItem(
          key: 'security',
          title: l10n.security,
          subtitle: l10n.settings_security_summary,
          icon: Symbols.security_rounded,
          route: '/security',
          builder: () => const SecurityScreen(),
        ),
      _AniyomiSettingsItem(
        key: 'about',
        title: l10n.about,
        subtitle: aboutSubtitle,
        icon: Symbols.info_rounded,
        route: '/about',
        builder: () => const AboutScreen(),
      ),
    ];

    final width = MediaQuery.sizeOf(context).width;
    final twoPane = width >= 700;
    final scheme = Theme.of(context).colorScheme;
    final containerColor = twoPane ? _palerSurface(context) : scheme.surface;

    final selected = items.firstWhere(
      (i) => i.key == _selectedKey,
      orElse: () => items.first,
    );

    final listPane = Scaffold(
      backgroundColor: containerColor,
      appBar: AppBar(
        backgroundColor: containerColor,
        title: Text(l10n.settings),
        actions: [
          IconButton(
            tooltip: l10n.search_settings,
            onPressed: () => showSearch(
              context: context,
              delegate: SettingsSearchDelegate(l10n),
            ),
            icon: const Icon(Symbols.search_rounded),
          ),
        ],
      ),
      body: ListView.builder(
        padding: pageInsets(context),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final isSelected = twoPane && item.key == selected.key;
          final row = ListTileWidget(
            title: item.title,
            subtitle: item.subtitle,
            icon: item.icon,
            onTap: () {
              if (twoPane) {
                setState(() => _selectedKey = item.key);
              } else {
                context.push(item.route);
              }
            },
          );
          if (!twoPane) return row;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ClipRRect(
              // shiori: Aniyomi's own value, for its desktop look
              borderRadius: BorderRadius.circular(24),
              child: Material(
                color: isSelected
                    ? scheme.surfaceContainerHighest
                    : Colors.transparent,
                child: row,
              ),
            ),
          );
        },
      ),
    );

    if (!twoPane) return listPane;

    final leftWidth = min(width * 0.36, 360.0).clamp(280.0, 360.0);
    return Row(
      children: [
        SizedBox(width: leftWidth, child: listPane),
        Expanded(
          // Nested Navigator keeps right-pane AppBars without a back button
          // while GoRouter sub-pushes still resolve against the root router.
          child: Navigator(
            key: ValueKey(selected.key),
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
              pageBuilder: (_, _, _) => selected.builder(),
            ),
          ),
        ),
      ],
    );
  }
}

class _AniyomiSettingsItem {
  const _AniyomiSettingsItem({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.builder,
  });

  final String key;
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Widget Function() builder;
}
