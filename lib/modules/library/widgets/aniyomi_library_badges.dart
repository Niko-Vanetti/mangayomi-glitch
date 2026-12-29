// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/glitch/modules/library/providers/library_counts_glitch.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

final Map<int, ({int unread, int downloaded})> _aniyomiBadgeCache = {};

({int unread, int downloaded}) _watchEntryCounts(
  WidgetRef ref,
  Manga entry,
  Settings settings,
  bool showDownloaded,
) {
  final id = entry.id;
  final selected = ref.watch(
    libraryCountsGlitchProvider.select((value) {
      final counts = value.asData?.value;
      if (counts == null) return null;
      final entryCounts = counts.of(id);
      return (
        unread: entryCounts.unread(scanlatorFilterGlitch(settings, id)),
        downloaded: showDownloaded ? entryCounts.downloaded : 0,
      );
    }),
  );
  if (selected == null) {
    final cached = id == null ? null : _aniyomiBadgeCache[id];
    return (
      unread: cached?.unread ?? 0,
      downloaded: showDownloaded ? (cached?.downloaded ?? 0) : 0,
    );
  }
  if (id != null) {
    _aniyomiBadgeCache[id] = selected;
    if (_aniyomiBadgeCache.length > 512) {
      _aniyomiBadgeCache.remove(_aniyomiBadgeCache.keys.first);
    }
  }
  return selected;
}

/// Joined 4dp-rounded badge strip matching Aniyomi's `BadgeGroup`.
class AniyomiBadgeGroup extends StatelessWidget {
  const AniyomiBadgeGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// Single text badge matching Aniyomi's `Badge(text = ...)`:
/// `padding(horizontal = 3.dp, vertical = 1.dp)`, `bodySmall` medium.
class AniyomiTextBadge extends StatelessWidget {
  const AniyomiTextBadge({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String text;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final bodySmall = Theme.of(context).textTheme.bodySmall;
    return DecoratedBox(
      decoration: BoxDecoration(color: backgroundColor),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (bodySmall ?? const TextStyle(fontSize: 12, height: 16 / 12))
              .copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w500,
              ),
        ),
      ),
    );
  }
}

/// Single icon badge matching Aniyomi's `Badge(imageVector = ...)` for local
/// entries (`Icons.Outlined.Folder` sized to `bodySmall.fontSize`).
class AniyomiIconBadge extends StatelessWidget {
  const AniyomiIconBadge({
    super.key,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final bodySmall = Theme.of(context).textTheme.bodySmall;
    final fontSize = bodySmall?.fontSize ?? 12.0;
    final lineHeight = fontSize * (bodySmall?.height ?? (16 / 12));
    return DecoratedBox(
      decoration: BoxDecoration(color: backgroundColor),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        child: SizedBox(
          height: lineHeight,
          child: Center(
            child: Icon(
              icon,
              size: fontSize,
              fill: 0,
              color: foregroundColor,
            ),
          ),
        ),
      ),
    );
  }
}

/// Top-start badges on an Aniyomi grid cover: Downloads + Unviewed/Unread.
class AniyomiCoverStartBadges extends ConsumerWidget {
  const AniyomiCoverStartBadges({
    super.key,
    required this.entry,
    required this.showDownloaded,
    required this.settings,
  });

  final Manga entry;
  final bool showDownloaded;
  final Settings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = _watchEntryCounts(ref, entry, settings, showDownloaded);
    if (counts.downloaded == 0 && counts.unread == 0) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return AniyomiBadgeGroup(
      children: [
        if (counts.downloaded > 0)
          AniyomiTextBadge(
            text: '${counts.downloaded}',
            backgroundColor: scheme.tertiary,
            foregroundColor: scheme.onTertiary,
          ),
        if (counts.unread > 0)
          AniyomiTextBadge(
            text: '${counts.unread}',
            backgroundColor: scheme.secondary,
            foregroundColor: scheme.onSecondary,
          ),
      ],
    );
  }
}

/// Top-end badge on an Aniyomi grid cover: Local folder icon OR Language code.
class AniyomiCoverEndBadge extends StatelessWidget {
  const AniyomiCoverEndBadge({
    super.key,
    required this.entry,
    required this.showLocal,
    required this.showLanguage,
  });

  final Manga entry;
  final bool showLocal;
  final bool showLanguage;

  @override
  Widget build(BuildContext context) {
    final isLocal = showLocal && (entry.isLocalArchive ?? false);
    final lang = entry.lang ?? '';
    final scheme = Theme.of(context).colorScheme;

    if (isLocal) {
      return AniyomiBadgeGroup(
        children: [
          AniyomiIconBadge(
            icon: Symbols.folder_rounded,
            backgroundColor: scheme.tertiary,
            foregroundColor: scheme.onTertiary,
          ),
        ],
      );
    }
    if (showLanguage && lang.isNotEmpty) {
      return AniyomiBadgeGroup(
        children: [
          AniyomiTextBadge(
            text: lang.toUpperCase(),
            backgroundColor: scheme.tertiary,
            foregroundColor: scheme.onTertiary,
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

/// Combined trailing badge strip for Aniyomi's `EntryListItem`:
/// Downloads + Unviewed/Unread + Local/Language in one `BadgeGroup`.
class AniyomiListBadges extends ConsumerWidget {
  const AniyomiListBadges({
    super.key,
    required this.entry,
    required this.showLocal,
    required this.showDownloaded,
    required this.showLanguage,
    required this.settings,
  });

  final Manga entry;
  final bool showLocal;
  final bool showDownloaded;
  final bool showLanguage;
  final Settings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = _watchEntryCounts(ref, entry, settings, showDownloaded);
    final isLocal = showLocal && (entry.isLocalArchive ?? false);
    final lang = entry.lang ?? '';
    final hasLang = !isLocal && showLanguage && lang.isNotEmpty;

    if (counts.downloaded == 0 && counts.unread == 0 && !isLocal && !hasLang) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return AniyomiBadgeGroup(
      children: [
        if (counts.downloaded > 0)
          AniyomiTextBadge(
            text: '${counts.downloaded}',
            backgroundColor: scheme.tertiary,
            foregroundColor: scheme.onTertiary,
          ),
        if (counts.unread > 0)
          AniyomiTextBadge(
            text: '${counts.unread}',
            backgroundColor: scheme.secondary,
            foregroundColor: scheme.onSecondary,
          ),
        if (isLocal)
          AniyomiIconBadge(
            icon: Symbols.folder_rounded,
            backgroundColor: scheme.tertiary,
            foregroundColor: scheme.onTertiary,
          )
        else if (hasLang)
          AniyomiTextBadge(
            text: lang.toUpperCase(),
            backgroundColor: scheme.tertiary,
            foregroundColor: scheme.onTertiary,
          ),
      ],
    );
  }
}
