// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/modules/library/providers/library_source_badge_provider.dart';
import 'package:mangayomi/modules/library/providers/library_state_provider.dart';
import 'package:mangayomi/modules/library/widgets/active_filter_chips.dart';
import 'package:mangayomi/modules/library/widgets/aniyomi_library_prefs.dart';
import 'package:mangayomi/modules/more/providers/downloaded_only_state_provider.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

/// Opens Aniyomi's `AnimeLibrarySettingsDialog` (`TabbedDialog` inside
/// `AdaptiveSheet`): a centred dialog of max 460dp width on desktop.
Future<void> showAniyomiLibrarySettingsDialog({
  required BuildContext context,
  required Settings settings,
  required ItemType itemType,
  required List<Manga> entries,
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (_) => _AniyomiLibrarySettingsDialog(
      settings: settings,
      itemType: itemType,
      entries: entries,
    ),
  );
}

class _AniyomiLibrarySettingsDialog extends StatefulWidget {
  const _AniyomiLibrarySettingsDialog({
    required this.settings,
    required this.itemType,
    required this.entries,
  });

  final Settings settings;
  final ItemType itemType;
  final List<Manga> entries;

  @override
  State<_AniyomiLibrarySettingsDialog> createState() =>
      _AniyomiLibrarySettingsDialogState();
}

class _AniyomiLibrarySettingsDialogState
    extends State<_AniyomiLibrarySettingsDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _controller = TabController(length: 3, vsync: this)
    ..addListener(_onTabChange);

  void _onTabChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onTabChange);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final scheme = Theme.of(context).colorScheme;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    final tabStyle = TextStyle(
      fontFamily: Theme.of(context).textTheme.titleSmall?.fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      height: 20 / 14,
      letterSpacing: 0.1,
    );

    return Dialog(
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 460, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabBar(
              controller: _controller,
              isScrollable: false,
              dividerColor: Colors.transparent,
              labelColor: scheme.primary,
              unselectedLabelColor: scheme.onSurface,
              labelStyle: tabStyle,
              unselectedLabelStyle: tabStyle,
              indicatorSize: TabBarIndicatorSize.label,
              indicator: UnderlineTabIndicator(
                borderSide: BorderSide(color: scheme.primary, width: 3),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(3),
                ),
              ),
              tabs: [
                Tab(height: 48, text: l10n.filter),
                Tab(height: 48, text: l10n.sort),
                Tab(height: 48, text: l10n.display),
              ],
            ),
            Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: switch (_controller.index) {
                    0 => _AniyomiFilterTab(
                      itemType: widget.itemType,
                      settings: widget.settings,
                      entries: widget.entries,
                    ),
                    1 => _AniyomiSortTab(
                      itemType: widget.itemType,
                      settings: widget.settings,
                    ),
                    _ => _AniyomiDisplayTab(
                      itemType: widget.itemType,
                      settings: widget.settings,
                    ),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Filter Tab ───────────────────────────────────────────────────────────────

class _AniyomiFilterTab extends ConsumerWidget {
  const _AniyomiFilterTab({
    required this.itemType,
    required this.settings,
    required this.entries,
  });

  final ItemType itemType;
  final Settings settings;
  final List<Manga> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    final downloadedOnly = ref.watch(downloadedOnlyStateProvider);
    final downloadedState = ref.watch(
      mangaFilterDownloadedStateProvider(
        itemType: itemType,
        mangaList: entries,
        settings: settings,
      ),
    );
    final unreadState = ref.watch(
      mangaFilterUnreadStateProvider(
        itemType: itemType,
        mangaList: entries,
        settings: settings,
      ),
    );
    final startedState = ref.watch(
      mangaFilterStartedStateProvider(
        itemType: itemType,
        mangaList: entries,
        settings: settings,
      ),
    );
    final bookmarkedState = ref.watch(
      mangaFilterBookmarkedStateProvider(
        itemType: itemType,
        mangaList: entries,
        settings: settings,
      ),
    );
    final completedState = ref.watch(
      mangaFilterCompletedStateProvider(
        itemType: itemType,
        mangaList: entries,
        settings: settings,
      ),
    );
    final trackingState = ref.watch(
      mangaFilterTrackingStateProvider(
        itemType: itemType,
        mangaList: entries,
        settings: settings,
      ),
    );
    final sources = ref.watch(
      mangaFilterSourceStateProvider(
        mangaList: entries,
        itemType: itemType,
        settings: settings,
      ),
    );
    final sourceFilterTitle =
        '${l10n.filter} '
        '${switch (itemType) {
          ItemType.manga => l10n.manga_extensions,
          ItemType.anime => l10n.anime_extensions,
          _ => l10n.novel_extensions,
        }}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AniyomiTriStateRow(
          label: l10n.downloaded,
          state: downloadedOnly ? 1 : downloadedState,
          enabled: !downloadedOnly,
          onTap: () => ref
              .read(
                mangaFilterDownloadedStateProvider(
                  itemType: itemType,
                  mangaList: entries,
                  settings: settings,
                ).notifier,
              )
              .update(),
        ),
        _AniyomiTriStateRow(
          label: itemType != ItemType.anime ? l10n.unread : l10n.unwatched,
          state: unreadState,
          onTap: () => ref
              .read(
                mangaFilterUnreadStateProvider(
                  itemType: itemType,
                  mangaList: entries,
                  settings: settings,
                ).notifier,
              )
              .update(),
        ),
        _AniyomiTriStateRow(
          label: l10n.started,
          state: startedState,
          onTap: () => ref
              .read(
                mangaFilterStartedStateProvider(
                  itemType: itemType,
                  mangaList: entries,
                  settings: settings,
                ).notifier,
              )
              .update(),
        ),
        _AniyomiTriStateRow(
          label: l10n.bookmarked,
          state: bookmarkedState,
          onTap: () => ref
              .read(
                mangaFilterBookmarkedStateProvider(
                  itemType: itemType,
                  mangaList: entries,
                  settings: settings,
                ).notifier,
              )
              .update(),
        ),
        _AniyomiTriStateRow(
          label: l10n.completed,
          state: completedState,
          onTap: () => ref
              .read(
                mangaFilterCompletedStateProvider(
                  itemType: itemType,
                  mangaList: entries,
                  settings: settings,
                ).notifier,
              )
              .update(),
        ),
        _AniyomiTriStateRow(
          label: l10n.tracked,
          state: trackingState,
          onTap: () => ref
              .read(
                mangaFilterTrackingStateProvider(
                  itemType: itemType,
                  mangaList: entries,
                  settings: settings,
                ).notifier,
              )
              .update(),
        ),
        if (sources.$1.length > 1 || sources.$2.isNotEmpty)
          _AniyomiIconRow(
            icon: Symbols.filter_list_rounded,
            label: sourceFilterTitle,
            subtitle: sources.$2.isEmpty ? null : sources.$2.join(', '),
            onTap: () async {
              final picked = await showShioriMultiChoice<String>(
                context,
                title: sourceFilterTitle,
                confirmLabel: l10n.filter,
                selected: sources.$2.toSet(),
                options: [for (final s in sources.$1) ShioriChoice(s, s)],
              );
              if (picked == null) return;
              ref
                  .read(
                    mangaFilterSourceStateProvider(
                      mangaList: entries,
                      itemType: itemType,
                      settings: settings,
                    ).notifier,
                  )
                  .set(picked.toList());
            },
          ),
      ],
    );
  }
}

// ─── Sort Tab ─────────────────────────────────────────────────────────────────

class _AniyomiSortTab extends ConsumerWidget {
  const _AniyomiSortTab({required this.itemType, required this.settings});

  final ItemType itemType;
  final Settings settings;

  // Aniyomi sort order mapped onto Mangayomi's persisted sort indices.
  static const _sortOrder = [0, 4, 1, 2, 3, 5, 6];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    final sortState = ref.watch(
      sortLibraryMangaStateProvider(itemType: itemType, settings: settings),
    );
    final reverse = sortState.reverse ?? false;
    final activeIndex = sortState.index ?? 0;

    String labelFor(int index) => switch (index) {
      0 => l10n.alphabetically,
      1 => itemType != ItemType.anime ? l10n.last_read : l10n.last_watched,
      2 => l10n.last_update_check,
      3 => itemType != ItemType.anime ? l10n.unread_count : l10n.unwatched_count,
      4 =>
        itemType != ItemType.anime ? l10n.total_chapters : l10n.total_episodes,
      5 =>
        itemType != ItemType.anime ? l10n.latest_chapter : l10n.latest_episode,
      _ => l10n.date_added,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final sortIndex in _sortOrder)
          _AniyomiSortRow(
            label: labelFor(sortIndex),
            selected: activeIndex == sortIndex,
            descending: reverse,
            onTap: () => ref
                .read(
                  sortLibraryMangaStateProvider(
                    itemType: itemType,
                    settings: settings,
                  ).notifier,
                )
                .set(sortIndex),
          ),
      ],
    );
  }
}

// ─── Display Tab ──────────────────────────────────────────────────────────────

class _AniyomiDisplayTab extends ConsumerWidget {
  const _AniyomiDisplayTab({required this.itemType, required this.settings});

  final ItemType itemType;
  final Settings settings;

  static const _displayOrder = [
    DisplayType.compactGrid,
    DisplayType.comfortableGrid,
    DisplayType.coverOnlyGrid,
    DisplayType.list,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    final scheme = Theme.of(context).colorScheme;
    final display = ref.watch(
      libraryDisplayTypeStateProvider(itemType: itemType, settings: settings),
    );
    final displayNotifier = ref.read(
      libraryDisplayTypeStateProvider(
        itemType: itemType,
        settings: settings,
      ).notifier,
    );
    final gridSize =
        ref.watch(libraryGridSizeStateProvider(itemType: itemType)) ?? 0;
    final gridSizeNotifier = ref.read(
      libraryGridSizeStateProvider(itemType: itemType).notifier,
    );
    final downloadedChapter = ref.watch(
      libraryDownloadedChaptersStateProvider(
        itemType: itemType,
        settings: settings,
      ),
    );
    final localSource = ref.watch(
      libraryLocalSourceStateProvider(itemType: itemType, settings: settings),
    );
    final language = ref.watch(
      libraryLanguageStateProvider(itemType: itemType, settings: settings),
    );
    final continueReaderBtn = ref.watch(
      libraryShowContinueReadingButtonStateProvider(
        itemType: itemType,
        settings: settings,
      ),
    );
    final sourceBadge = ref.watch(librarySourceBadgeProvider);
    final storedShowCategoryTabs = ref.watch(
      libraryShowCategoryTabsStateProvider(
        itemType: itemType,
        settings: settings,
      ),
    );
    final showCategoryTabs = resolveAniyomiShowCategoryTabs(
      ref,
      itemType: itemType,
      storedShowCategoryTabs: storedShowCategoryTabs,
    );
    final showNumbersOfItems = ref.watch(
      libraryShowNumbersOfItemsStateProvider(
        itemType: itemType,
        settings: settings,
      ),
    );
    final showActiveFilters = ref.watch(activeFilterChipsProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AniyomiHeadingItem(l10n.display_mode),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in _displayOrder)
                FilterChip(
                  label: Text(
                    displayNotifier.getLibraryDisplayTypeName(mode, context),
                  ),
                  selected: mode == display,
                  showCheckmark: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  onSelected: (_) =>
                      displayNotifier.setLibraryDisplayType(mode),
                ),
            ],
          ),
        ),
        if (display != DisplayType.list)
          _AniyomiSliderItem(
            label: aniyomiTr(
              context,
              en: 'Items per row',
              es: 'Elementos por fila',
            ),
            value: gridSize.clamp(0, 10),
            max: 10,
            valueText: gridSize > 0
                ? '$gridSize'
                : aniyomiTr(context, en: 'Auto', es: 'Automático'),
            pillColor: scheme.surfaceContainerHighest,
            onChanged: (v) => gridSizeNotifier.set(v),
            onChangeEnd: (v) => gridSizeNotifier.set(v, end: true),
          ),
        _AniyomiHeadingItem(
          aniyomiTr(context, en: 'Overlay', es: 'Superposición'),
        ),
        _AniyomiCheckboxRow(
          label: itemType != ItemType.anime
              ? l10n.downloaded_chapters
              : l10n.downloaded_episodes,
          checked: downloadedChapter,
          onTap: () => ref
              .read(
                libraryDownloadedChaptersStateProvider(
                  itemType: itemType,
                  settings: settings,
                ).notifier,
              )
              .set(!downloadedChapter),
        ),
        _AniyomiCheckboxRow(
          label: l10n.local_source,
          checked: localSource,
          onTap: () => ref
              .read(
                libraryLocalSourceStateProvider(
                  itemType: itemType,
                  settings: settings,
                ).notifier,
              )
              .set(!localSource),
        ),
        _AniyomiCheckboxRow(
          label: l10n.language,
          checked: language,
          onTap: () => ref
              .read(
                libraryLanguageStateProvider(
                  itemType: itemType,
                  settings: settings,
                ).notifier,
              )
              .set(!language),
        ),
        _AniyomiCheckboxRow(
          label: itemType != ItemType.anime
              ? l10n.show_continue_reading_buttons
              : l10n.show_continue_watching_buttons,
          checked: continueReaderBtn,
          onTap: () => ref
              .read(
                libraryShowContinueReadingButtonStateProvider(
                  itemType: itemType,
                  settings: settings,
                ).notifier,
              )
              .set(!continueReaderBtn),
        ),
        _AniyomiCheckboxRow(
          label: l10n.source,
          checked: sourceBadge,
          onTap: () =>
              ref.read(librarySourceBadgeProvider.notifier).set(!sourceBadge),
        ),
        _AniyomiHeadingItem(l10n.tabs),
        _AniyomiCheckboxRow(
          label: l10n.show_category_tabs,
          checked: showCategoryTabs,
          onTap: () {
            final next = !showCategoryTabs;
            ref
                .read(aniyomiCategoryTabsOverrideProvider.notifier)
                .setExplicit(itemType, next);
            ref
                .read(
                  libraryShowCategoryTabsStateProvider(
                    itemType: itemType,
                    settings: settings,
                  ).notifier,
                )
                .set(next);
          },
        ),
        _AniyomiCheckboxRow(
          label: l10n.show_numbers_of_items,
          checked: showNumbersOfItems,
          onTap: () => ref
              .read(
                libraryShowNumbersOfItemsStateProvider(
                  itemType: itemType,
                  settings: settings,
                ).notifier,
              )
              .set(!showNumbersOfItems),
        ),
        _AniyomiCheckboxRow(
          label: l10n.show_active_filters,
          checked: showActiveFilters,
          onTap: () => ref
              .read(activeFilterChipsProvider.notifier)
              .set(!showActiveFilters),
        ),
      ],
    );
  }
}

// ─── Aniyomi SettingsItems primitives ─────────────────────────────────────────

class _AniyomiHeadingItem extends StatelessWidget {
  const _AniyomiHeadingItem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: (body ?? const TextStyle(fontSize: 14)).copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AniyomiTriStateRow extends StatelessWidget {
  const _AniyomiTriStateRow({
    required this.label,
    required this.state,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final int state;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final alpha = enabled ? 1.0 : 0.38;
    final icon = switch (state) {
      1 => Symbols.check_box_rounded,
      2 => Symbols.disabled_by_default_rounded,
      _ => Symbols.check_box_outline_blank_rounded,
    };
    final iconColor = (!enabled || state == 0)
        ? scheme.onSurfaceVariant.withValues(alpha: alpha)
        : scheme.primary;
    final body = Theme.of(context).textTheme.bodyMedium;

    return InkWell(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          spacing: 24,
          children: [
            Icon(
              icon,
              fill: state == 0 ? 0 : 1,
              size: 24,
              color: iconColor,
            ),
            Expanded(
              child: Text(
                label,
                style: (body ?? const TextStyle(fontSize: 14)).copyWith(
                  color: scheme.onSurface.withValues(alpha: alpha),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AniyomiSortRow extends StatelessWidget {
  const _AniyomiSortRow({
    required this.label,
    required this.selected,
    required this.descending,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool descending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = Theme.of(context).textTheme.bodyMedium;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          spacing: 24,
          children: [
            SizedBox.square(
              dimension: 24,
              child: selected
                  ? Icon(
                      descending
                          ? Symbols.arrow_downward_rounded
                          : Symbols.arrow_upward_rounded,
                      size: 24,
                      color: scheme.primary,
                    )
                  : null,
            ),
            Expanded(
              child: Text(
                label,
                style: (body ?? const TextStyle(fontSize: 14)).copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AniyomiCheckboxRow extends StatelessWidget {
  const _AniyomiCheckboxRow({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = Theme.of(context).textTheme.bodyMedium;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          spacing: 24,
          children: [
            SizedBox.square(
              dimension: 24,
              child: IgnorePointer(
                child: Checkbox(
                  value: checked,
                  onChanged: (_) {},
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            Expanded(
              child: Text(
                label,
                style: (body ?? const TextStyle(fontSize: 14)).copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AniyomiIconRow extends StatelessWidget {
  const _AniyomiIconRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = Theme.of(context).textTheme.bodyMedium;
    final small = Theme.of(context).textTheme.bodySmall;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          spacing: 24,
          children: [
            Icon(icon, size: 24, color: scheme.primary),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: (body ?? const TextStyle(fontSize: 14)).copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (small ?? const TextStyle(fontSize: 12)).copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AniyomiSliderItem extends StatelessWidget {
  const _AniyomiSliderItem({
    required this.label,
    required this.value,
    required this.max,
    required this.valueText,
    required this.pillColor,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final int value;
  final int max;
  final String valueText;
  final Color pillColor;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = Theme.of(context).textTheme.bodyMedium;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: (body ?? const TextStyle(fontSize: 14)).copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: pillColor,
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  child: Text(
                    valueText,
                    maxLines: 1,
                    style: (body ?? const TextStyle(fontSize: 14)).copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Slider(
            value: value.toDouble().clamp(0, max.toDouble()),
            min: 0,
            max: max.toDouble(),
            divisions: max,
            onChanged: (v) => onChanged(v.round()),
            onChangeEnd: (v) => onChangeEnd(v.round()),
          ),
        ],
      ),
    );
  }
}
