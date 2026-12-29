// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/eval/model/m_bridge.dart';
import 'package:mangayomi/glitch/modules/manga/detail/widgets/chapter_selection_glitch.dart';
import 'package:mangayomi/glitch/modules/manga/detail/widgets/chapter_translate_mark_glitch.dart';
import 'package:mangayomi/models/chapter.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/modules/manga/detail/providers/state_providers.dart';
import 'package:mangayomi/modules/manga/detail/widgets/chapter_swipe.dart';
import 'package:mangayomi/modules/manga/detail/widgets/missing_chapters_label.dart';
import 'package:mangayomi/modules/manga/download/download_page_widget.dart';
import 'package:mangayomi/modules/reader_common/providers/chapter_display.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/utils/date.dart';
import 'package:mangayomi/utils/extensions/chapter_extensions.dart';
import 'package:mangayomi/utils/extensions/string_extensions.dart';
import 'package:mangayomi/utils/haptics.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:shiori/shiori.dart';

const double _aniyomiSecondaryAlpha = 0.78;
const double _aniyomiDisabledAlpha = 0.38;

String _t(BuildContext context, {required String en, required String es}) =>
    Localizations.localeOf(context).languageCode == 'es' ? es : en;

/// Blurred 0.2-alpha cover backdrop fading into scaffold surface (AnimeInfoBox).
class AniyomiInfoBackdrop extends StatelessWidget {
  const AniyomiInfoBackdrop({super.key, required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.2,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
              child: Image(
                image: image,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, surface],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aniyomi's AnimeActionButton: 20dp icon over 12sp label, primary when active,
/// 0.38 onSurface when inactive.
class AniyomiDetailActionButton extends StatelessWidget {
  const AniyomiDetailActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.onLongPress,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = active
        ? scheme.primary
        : scheme.onSurface.withValues(alpha: _aniyomiDisabledAlpha);
    return InkWell(
      onTap: onPressed,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, fill: active ? 1 : 0, size: 20, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aniyomi's ExpandableAnimeDescription: collapsible 3-line summary with
/// 24dp fade scrim + arrow, followed by SuggestionChip-styled tags.
class AniyomiExpandableDescription extends StatefulWidget {
  const AniyomiExpandableDescription({
    super.key,
    required this.description,
    required this.tags,
    required this.defaultExpanded,
    required this.onTagSearchLibrary,
    required this.onTagSearchSource,
  });

  final String? description;
  final List<String> tags;
  final bool defaultExpanded;
  final ValueChanged<String> onTagSearchLibrary;
  final ValueChanged<String> onTagSearchSource;

  @override
  State<AniyomiExpandableDescription> createState() =>
      _AniyomiExpandableDescriptionState();
}

class _AniyomiExpandableDescriptionState
    extends State<AniyomiExpandableDescription> {
  late bool _expanded = widget.defaultExpanded;
  static final _whitespaceLines = RegExp(r'[\r\n]{2,}', multiLine: true);

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final scheme = Theme.of(context).colorScheme;
    final raw = (widget.description ?? '').trim();
    final desc = raw.isEmpty ? l10n.no_description : raw;
    final shrunk = desc.replaceAll(_whitespaceLines, '\n').trimRight();
    final textStyle = (Theme.of(context).textTheme.bodyMedium ??
            const TextStyle(fontSize: 14, height: 20 / 14))
        .copyWith(
          color: scheme.onSurface.withValues(alpha: _aniyomiSecondaryAlpha),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            child: AnimatedSize(
              duration: ShioriMotion.of(context, ShioriMotion.standard),
              curve: ShioriMotion.standardCurve,
              alignment: Alignment.topLeft,
              child: _expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SelectionArea(child: Text(desc, style: textStyle)),
                        SizedBox(
                          height: 24,
                          child: Center(
                            child: Icon(
                              Symbols.keyboard_arrow_up_rounded,
                              size: 20,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            shrunk,
                            maxLines: 3,
                            overflow: TextOverflow.clip,
                            style: textStyle,
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 24,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  scheme.surface.withValues(alpha: 0),
                                  scheme.surface,
                                ],
                              ),
                            ),
                            child: Center(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      scheme.surface,
                                      scheme.surface.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                                child: Icon(
                                  Symbols.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        if (widget.tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 12),
            child: AnimatedSize(
              duration: ShioriMotion.of(context, ShioriMotion.standard),
              curve: ShioriMotion.standardCurve,
              alignment: Alignment.topLeft,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final tag in widget.tags) _tagChip(context, tag),
                        ],
                      ),
                    )
                  : SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: widget.tags.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 4),
                        itemBuilder: (context, i) =>
                            Center(child: _tagChip(context, widget.tags[i])),
                      ),
                    ),
            ),
          )
        else
          const SizedBox(height: 12),
      ],
    );
  }

  Widget _tagChip(BuildContext context, String tag) {
    final l10n = l10nLocalizations(context)!;
    final scheme = Theme.of(context).colorScheme;
    return MenuAnchor(
      style: shioriMenuStyle(context),
      menuChildren: [
        ShioriMenuEntry(
          ShioriMenuItem(
            label: l10n.genre_search_source,
            icon: Symbols.search_rounded,
            onSelected: () => widget.onTagSearchSource(tag),
          ),
        ),
        ShioriMenuEntry(
          ShioriMenuItem(
            label: l10n.genre_search_library,
            icon: Symbols.collections_bookmark_rounded,
            onSelected: () => widget.onTagSearchLibrary(tag),
          ),
        ),
        ShioriMenuEntry(
          ShioriMenuItem(
            label: _t(
              context,
              en: 'Copy to clipboard',
              es: 'Copiar al portapapeles',
            ),
            icon: Symbols.content_copy_rounded,
            onSelected: () async {
              await Clipboard.setData(ClipboardData(text: tag));
              if (context.mounted) {
                botToast(context.l10n.error_reports_copied, second: 2);
              }
            },
          ),
        ),
      ],
      builder: (context, controller, _) => Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: scheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => controller.isOpen ? controller.close() : controller.open(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              tag,
              style: (Theme.of(context).textTheme.bodySmall ??
                      const TextStyle(fontSize: 12))
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aniyomi's ItemHeader: "N episodes" clickable header opening filter dialog.
class AniyomiItemHeader extends StatelessWidget {
  const AniyomiItemHeader({
    super.key,
    required this.manga,
    required this.count,
    required this.enabled,
    required this.onClick,
    this.onJumpToCurrent,
    this.onAddLocal,
  });

  final Manga manga;
  final int count;
  final bool enabled;
  final VoidCallback onClick;
  final VoidCallback? onJumpToCurrent;
  final VoidCallback? onAddLocal;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final scheme = Theme.of(context).colorScheme;
    final label = manga.itemType != ItemType.anime
        ? l10n.n_chapters(count)
        : l10n.n_episodes(count);
    return InkWell(
      onTap: enabled ? onClick : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: (Theme.of(context).textTheme.titleMedium ??
                            const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ))
                        .copyWith(color: scheme.onSurface),
                  ),
                  const SizedBox(height: 2),
                  MissingChaptersLabel(manga: manga),
                ],
              ),
            ),
            if (onJumpToCurrent != null)
              IconButton(
                tooltip: l10n.current_chapter,
                onPressed: onJumpToCurrent,
                icon: const Icon(Symbols.my_location_rounded, size: 20),
              ),
            if (onAddLocal != null)
              TextButton.icon(
                onPressed: onAddLocal,
                icon: const Icon(Symbols.add_rounded, size: 18),
                label: Text(
                  manga.itemType != ItemType.anime
                      ? l10n.add_chapters
                      : l10n.add_episodes,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Aniyomi's AnimeEpisodeListItem: exact padding (16/12/8/12), unread dot,
/// read alpha 0.38, relative date / seen progress subtitle, bookmark & download.
class AniyomiEpisodeListItem extends ConsumerWidget {
  const AniyomiEpisodeListItem({
    super.key,
    required this.chapter,
    required this.manga,
    required this.allChapters,
    required this.sourceExist,
  });

  final Chapter chapter;
  final Manga manga;
  final List<Chapter> allChapters;
  final bool sourceExist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    final isLongPressed = ref.watch(isLongPressedStateProvider);
    final selected = watchChapterSelectedGlitch(ref, chapter);
    final scheme = Theme.of(context).colorScheme;
    final title = chapterDisplayName(
      chapter,
      manga,
      l10n,
      byNumber: ref.watch(
        chapterNumberDisplayProvider.select((ids) => ids.contains(manga.id)),
      ),
    );

    return ChapterSwipe(
      chapter: chapter,
      enabled: !isLongPressed,
      builder: (context) {
        final seen = chapter.isRead ?? false;
        final bookmarked = chapter.isBookmarked ?? false;
        final filler = chapter.isFiller ?? false;
        final titleAlpha = seen ? _aniyomiDisabledAlpha : 1.0;
        final subAlpha = seen ? _aniyomiDisabledAlpha : _aniyomiSecondaryAlpha;
        final dateText = (manga.isLocalArchive ?? false) ||
                chapter.dateUpload == null ||
                chapter.dateUpload!.isEmpty
            ? null
            : dateFormat(chapter.dateUpload!, ref: ref, context: context);
        final progressText = _formatProgress(l10n);
        final scanlator = chapter.scanlator?.trim();
        final hasScanlator = scanlator != null && scanlator.isNotEmpty;

        final subStyle = (Theme.of(context).textTheme.bodySmall ??
                const TextStyle(fontSize: 12))
            .copyWith(color: scheme.onSurface.withValues(alpha: subAlpha));

        return Material(
          color: selected
              ? scheme.onSurface.withValues(alpha: 0.12)
              : Colors.transparent,
          child: InkWell(
            onTap: () => _handleInteraction(ref, context),
            onLongPress: () => _handleInteraction(ref),
            onSecondaryTap: () => _handleInteraction(ref),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (!seen)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 6,
                                ),
                                child: Icon(
                                  Symbols.circle_rounded,
                                  fill: 1,
                                  size: 8,
                                  color: scheme.primary,
                                ),
                              ),
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: (Theme.of(context).textTheme.bodyMedium ??
                                        const TextStyle(fontSize: 14))
                                    .copyWith(
                                      color: scheme.onSurface.withValues(
                                        alpha: titleAlpha,
                                      ),
                                    ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: filler ? 2 : 6),
                        DefaultTextStyle(
                          style: subStyle,
                          child: Row(
                            children: [
                              if (filler) ...[
                                Icon(
                                  Symbols.label_rounded,
                                  fill: 1,
                                  size: 14,
                                  color: scheme.tertiary.withValues(
                                    alpha: subAlpha,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _t(context, en: 'Filler', es: 'Relleno'),
                                  style: subStyle.copyWith(
                                    color: scheme.tertiary.withValues(
                                      alpha: subAlpha,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              if (dateText != null && dateText.isNotEmpty) ...[
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: Text(
                                    dateText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (progressText != null || hasScanlator)
                                  const Text(' • '),
                              ],
                              if (progressText != null) ...[
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: Text(
                                    progressText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: subStyle.copyWith(
                                      color: scheme.onSurface.withValues(
                                        alpha: _aniyomiDisabledAlpha,
                                      ),
                                    ),
                                  ),
                                ),
                                if (hasScanlator) const Text(' • '),
                              ],
                              if (hasScanlator)
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: Text(
                                    scanlator,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              if (chapter.downloadSize != null) ...[
                                const Text(' • '),
                                Text(chapter.downloadSize!),
                              ],
                              ChapterTranslateMarkGlitch(
                                chapter: chapter,
                                manga: manga,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (bookmarked)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Icon(
                        Symbols.bookmark_rounded,
                        fill: 1,
                        size: 20,
                        color: scheme.primary.withValues(
                          alpha: _aniyomiSecondaryAlpha,
                        ),
                      ),
                    ),
                  if (!isTv &&
                      !isLongPressed &&
                      sourceExist &&
                      !(manga.isLocalArchive ?? false))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: ChapterPageDownload(chapter: chapter),
                    ),
                ],
              ),
            ),
          ),
        );
      },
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

  void _handleInteraction(WidgetRef ref, [BuildContext? context]) {
    final isLongPressed = ref.read(isLongPressedStateProvider);
    if (isLongPressed) {
      if (HardwareKeyboard.instance.isShiftPressed) {
        ref
            .read(chaptersListStateProvider.notifier)
            .selectRange(chapter, allChapters);
      } else {
        ref.read(chaptersListStateProvider.notifier).update(chapter);
      }
    } else if (context != null) {
      chapter.pushToReaderView(context, ignoreIsRead: true);
    } else {
      selectionHaptic();
      ref.read(chaptersListStateProvider.notifier).update(chapter);
      ref.read(isLongPressedStateProvider.notifier).update(true);
    }
  }
}
