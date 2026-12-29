// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/eval/model/m_manga.dart';
import 'package:mangayomi/glitch/modules/library/widgets/custom_cover_image_glitch.dart';
import 'package:mangayomi/glitch/modules/widgets/browse_cover_glitch.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/source.dart';
import 'package:mangayomi/modules/manga/widgets/manga_image_card_widget.dart';
import 'package:mangayomi/modules/widgets/in_library_badge.dart';
import 'package:mangayomi/utils/cached_network.dart';
import 'package:mangayomi/utils/constant.dart';
import 'package:mangayomi/utils/headers.dart';
import 'package:shiori/shiori.dart';

const double _browseFavoriteCoverAlpha = 0.34;

ImageProvider _browseCoverProvider(
  WidgetRef ref, {
  required Source source,
  required MManga manga,
  required Manga? libraryManga,
}) {
  if (libraryManga != null && libraryManga.customCoverImage != null) {
    return glitchCustomCoverProvider(libraryManga);
  }
  return coverProvider(
    toImgUrl(browseCoverUrlGlitch(manga, libraryManga)),
    headers: ref.watch(
      headersProvider(
        source: source.name!,
        lang: source.lang!,
        sourceId: source.id,
      ),
    ),
    cacheMaxAge: const Duration(days: 7),
  );
}

/// Aniyomi's BrowseAnimeSourceCompactGridItem / ComfortableGridItem:
/// 2:3 cover, 0.34 alpha when in library, InLibraryBadge at top-start.
class AniyomiBrowseGridCard extends ConsumerWidget {
  const AniyomiBrowseGridCard({
    super.key,
    required this.manga,
    required this.source,
    required this.itemType,
    required this.isComfortableGrid,
    this.libraryManga,
  });

  final MManga manga;
  final Source source;
  final ItemType itemType;
  final bool isComfortableGrid;
  final Manga? libraryManga;

  Future<void> _open(WidgetRef ref, BuildContext context, bool toggleFav) {
    return pushToMangaReaderDetail(
      ref: ref,
      context: context,
      getManga: manga,
      lang: source.lang!,
      source: source.name!,
      itemType: itemType,
      addToFavourite: toggleFav,
      sourceId: source.id,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = libraryManga?.favorite ?? false;
    final image = _browseCoverProvider(
      ref,
      source: source,
      manga: manga,
      libraryManga: libraryManga,
    );
    final title = manga.name ?? '';
    final scheme = Theme.of(context).colorScheme;

    Widget coverBox({Widget? overlay}) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0x1F888888)),
            Opacity(
              opacity: isFavorite ? _browseFavoriteCoverAlpha : 1.0,
              child: Image(
                image: image,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            if (overlay != null) overlay,
            if (isFavorite)
              const PositionedDirectional(
                top: 4,
                start: 4,
                child: InLibraryBadge(),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _open(ref, context, false),
          onLongPress: () => _open(ref, context, true),
          onSecondaryTap: () => _open(ref, context, true),
          child: isComfortableGrid
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: coverBox()),
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 18 / 12,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                )
              : coverBox(
                  overlay: Stack(
                    fit: StackFit.expand,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.67, 1.0],
                            colors: [Colors.transparent, Color(0xAA000000)],
                          ),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.bottomStart,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 18 / 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              shadows: [
                                Shadow(color: Colors.black, blurRadius: 4),
                              ],
                            ),
                          ),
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

/// Aniyomi's BrowseAnimeSourceListItem (EntryListItem): 76dp high row,
/// 2:3 cover at 0.34 alpha when in library, bodyMedium title, InLibraryBadge.
class AniyomiBrowseListTile extends ConsumerWidget {
  const AniyomiBrowseListTile({
    super.key,
    required this.manga,
    required this.source,
    required this.itemType,
    this.libraryManga,
  });

  final MManga manga;
  final Source source;
  final ItemType itemType;
  final Manga? libraryManga;

  Future<void> _open(WidgetRef ref, BuildContext context, bool toggleFav) {
    return pushToMangaReaderDetail(
      ref: ref,
      context: context,
      getManga: manga,
      lang: source.lang!,
      source: source.name!,
      itemType: itemType,
      addToFavourite: toggleFav,
      sourceId: source.id,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = libraryManga?.favorite ?? false;
    final image = _browseCoverProvider(
      ref,
      source: source,
      manga: manga,
      libraryManga: libraryManga,
    );
    const coverHeight = 70.0;
    const coverWidth = coverHeight * coverAspect;
    return InkWell(
      onTap: () => _open(ref, context, false),
      onLongPress: () => _open(ref, context, true),
      onSecondaryTap: () => _open(ref, context, true),
      child: SizedBox(
        height: 76,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: coverWidth,
                  height: coverHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: Color(0x1F888888)),
                      Opacity(
                        opacity: isFavorite ? _browseFavoriteCoverAlpha : 1.0,
                        child: Image(
                          image: image,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    manga.name ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: (Theme.of(context).textTheme.bodyMedium ??
                            const TextStyle(fontSize: 14))
                        .copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                ),
              ),
              if (isFavorite) const InLibraryBadge(),
            ],
          ),
        ),
      ),
    );
  }
}
