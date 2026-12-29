import '../../../glitch/modules/library/widgets/continue_unread_glitch.dart'; // GLITCH
import '../../../glitch/modules/library/widgets/library_selection_glitch.dart'; // GLITCH
import '../../../glitch/modules/widgets/cover_hero_glitch.dart'; // GLITCH
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/modules/library/widgets/aniyomi_library_badges.dart';
import 'package:mangayomi/modules/library/widgets/continue_reader_button.dart';
import 'package:mangayomi/modules/manga/detail/providers/state_providers.dart';
import 'package:mangayomi/modules/library/widgets/library_entry_utils.dart';
import 'package:mangayomi/modules/widgets/cover_hero.dart';
import 'package:mangayomi/modules/widgets/listview_widget.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:shiori/shiori.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

class LibraryListViewWidget extends StatelessWidget {
  final List<Manga> entriesManga;
  final bool language;
  final bool downloadedChapter;
  final Set<int> mangaIdsList;
  final bool continueReaderBtn;
  final bool localSource;
  final Settings settings;
  const LibraryListViewWidget({
    super.key,
    required this.entriesManga,
    required this.language,
    required this.downloadedChapter,
    required this.continueReaderBtn,
    required this.mangaIdsList,
    required this.localSource,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    if (aniyomiUi) {
      return _AniyomiLibraryList(
        entriesManga: entriesManga,
        language: language,
        downloadedChapter: downloadedChapter,
        continueReaderBtn: continueReaderBtn,
        localSource: localSource,
        settings: settings,
      );
    }
    return SuperListViewWidget(
      itemCount: entriesManga.length,
      itemBuilder: (context, index) {
        final entry = entriesManga[index];
        return Consumer(
          builder: (context, ref, child) {
            final isLongPressed = ref.watch(isLongPressedStateProvider);
            final selected = librarySelectedGlitch(ref, entry.id); // GLITCH
            final tokens = context.shiori;
            final c = tokens.color;
            return ShioriListRow(
              selected: selected,
              titleMaxLines: 2,
              title: entry.name!,
              // Where it comes from, as every other list of series says.
              subtitle: entry.source,
              onTap: () => onTapEntry(
                isLongPressed: isLongPressed,
                ref: ref,
                context: context,
                entry: entry,
              ),
              onLongPress: () =>
                  handleLongOrSecondaryTap(isLongPressed, ref, entry),
              onSecondaryTap: () =>
                  handleLongOrSecondaryTap(isLongPressed, ref, entry),
              leading: ShioriThumbnail(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image(
                      image: resolveCoverImage(entry, ref),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    if (selected)
                      ColoredBox(
                        color: c.accent.withValues(alpha: Alphas.secondary),
                        child: Icon(
                          Symbols.check_rounded,
                          color: c.onAccent,
                          size: tokens.scaled(20),
                        ),
                      ),
                  ],
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: ShioriSpace.s12,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      LibraryBadgeWidget(
                        entry: entry,
                        showLocal: localSource,
                        showDownloaded: downloadedChapter,
                        settings: settings,
                      ),
                      if (language && (entry.lang?.isNotEmpty ?? false))
                        EntryBadgeChip(label: entry.lang!.toUpperCase()),
                    ],
                  ),
                  if (continueReaderBtn)
                    ContinueReaderButton(entry: entry, settings: settings),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Aniyomi's `AnimeLibraryList` / `EntryListItem` at 56dp row height.
class _AniyomiLibraryList extends StatelessWidget {
  const _AniyomiLibraryList({
    required this.entriesManga,
    required this.language,
    required this.downloadedChapter,
    required this.continueReaderBtn,
    required this.localSource,
    required this.settings,
  });

  final List<Manga> entriesManga;
  final bool language;
  final bool downloadedChapter;
  final bool continueReaderBtn;
  final bool localSource;
  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: SuperListView.builder(
        padding: const EdgeInsets.symmetric(
          vertical: 8,
        ).add(pageBottomInsets(context)),
        cacheExtent: 600, // GLITCH
        itemCount: entriesManga.length,
        itemBuilder: (context, index) => _AniyomiListRow(
          entry: entriesManga[index],
          language: language,
          downloadedChapter: downloadedChapter,
          continueReaderBtn: continueReaderBtn,
          localSource: localSource,
          settings: settings,
        ),
      ),
    );
  }
}

class _AniyomiListRow extends ConsumerWidget {
  const _AniyomiListRow({
    required this.entry,
    required this.language,
    required this.downloadedChapter,
    required this.continueReaderBtn,
    required this.localSource,
    required this.settings,
  });

  final Manga entry;
  final bool language;
  final bool downloadedChapter;
  final bool continueReaderBtn;
  final bool localSource;
  final Settings settings;

  // shiori: Aniyomi's own value, for its desktop look
  static const Color _coverPlaceholder = Color(0x1F888888);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLongPressed = ref.watch(isLongPressedStateProvider);
    final selected = librarySelectedGlitch(ref, entry.id); // GLITCH
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedAlpha = dark ? 0.16 : 0.22;
    final showContinue =
        continueReaderBtn && continueUnreadGlitch(ref, entry, settings) > 0; // GLITCH

    final cover = ClipRRect(
      // shiori: Aniyomi's own value, for its desktop look
      borderRadius: BorderRadius.circular(4),
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: ColoredBox(
          color: _coverPlaceholder,
          child: Image(
            image: resolveCoverImage(entry, ref),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );

    return Material(
      color: selected
          ? scheme.secondary.withValues(alpha: selectedAlpha)
          : Colors.transparent,
      child: InkWell(
        onTap: () => onTapEntry(
          isLongPressed: isLongPressed,
          ref: ref,
          context: context,
          entry: entry,
        ),
        onLongPress: () =>
            handleLongOrSecondaryTap(isLongPressed, ref, entry),
        onSecondaryTap: () =>
            handleLongOrSecondaryTap(isLongPressed, ref, entry),
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                entry.id == null
                    ? cover
                    : Hero(
                        tag: coverHeroTag(entry.id!),
                        flightShuttleBuilder: coverFlightShuttleGlitch, // GLITCH
                        child: cover,
                      ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      entry.name ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                AniyomiListBadges(
                  entry: entry,
                  showLocal: localSource,
                  showDownloaded: downloadedChapter,
                  showLanguage: language,
                  settings: settings,
                ),
                if (showContinue)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: ContinueReaderButton(
                      entry: entry,
                      settings: settings,
                      compact: true,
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
