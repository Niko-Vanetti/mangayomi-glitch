import 'package:mangayomi/glitch/modules/library/widgets/custom_cover_image_glitch.dart'; // GLITCH

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi/models/chapter.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/utils/cached_network.dart';
import 'package:mangayomi/utils/constant.dart';
import 'package:mangayomi/modules/manga/detail/widgets/chapter_swipe.dart';
import 'package:mangayomi/modules/manga/download/download_page_widget.dart';
import 'package:mangayomi/utils/extensions/chapter_extensions.dart';
import 'package:mangayomi/utils/extensions/string_extensions.dart';
import 'package:mangayomi/utils/headers.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/modules/widgets/deferred_cover_image.dart';
import 'package:mangayomi/modules/widgets/tv_row_button.dart';
import 'package:shiori/shiori.dart';

class UpdateChapterListTileWidget extends ConsumerWidget {
  final Chapter chapter;
  final Manga manga;
  final bool sourceExist;
  const UpdateChapterListTileWidget({
    required this.chapter,
    required this.manga,
    required this.sourceExist,
    super.key,
  });

  ImageProvider _cover(WidgetRef ref) => manga.customCoverImage != null
      ? glitchCustomCoverProvider(manga) // GLITCH
      : coverProvider(
          toImgUrl(manga.customCoverFromTracker ?? manga.imageUrl ?? ''),
          headers: ref.watch(
            headersProvider(
              source: manga.source!,
              lang: manga.lang!,
              sourceId: manga.sourceId,
            ),
          ),
        );

  /// The cover, the title and the chapter. [openDetail] lets the cover open
  /// the series on its own, which only a pointer can reach.
  ShioriListRow _row(
    BuildContext context,
    WidgetRef ref, {
    VoidCallback? onTap,
    bool openDetail = false,
    Widget? trailing,
  }) {
    final height = context.shiori.density.rowHeight - ShioriSpace.s8;
    return ShioriListRow(
      leading: ShioriThumbnail(
        height: height,
        semanticLabel: openDetail ? manga.name : null,
        onTap: openDetail
            ? () => context.push('/manga-reader/detail', extra: manga.id)
            : null,
        child: DeferredCoverImage(
          width: height * coverAspect,
          height: height,
          builder: (context) => Image(
            image: _cover(ref),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
      title: manga.name!,
      subtitle: chapter.name,
      dimmed: chapter.isRead ?? false,
      onTap: onTap,
      trailing: trailing,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Two focusable targets on TV, matching the Browse source rows: the entry
    // itself, and its download control. The cover's tap-to-detail is folded
    // into the entry, since a third stop for it would only slow the remote
    // down, and the detail is a press away from the reader anyway.
    if (isTv) {
      return TvListRow(
        children: [
          Expanded(
            child: TvRowButton(
              onTap: () =>
                  chapter.pushToReaderView(context, ignoreIsRead: true),
              child: _row(context, ref),
            ),
          ),
          if (sourceExist)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: ShioriSpace.s8),
              child: ChapterPageDownload(chapter: chapter),
            ),
        ],
      );
    }
    // The same swipes as in a series' chapter list: mark read, bookmark,
    // download, as Settings › Reader says.
    if (aniyomiUi) {
      return ChapterSwipe(
        chapter: chapter,
        builder: (context) => _aniyomiRow(context, ref),
      );
    }
    return ChapterSwipe(
      chapter: chapter,
      builder: (context) => _row(
        context,
        ref,
        openDetail: true,
        onTap: () => chapter.pushToReaderView(context, ignoreIsRead: true),
        trailing: sourceExist ? ChapterPageDownload(chapter: chapter) : null,
      ),
    );
  }

  /// Aniyomi's AnimeUpdatesUiItem: 56dp row, 44x44 square cover, unread dot,
  /// read alpha 0.38, bookmark/filler icons, watch progress, download button.
  Widget _aniyomiRow(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = l10nLocalizations(context)!;
    final seen = chapter.isRead ?? false;
    final textAlpha = seen ? 0.38 : 1.0;
    final progressText = _formatProgress(l10n);

    return InkWell(
      onTap: () => chapter.pushToReaderView(context, ignoreIsRead: true),
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Semantics(
                  button: true,
                  label: manga.name,
                  child: GestureDetector(
                    onTap: () =>
                        context.push('/manga-reader/detail', extra: manga.id),
                    child: ClipRRect(
                      // shiori: Aniyomi's own value, for its desktop look
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: ColoredBox(
                          // shiori: Aniyomi's own value, for its desktop look
                          color: const Color(0x1F888888),
                          child: DeferredCoverImage(
                            width: 44,
                            height: 44,
                            builder: (context) => Image(
                              image: _cover(ref),
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        manga.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: (Theme.of(context).textTheme.bodyMedium ??
                                // shiori: Aniyomi's own value, for its desktop look
                                const TextStyle(fontSize: 14))
                            .copyWith(
                              color: scheme.onSurface.withValues(
                                alpha: textAlpha,
                              ),
                            ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (!seen)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 4),
                              child: Icon(
                                Symbols.circle_rounded,
                                fill: 1,
                                size: 8,
                                color: scheme.primary,
                              ),
                            ),
                          if (chapter.isBookmarked ?? false)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 2),
                              child: Icon(
                                Symbols.bookmark_rounded,
                                fill: 1,
                                size: 12,
                                color: scheme.primary,
                              ),
                            ),
                          if (chapter.isFiller ?? false)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 2),
                              child: Icon(
                                Symbols.label_rounded,
                                fill: 1,
                                size: 12,
                                color: scheme.tertiary,
                              ),
                            ),
                          Flexible(
                            fit: FlexFit.loose,
                            child: Text(
                              chapter.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (Theme.of(context).textTheme.bodySmall ??
                                      // shiori: Aniyomi's own value, for its desktop look
                                      const TextStyle(fontSize: 12))
                                  .copyWith(
                                    color: scheme.onSurface.withValues(
                                      alpha: textAlpha,
                                    ),
                                  ),
                            ),
                          ),
                          if (progressText != null) ...[
                            Text(
                              ' • ',
                              style: (Theme.of(context).textTheme.bodySmall ??
                                      // shiori: Aniyomi's own value, for its desktop look
                                      const TextStyle(fontSize: 12))
                                  .copyWith(
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.38,
                                    ),
                                  ),
                            ),
                            Text(
                              progressText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (Theme.of(context).textTheme.bodySmall ??
                                      // shiori: Aniyomi's own value, for its desktop look
                                      const TextStyle(fontSize: 12))
                                  .copyWith(
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.38,
                                    ),
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (sourceExist)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4),
                  child: ChapterPageDownload(chapter: chapter),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String? _formatProgress(dynamic l10n) {
    if (chapter.isRead ?? false) return null;
    final last = chapter.lastPageRead ?? '';
    if (last.isEmpty || last == '1') return null;
    if (manga.itemType == ItemType.anime) {
      final ms = int.tryParse(last);
      if (ms == null || ms <= 0) return null;
      return l10n.episode_progress(
        Duration(milliseconds: ms).toString().substringBefore('.'),
      );
    }
    return l10n.page(
      manga.itemType == ItemType.manga
          ? last
          : '${((double.tryParse(last) ?? 0) * 100).toStringAsFixed(0)} %',
    );
  }
}
