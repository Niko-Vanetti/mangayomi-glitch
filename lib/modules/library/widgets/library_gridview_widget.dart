import '../../../glitch/modules/library/widgets/continue_unread_glitch.dart'; // GLITCH
import '../../../glitch/modules/library/widgets/library_selection_glitch.dart'; // GLITCH
import '../../../glitch/modules/widgets/cover_hero_glitch.dart'; // GLITCH
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/modules/library/providers/library_state_provider.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/modules/library/widgets/aniyomi_library_badges.dart';
import 'package:mangayomi/modules/library/widgets/continue_reader_button.dart';
import 'package:mangayomi/modules/manga/detail/providers/state_providers.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:mangayomi/modules/library/widgets/library_entry_utils.dart';
import 'package:mangayomi/modules/widgets/bottom_text_widget.dart';
import 'package:mangayomi/modules/widgets/cover_hero.dart';
import 'package:mangayomi/modules/widgets/cover_view_widget.dart';
import 'package:mangayomi/modules/widgets/gridview_widget.dart';
import 'package:shiori/shiori.dart';

class LibraryGridViewWidget extends StatefulWidget {
  final bool isCoverOnlyGrid;
  final bool isComfortableGrid;
  final Set<int> mangaIdsList;
  final List<Manga> entriesManga;
  final bool language;
  final bool sourceBadge;
  final bool downloadedChapter;
  final bool continueReaderBtn;
  final bool localSource;
  final ItemType itemType;
  final Settings settings;
  const LibraryGridViewWidget({
    super.key,
    required this.entriesManga,
    required this.isCoverOnlyGrid,
    this.isComfortableGrid = false,
    required this.language,
    this.sourceBadge = false,
    required this.downloadedChapter,
    required this.continueReaderBtn,
    required this.mangaIdsList,
    required this.localSource,
    required this.itemType,
    required this.settings,
  });

  @override
  State<LibraryGridViewWidget> createState() => _LibraryGridViewWidgetState();
}

class _LibraryGridViewWidgetState extends State<LibraryGridViewWidget> {
  @override
  Widget build(BuildContext context) {
    if (aniyomiUi) {
      return _AniyomiLibraryGrid(
        entriesManga: widget.entriesManga,
        isCoverOnlyGrid: widget.isCoverOnlyGrid,
        isComfortableGrid: widget.isComfortableGrid,
        language: widget.language,
        sourceBadge: widget.sourceBadge,
        downloadedChapter: widget.downloadedChapter,
        continueReaderBtn: widget.continueReaderBtn,
        localSource: widget.localSource,
        itemType: widget.itemType,
        settings: widget.settings,
      );
    }
    return Consumer(
      builder: (context, ref, child) {
        final gridSize = ref.watch(
          libraryGridSizeStateProvider(itemType: widget.itemType),
        );
        return GridViewWidget(
          gridSize: gridSize,
          childAspectRatio: widget.isComfortableGrid ? 0.642 : 0.69,
          itemCount: widget.entriesManga.length,
          itemBuilder: (context, index) {
            final entry = widget.entriesManga[index];
            return Consumer(
              builder: (context, ref, child) {
                return Padding(
                  padding: const EdgeInsets.all(2),
                  child: CoverViewWidget(
                    // On TV, make the first cover the content's focus target so the
                    // d-pad reliably lands on the grid (not the app bar).
                    autofocus: isTv && index == 0,
                    heroTag: entry.id == null ? null : coverHeroTag(entry.id!),
                    isLongPressed: librarySelectedGlitch(ref, entry.id), // GLITCH
                    isComfortableGrid: widget.isComfortableGrid,
                    bottomTextWidget: BottomTextWidget(
                      maxLines: 1,
                      text: entry.name!,
                      isComfortableGrid: widget.isComfortableGrid,
                      textColor:
                          context.shiori.aniyomi &&
                              librarySelectedGlitch(ref, entry.id)
                          ? Theme.of(context).colorScheme.onSecondary
                          : null,
                    ),
                    image: resolveCoverImage(entry, ref),
                    onTap: () => onTapEntry(
                      isLongPressed: ref.read(isLongPressedStateProvider),
                      ref: ref,
                      context: context,
                      entry: entry,
                    ),
                    onLongPress: () => handleLongOrSecondaryTap(
                      ref.read(isLongPressedStateProvider),
                      ref,
                      entry,
                    ),
                    onSecondaryTap: () => handleLongOrSecondaryTap(
                      ref.read(isLongPressedStateProvider),
                      ref,
                      entry,
                    ),
                    children: [
                      Stack(
                        children: [
                          // ── Top-left: Local + download count + unread count ──
                          PositionedDirectional(
                            top: ShioriSpace.s4,
                            start: ShioriSpace.s4,
                            child: LibraryBadgeWidget(
                              entry: entry,
                              showLocal: widget.localSource,
                              showDownloaded: widget.downloadedChapter,
                              settings: widget.settings,
                            ),
                          ),

                          // ── Top-right: Language ──
                          if (widget.language &&
                              (entry.lang?.isNotEmpty ?? false))
                            PositionedDirectional(
                              top: ShioriSpace.s4,
                              end: ShioriSpace.s4,
                              child: EntryBadgeChip(
                                label: entry.lang!.toUpperCase(),
                                tone: context.shiori.aniyomi
                                    ? context.shiori.color.downloaded
                                    : null,
                              ),
                            ),
                        ],
                      ),

                      if (!widget.isComfortableGrid && !widget.isCoverOnlyGrid)
                        BottomTextWidget(text: entry.name!),

                      if (widget.continueReaderBtn)
                        PositionedDirectional(
                          bottom: ShioriSpace.s8,
                          end: ShioriSpace.s8,
                          child: ContinueReaderButton(
                            entry: entry,
                            settings: widget.settings,
                          ),
                        ),

                      // ── Bottom-left: Source ──
                      if (widget.sourceBadge && (entry.source ?? '').isNotEmpty)
                        PositionedDirectional(
                          bottom: ShioriSpace.s4,
                          start: ShioriSpace.s4,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 96),
                            child: EntryBadgeChip(label: entry.source!),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Aniyomi's `LazyLibraryGrid` + `CommonEntryItem` (`EntryCompactGridItem` /
/// `EntryComfortableGridItem`), with adaptive 128dp columns scaled for desktop.
class _AniyomiLibraryGrid extends ConsumerWidget {
  const _AniyomiLibraryGrid({
    required this.entriesManga,
    required this.isCoverOnlyGrid,
    required this.isComfortableGrid,
    required this.language,
    required this.sourceBadge,
    required this.downloadedChapter,
    required this.continueReaderBtn,
    required this.localSource,
    required this.itemType,
    required this.settings,
  });

  final List<Manga> entriesManga;
  final bool isCoverOnlyGrid;
  final bool isComfortableGrid;
  final bool language;
  final bool sourceBadge;
  final bool downloadedChapter;
  final bool continueReaderBtn;
  final bool localSource;
  final ItemType itemType;
  final Settings settings;

  static const double _outerPadding = 8.0;
  static const double _gridSpacing = 4.0;
  static const double _itemPadding = 4.0;
  static const double _coverRatio = 2 / 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gridSize =
        ref.watch(libraryGridSizeStateProvider(itemType: itemType)) ?? 0;
    final scheme = Theme.of(context).colorScheme;
    final textScaler = MediaQuery.textScalerOf(context);

    return ColoredBox(
      color: scheme.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth =
              (constraints.maxWidth - _outerPadding * 2).clamp(
                128.0,
                double.infinity,
              );
          final int columns;
          if (gridSize > 0) {
            columns = gridSize;
          } else {
            // Aniyomi adapts at 128dp on phones; scale smoothly up to 168dp on
            // wide desktop windows so covers stay readable.
            final minCellWidth =
                128.0 +
                ((availableWidth - 600.0).clamp(0.0, 1000.0) / 1000.0) * 40.0;
            columns = ((availableWidth + _gridSpacing) /
                    (minCellWidth + _gridSpacing))
                .floor()
                .clamp(1, 20);
          }

          final cellWidth =
              (availableWidth - (columns - 1) * _gridSpacing) / columns;
          final coverWidth = (cellWidth - _itemPadding * 2).clamp(
            1.0,
            double.infinity,
          );
          final coverHeight = coverWidth / _coverRatio;
          // Comfortable grid: 4dp padding top+bottom + 2 lines at 18sp height.
          final comfortableTitleHeight =
              8.0 + (textScaler.scale(18.0) * 2.0).ceilToDouble();
          final cellHeight =
              coverHeight +
              _itemPadding * 2 +
              (isComfortableGrid ? comfortableTitleHeight : 0.0);

          return GridView.builder(
            padding: const EdgeInsets.all(
              _outerPadding,
            ).add(pageBottomInsets(context)),
            scrollCacheExtent: const ScrollCacheExtent.pixels(600), // GLITCH
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: _gridSpacing,
              mainAxisSpacing: _gridSpacing,
              mainAxisExtent: cellHeight,
            ),
            itemCount: entriesManga.length,
            itemBuilder: (context, index) => _AniyomiGridCell(
              entry: entriesManga[index],
              isCoverOnlyGrid: isCoverOnlyGrid,
              isComfortableGrid: isComfortableGrid,
              language: language,
              sourceBadge: sourceBadge,
              downloadedChapter: downloadedChapter,
              continueReaderBtn: continueReaderBtn,
              localSource: localSource,
              settings: settings,
            ),
          );
        },
      ),
    );
  }
}

class _AniyomiGridCell extends ConsumerWidget {
  const _AniyomiGridCell({
    required this.entry,
    required this.isCoverOnlyGrid,
    required this.isComfortableGrid,
    required this.language,
    required this.sourceBadge,
    required this.downloadedChapter,
    required this.continueReaderBtn,
    required this.localSource,
    required this.settings,
  });

  final Manga entry;
  final bool isCoverOnlyGrid;
  final bool isComfortableGrid;
  final bool language;
  final bool sourceBadge;
  final bool downloadedChapter;
  final bool continueReaderBtn;
  final bool localSource;
  final Settings settings;

  // shiori: Aniyomi's own value, for its desktop look
  static const Color _coverPlaceholder = Color(0x1F888888);
  static const double _selectedCoverAlpha = 0.76;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = librarySelectedGlitch(ref, entry.id); // GLITCH
    final scheme = Theme.of(context).colorScheme;
    final titleFont = Theme.of(context).textTheme.titleSmall?.fontFamily;
    final isCompact = !isComfortableGrid && !isCoverOnlyGrid;
    final showContinue =
        continueReaderBtn && continueUnreadGlitch(ref, entry, settings) > 0; // GLITCH

    final coverImage = ClipRRect(
      // shiori: Aniyomi's own value, for its desktop look
      borderRadius: BorderRadius.circular(4),
      child: ColoredBox(
        color: _coverPlaceholder,
        child: Opacity(
          opacity: selected ? _selectedCoverAlpha : 1.0,
          child: Image(
            image: resolveCoverImage(entry, ref),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );

    final Widget coverBox = AspectRatio(
      aspectRatio: 2 / 3,
      child: Stack(
        fit: StackFit.expand,
        children: [
          entry.id == null
              ? coverImage
              : Hero(
                  tag: coverHeroTag(entry.id!),
                  flightShuttleBuilder: coverFlightShuttleGlitch, // GLITCH
                  child: coverImage,
                ),
          if (isCompact) ...[
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: 0.33,
                widthFactor: 1.0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(4),
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        // shiori: Aniyomi's own value, for its desktop look
                        colors: [Colors.transparent, Color(0xAA000000)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        entry.name ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: titleFont,
                          // shiori: Aniyomi's own value, for its desktop look
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 18 / 12,
                          letterSpacing: 0.1,
                          color: Colors.white,
                          shadows: const [
                            Shadow(color: Colors.black, blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (showContinue)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: 6,
                        bottom: 6,
                      ),
                      child: ContinueReaderButton(
                        entry: entry,
                        settings: settings,
                        compact: true,
                      ),
                    ),
                ],
              ),
            ),
          ] else if (showContinue)
            PositionedDirectional(
              bottom: 6,
              end: 6,
              child: ContinueReaderButton(
                entry: entry,
                settings: settings,
                compact: false,
              ),
            ),
          PositionedDirectional(
            top: 4,
            start: 4,
            child: AniyomiCoverStartBadges(
              entry: entry,
              showDownloaded: downloadedChapter,
              settings: settings,
            ),
          ),
          PositionedDirectional(
            top: 4,
            end: 4,
            child: AniyomiCoverEndBadge(
              entry: entry,
              showLocal: localSource,
              showLanguage: language,
            ),
          ),
          if (sourceBadge && (entry.source ?? '').isNotEmpty)
            PositionedDirectional(
              top: isCompact ? 26 : null,
              bottom: isCompact ? null : 4,
              start: 4,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 96),
                child: AniyomiBadgeGroup(
                  children: [
                    AniyomiTextBadge(
                      text: entry.source!,
                      backgroundColor: scheme.surfaceContainerHighest,
                      foregroundColor: scheme.onSurface,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    return Material(
      color: selected ? scheme.secondary : Colors.transparent,
      // shiori: Aniyomi's own value, for its desktop look
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onTapEntry(
          isLongPressed: ref.read(isLongPressedStateProvider),
          ref: ref,
          context: context,
          entry: entry,
        ),
        onLongPress: () => handleLongOrSecondaryTap(
          ref.read(isLongPressedStateProvider),
          ref,
          entry,
        ),
        onSecondaryTap: () => handleLongOrSecondaryTap(
          ref.read(isLongPressedStateProvider),
          ref,
          entry,
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: isComfortableGrid
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    coverBox,
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        entry.name ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: titleFont,
                          // shiori: Aniyomi's own value, for its desktop look
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 18 / 12,
                          letterSpacing: 0.1,
                          color: selected
                              ? scheme.onSecondary
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                )
              : coverBox,
        ),
      ),
    );
  }
}
