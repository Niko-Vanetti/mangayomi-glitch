// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/modules/manga/detail/providers/state_providers.dart';
import 'package:mangayomi/modules/more/providers/downloaded_only_state_provider.dart';
import 'package:mangayomi/modules/reader_common/providers/chapter_display.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:shiori/shiori.dart';

String _t(BuildContext context, {required String en, required String es}) =>
    Localizations.localeOf(context).languageCode == 'es' ? es : en;

/// Aniyomi's EpisodeSettingsDialog: tabbed Filter / Sort / Display dialog.
Future<void> showAniyomiEpisodeSettingsDialog({
  required BuildContext context,
  required Manga manga,
  required ItemType itemType,
  required bool isLocalArchive,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AniyomiEpisodeSettingsDialog(
      manga: manga,
      itemType: itemType,
      isLocalArchive: isLocalArchive,
    ),
  );
}

class _AniyomiEpisodeSettingsDialog extends ConsumerStatefulWidget {
  const _AniyomiEpisodeSettingsDialog({
    required this.manga,
    required this.itemType,
    required this.isLocalArchive,
  });

  final Manga manga;
  final ItemType itemType;
  final bool isLocalArchive;

  @override
  ConsumerState<_AniyomiEpisodeSettingsDialog> createState() =>
      _AniyomiEpisodeSettingsDialogState();
}

class _AniyomiEpisodeSettingsDialogState
    extends ConsumerState<_AniyomiEpisodeSettingsDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 3,
    vsync: this,
  );

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    final id = widget.manga.id!;
    ref
        .read(chapterFilterDownloadedStateProvider(mangaId: id).notifier)
        .setType(0);
    ref
        .read(chapterFilterUnreadStateProvider(mangaId: id).notifier)
        .setType(0);
    ref
        .read(chapterFilterBookmarkedStateProvider(mangaId: id).notifier)
        .setType(0);
    ref.read(scanlatorsFilterStateProvider(widget.manga).notifier).set([]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TabBar(
                    controller: _tabController,
                    dividerColor: Colors.transparent,
                    tabs: [
                      Tab(text: l10n.filter),
                      Tab(text: l10n.sort),
                      Tab(text: l10n.display),
                    ],
                  ),
                ),
                ShioriMenuButton(
                  tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                  items: [
                    ShioriMenuItem(
                      label: _t(
                        context,
                        en: 'Reset filters',
                        es: 'Restablecer filtros',
                      ),
                      icon: Symbols.restart_alt_rounded,
                      onSelected: _resetFilters,
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 1),
            Flexible(
              child: AnimatedBuilder(
                animation: _tabController,
                builder: (context, _) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: switch (_tabController.index) {
                      0 => _buildFilterPage(context),
                      1 => _buildSortPage(context),
                      _ => _buildDisplayPage(context),
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPage(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final id = widget.manga.id!;
    final downloadedOnly = ref.watch(downloadedOnlyStateProvider);
    final scanlators = ref.watch(scanlatorsFilterStateProvider(widget.manga));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.isLocalArchive)
          _TriStateRow(
            label: l10n.downloaded,
            state: downloadedOnly
                ? 1
                : ref.watch(chapterFilterDownloadedStateProvider(mangaId: id)),
            enabled: !downloadedOnly,
            onTap: () => ref
                .read(
                  chapterFilterDownloadedStateProvider(mangaId: id).notifier,
                )
                .update(),
          ),
        _TriStateRow(
          label: widget.itemType != ItemType.anime
              ? l10n.unread
              : l10n.unwatched,
          state: ref.watch(chapterFilterUnreadStateProvider(mangaId: id)),
          onTap: () => ref
              .read(chapterFilterUnreadStateProvider(mangaId: id).notifier)
              .update(),
        ),
        _TriStateRow(
          label: l10n.bookmarked,
          state: ref.watch(chapterFilterBookmarkedStateProvider(mangaId: id)),
          onTap: () => ref
              .read(chapterFilterBookmarkedStateProvider(mangaId: id).notifier)
              .update(),
        ),
        if (scanlators.$1.isNotEmpty)
          InkWell(
            onTap: () async {
              final shown = await showShioriMultiChoice<String>(
                context,
                title: l10n.filter_scanlator_groups,
                confirmLabel: l10n.filter,
                selected: {
                  for (final g in scanlators.$1)
                    if (!scanlators.$2.contains(g)) g,
                },
                options: [for (final g in scanlators.$1) ShioriChoice(g, g)],
              );
              if (shown == null) return;
              ref.read(scanlatorsFilterStateProvider(widget.manga).notifier).set([
                for (final g in scanlators.$1)
                  if (!shown.contains(g)) g,
              ]);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Symbols.group_rounded,
                    size: 24,
                    color: scanlators.$2.isNotEmpty
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Text(
                      l10n.filter_scanlator_groups,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  if (scanlators.$2.isNotEmpty)
                    Text(
                      '${scanlators.$1.length - scanlators.$2.length} / ${scanlators.$1.length}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSortPage(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final id = widget.manga.id!;
    final scanlators = ref.watch(scanlatorsFilterStateProvider(widget.manga));
    final sortState = ref.watch(sortChapterStateProvider(mangaId: id));
    final reverse = sortState.reverse ?? false;
    final options = <(int, String)>[
      if (scanlators.$1.isNotEmpty) (0, l10n.by_scanlator),
      (
        1,
        widget.itemType != ItemType.anime
            ? l10n.by_chapter_number
            : l10n.by_episode_number,
      ),
      (2, l10n.by_upload_date),
      (3, l10n.by_name),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, label) in options)
          _SortRow(
            label: label,
            selected: sortState.index == index,
            descending: !reverse,
            onTap: () => ref
                .read(sortChapterStateProvider(mangaId: id).notifier)
                .set(index),
          ),
      ],
    );
  }

  Widget _buildDisplayPage(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final byNumber = ref.watch(
      chapterNumberDisplayProvider.select(
        (ids) => ids.contains(widget.manga.id),
      ),
    );
    void set(bool value) => ref
        .read(chapterNumberDisplayProvider.notifier)
        .set(widget.manga.id!, byNumber: value);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RadioRow(
          label: l10n.source_title,
          selected: !byNumber,
          onTap: () => set(false),
        ),
        _RadioRow(
          label: widget.itemType != ItemType.anime
              ? l10n.chapter_number
              : l10n.episode_number,
          selected: byNumber,
          onTap: () => set(true),
        ),
      ],
    );
  }
}

class _TriStateRow extends StatelessWidget {
  const _TriStateRow({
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
    final (IconData icon, Color color, double fill) = switch (state) {
      1 => (Symbols.check_box_rounded, scheme.primary, 1),
      2 => (Symbols.disabled_by_default_rounded, scheme.error, 1),
      _ => (Symbols.check_box_outline_blank_rounded, scheme.onSurfaceVariant, 0),
    };
    return Opacity(
      opacity: enabled ? 1.0 : 0.38,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            children: [
              Icon(icon, fill: fill, size: 24, color: color),
              const SizedBox(width: 24),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortRow extends StatelessWidget {
  const _SortRow({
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
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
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
            const SizedBox(width: 24),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          children: [
            Icon(
              selected
                  ? Symbols.radio_button_checked_rounded
                  : Symbols.radio_button_unchecked_rounded,
              size: 24,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
