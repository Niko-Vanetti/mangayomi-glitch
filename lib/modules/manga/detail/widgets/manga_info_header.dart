import 'dart:math' show min;
import 'package:mangayomi/glitch/modules/more/settings/detail_visibility_glitch.dart'; // GLITCH
import 'package:mangayomi/glitch/modules/widgets/cover_hero_glitch.dart'; // GLITCH
import 'package:mangayomi/glitch/utils/thumbnail_provider_glitch.dart'; // GLITCH
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi/eval/model/m_bridge.dart';
import 'package:mangayomi/l10n/generated/app_localizations.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/track.dart';
import 'package:mangayomi/models/track_preference.dart';
import 'package:mangayomi/modules/library/library_screen.dart';
import 'package:mangayomi/modules/library/providers/local_archive.dart';
import 'package:mangayomi/modules/main_view/nav_groups.dart';
import 'package:mangayomi/modules/manga/detail/providers/state_providers.dart';
import 'package:mangayomi/modules/manga/detail/widgets/aniyomi_detail_widgets.dart';
import 'package:mangayomi/modules/manga/detail/widgets/missing_chapters_label.dart';
import 'package:mangayomi/modules/manga/detail/widgets/detail_explore_sheet.dart';
import 'package:mangayomi/modules/manga/detail/widgets/detail_genre_chip.dart';
import 'package:mangayomi/modules/manga/detail/widgets/detail_header_action.dart';
import 'package:mangayomi/modules/manga/detail/widgets/edit_local_archive_dialog.dart';
import 'package:mangayomi/modules/manga/detail/widgets/manga_cover_viewer.dart';
import 'package:mangayomi/modules/manga/detail/widgets/read_action.dart';
import 'package:mangayomi/modules/manga/detail/widgets/readmore.dart';
import 'package:mangayomi/modules/manga/detail/widgets/split_chapters_dialog.dart';
import 'package:mangayomi/modules/manga/detail/widgets/tracking_menu.dart';
import 'package:mangayomi/modules/widgets/cover_hero.dart';
import 'package:mangayomi/modules/widgets/custom_extended_image_provider.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/repositories/track_repository.dart';
import 'package:mangayomi/utils/constant.dart';
import 'package:mangayomi/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi/utils/extensions/string_extensions.dart';
import 'package:mangayomi/utils/headers.dart';
import 'package:mangayomi/utils/utils.dart';
import 'package:shiori/shiori.dart';
import 'package:mangayomi/utils/platform_utils.dart';

export 'package:mangayomi/modules/manga/detail/widgets/detail_explore_sheet.dart';
export 'package:mangayomi/modules/manga/detail/widgets/detail_genre_chip.dart';
export 'package:mangayomi/modules/manga/detail/widgets/edit_local_archive_dialog.dart';

/// The detail page's info block: cover, title, the quick actions (favourite,
/// update days, tracking, Explore, webview), description (collapsible) and
/// genre chips. A separate widget so it owns
/// its own "description expanded" state instead of that living on the whole
/// page's State.
class MangaInfoHeader extends ConsumerStatefulWidget {
  final Manga manga;
  final bool isLocalArchive;
  final Widget titleDescription;
  final Widget action;
  final int chapterLength;

  /// Scrolls the chapter list to the chapter being read; null when there is
  /// none to go to.
  final VoidCallback? onJumpToCurrent;

  /// The chapter filter chips, shown under the chapter count.
  final Widget? chapterFilters;

  /// Opens the filter/sort/display dialog when tapping Aniyomi's ItemHeader.
  final VoidCallback? onShowFilterMenu;

  const MangaInfoHeader({
    super.key,
    required this.manga,
    required this.isLocalArchive,
    required this.titleDescription,
    required this.action,
    required this.chapterLength,
    this.onJumpToCurrent,
    this.chapterFilters,
    this.onShowFilterMenu,
  });

  @override
  ConsumerState<MangaInfoHeader> createState() => _MangaInfoHeaderState();
}

class _MangaInfoHeaderState extends ConsumerState<MangaInfoHeader> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    if (aniyomiUi) return _buildAniyomiHeader(context, l10n);
    return Stack(
      children: [
        Container(
          height: 300,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                context.shiori.color.ink0.withValues(alpha: 0.05),
                context.shiori.color.ink0,
              ],
              stops: const [0, .3],
            ),
          ),
        ),
        Column(
          children: [
            Stack(
              children: [
                SizedBox(
                  width: context.width(1),
                  child: _large
                      ? Column(children: [_coverCard(), _titles()])
                      : Row(
                          children: [
                            _coverCard(),
                            Expanded(child: _titles()),
                          ],
                        ),
                ),
                if (widget.isLocalArchive)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton.filledTonal(
                      tooltip: l10n.edit,
                      onPressed: () {
                        showEditLocalArchiveDialog(
                          context,
                          manga: widget.manga,
                          l10n: l10n,
                        );
                      },
                      icon: const Icon(Symbols.edit_rounded),
                    ),
                  ),
              ],
            ),
            _actionFavouriteAndWebview(),
            // The numbers, then the one thing to do with them.
            // The desktop has it floating over the list, as Aniyomi does.
            if (!aniyomiUi) ReadActionButton(manga: widget.manga),
            Container(
              color: context.shiori.color.ink0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.manga.description != null)
                    Padding(
                      padding: const EdgeInsets.all(ShioriSpace.s8),
                      child: ReadMoreWidget(
                        text: widget.manga.description!,
                        onChanged: (value) {
                          setState(() {
                            _expanded = value;
                          });
                        },
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ShioriSpace.s12,
                    ),
                    child: widget.manga.genre!.isEmpty
                        ? const SizedBox(height: ShioriSpace.s32)
                        : _expanded || context.isTablet
                        ? Wrap(
                            children: [
                              for (
                                var i = 0;
                                i < widget.manga.genre!.length;
                                i++
                              )
                                _genreChip(i, l10n),
                            ],
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                for (
                                  var i = 0;
                                  i < widget.manga.genre!.length;
                                  i++
                                )
                                  _genreChip(i, l10n),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: ShioriSpace.s16),
                  if (!context.isTablet)
                    Column(
                      children: [
                        //Description
                        Padding(
                          padding: const EdgeInsets.all(ShioriSpace.s8),
                          child: Row(
                            mainAxisAlignment: widget.isLocalArchive
                                ? MainAxisAlignment.spaceBetween
                                : MainAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: ShioriSpace.s8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      widget.manga.itemType != ItemType.anime
                                          ? l10n.n_chapters(
                                              widget.chapterLength,
                                            )
                                          : l10n.n_episodes(
                                              widget.chapterLength,
                                            ),
                                      style: context.shiori.text.section
                                          .copyWith(
                                            color: context.shiori.color.fg,
                                          ),
                                    ),
                                    MissingChaptersLabel(manga: widget.manga),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              if (widget.onJumpToCurrent != null)
                                ShioriButton.quiet(
                                  icon: Symbols.my_location_rounded,
                                  label: l10n.current_chapter,
                                  onPressed: widget.onJumpToCurrent,
                                ),
                              if (widget.isLocalArchive)
                                ShioriButton.secondary(
                                  icon: Symbols.add_rounded,
                                  label: widget.manga.itemType != ItemType.anime
                                      ? l10n.add_chapters
                                      : l10n.add_episodes,
                                  onPressed: () async {
                                    final manga = widget.manga;
                                    if (manga.source == "torrent") {
                                      addTorrent(context, manga: manga);
                                    } else {
                                      final splitChapters =
                                          manga.itemType == ItemType.novel
                                          ? await showSplitChaptersDialog(
                                              context,
                                            )
                                          : true;
                                      if (!context.mounted) return;
                                      await ref.watch(
                                        importArchivesFromFileProvider(
                                          itemType: manga.itemType,
                                          manga,
                                          init: false,
                                          splitChapters: splitChapters,
                                        ).future,
                                      );
                                    }
                                  },
                                ),
                            ],
                          ),
                        ),
                        ?widget.chapterFilters,
                      ],
                    ),
                ],
              ),
            ),
            if (widget.chapterLength == 0)
              Container(
                width: context.width(1),
                height: context.height(1),
                color: context.shiori.color.ink0,
              ),
          ],
        ),
      ],
    );
  }

  Widget _genreChip(int index, AppLocalizations l10n) {
    return DetailGenreChip(
      label: widget.manga.genre![index],
      libraryLabel: l10n.genre_search_library,
      sourceLabel: l10n.genre_search_source,
      onSelected: (value) => _selectGenre(index, value, l10n),
    );
  }

  void _selectGenre(int index, int value, AppLocalizations l10n) {
    final genre = widget.manga.genre![index];
    if (value == 0) {
      context.go(
        libraryRouteFor(widget.manga.itemType),
        extra: LibrarySearch(genre),
      );
      return;
    }

    final source = getSource(
      widget.manga.lang!,
      widget.manga.source!,
      widget.manga.sourceId,
    );
    if (source == null) {
      botToast(l10n.source_not_added);
      return;
    }
    // This page stays under the next one, whose bars the selection would take.
    ref.read(isLongPressedStateProvider.notifier).update(false);
    ref.read(chaptersListStateProvider.notifier).clear();
    context.push('/mangaHomeGenre', extra: (source, genre));
  }

  /// Aniyomi's header beside the chapter list: a large cover with the title
  /// centred under it.
  bool get _large => aniyomiUi && context.isTablet;

  Widget _coverCard() {
    // Large, but never so tall that the title falls out of a short window.
    final width = _large
        ? min(290.0, MediaQuery.sizeOf(context).height * 0.5 * coverAspect)
        : 100.0;
    final imageProvider = widget.manga.customCoverImage != null
        ? MemoryImage(widget.manga.customCoverImage as Uint8List)
              as ImageProvider
        : CustomExtendedNetworkImageProvider(
            toImgUrl(
              widget.manga.customCoverFromTracker ??
                  widget.manga.imageUrl ??
                  "",
            ),
            headers: widget.manga.isLocalArchive!
                ? null
                : ref.watch(
                    headersProvider(
                      source: widget.manga.source!,
                      lang: widget.manga.lang!,
                      sourceId: widget.manga.sourceId,
                    ),
                  ),
          );
    final id = widget.manga.id;
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(ShioriShape.cover),
      child: ColoredBox(
        color: context.shiori.color.ink2,
        child: Image(
          image: thumbnailProviderGlitch(imageProvider), // GLITCH
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShioriSpace.s16,
        vertical: ShioriSpace.s16,
      ),
      child: Semantics(
        button: true,
        label: widget.manga.name,
        child: GestureDetector(
          onTap: () {
            _openImage(imageProvider);
          },
          child: SizedBox(
            width: width,
            height: width / coverAspect,
            // The library cover lands here when the page opens.
            child: id == null
                ? cover
                : Hero(tag: coverHeroTag(id), flightShuttleBuilder: coverFlightShuttleGlitch, child: cover), // GLITCH
          ),
        ),
      ),
    );
  }

  Widget _titles() {
    return Column(
      crossAxisAlignment: _large
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(ShioriShape.badge),
          onTap: () {
            final name = widget.manga.name;
            if (name != null && name.trim().isNotEmpty) {
              context.push(
                '/globalSearch',
                extra: (name, widget.manga.itemType),
              );
            }
          },
          onLongPress: () async {
            final name = widget.manga.name;
            if (name != null && name.isNotEmpty) {
              await Clipboard.setData(ClipboardData(text: name));
              if (mounted) {
                botToast(context.l10n.error_reports_copied, second: 2);
              }
            }
          },
          child: Text(
            widget.manga.name!,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            textAlign: _large ? TextAlign.center : null,
            style: context.shiori.text.seriesTitle.copyWith(
              color: context.shiori.color.fg,
            ),
          ),
        ),
        widget.titleDescription,
      ],
    );
  }

  Widget _actionFavouriteAndWebview() {
    return Container(
      color: context.shiori.color.ink0,
      padding: const EdgeInsets.symmetric(horizontal: ShioriSpace.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: widget.action),
          if (!widget.isLocalArchive) Expanded(child: _smartUpdateDays()),
          _action(),
          if (widget.manga.itemType == ItemType.anime || !(ref.watch(hideDetailDiscoveryGlitchProvider).value ?? false)) // GLITCH
          Expanded(child: DetailExploreButton(manga: widget.manga)),
          if (!widget.isLocalArchive)
            Expanded(
              child: DetailHeaderAction(
                icon: Symbols.public_rounded,
                label: context.l10n.webview,
                onPressed: () async {
                  final manga = widget.manga;

                  final source = getSource(
                    widget.manga.lang!,
                    widget.manga.source!,
                    widget.manga.sourceId,
                  );
                  if (source == null) return;
                  String url = "";
                  final baseUrl = source.baseUrl;
                  final link = widget.manga.link!.getUrlWithoutDomain;
                  if (baseUrl == null) return;
                  if (baseUrl.endsWith("/") && link.startsWith("/")) {
                    url = baseUrl + link.substring(1);
                  } else if (!baseUrl.endsWith("/") && !link.startsWith("/")) {
                    url = "$baseUrl/$link";
                  } else {
                    url = "$baseUrl$link";
                  }

                  Map<String, dynamic> data = {
                    'url': url,
                    'sourceId': source.id.toString(),
                    'title': manga.name!,
                  };
                  context.push("/mangawebview", extra: data);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _smartUpdateDays() {
    return DetailHeaderAction(
      icon: Symbols.hourglass_rounded,
      // How often the series updates, as the calendar estimates it.
      label: widget.manga.smartUpdateDays != null
          ? context.l10n.every_n_days(widget.manga.smartUpdateDays!)
          : context.l10n.update_interval_unknown,
      onPressed: () =>
          context.push("/calendarScreen", extra: widget.manga.itemType),
    );
  }

  /// Tracker button
  Widget _action() {
    return StreamBuilder(
      stream: trackRepository.watchAllWithSyncId(),
      builder: (context, snapshot) {
        List<TrackPreference>? entries = snapshot.hasData ? snapshot.data! : [];
        if (entries.isEmpty) {
          return SizedBox.shrink();
        }
        return Expanded(
          child: StreamBuilder(
            stream: trackRepository.watchByMangaId(widget.manga.id!),
            builder: (context, snapshot) {
              final l10n = l10nLocalizations(context)!;
              List<Track>? trackRes = snapshot.hasData ? snapshot.data : [];
              bool isNotEmpty = trackRes!.isNotEmpty;
              return DetailHeaderAction(
                icon: isNotEmpty ? Symbols.done_rounded : Symbols.sync_rounded,
                active: isNotEmpty,
                label: isNotEmpty
                    ? trackRes.length == 1
                          ? l10n.one_tracker
                          : l10n.n_tracker(trackRes.length)
                    : l10n.tracking,
                onPressed: () {
                  _trackingDraggableMenu(entries);
                },
              );
            },
          ),
        );
      },
    );
  }

  void _openImage(ImageProvider imageProvider) {
    showMangaCoverViewer(
      context,
      manga: widget.manga,
      imageProvider: imageProvider,
    );
  }

  void _trackingDraggableMenu(List<TrackPreference>? entries) {
    openTrackingMenu(
      context: context,
      manga: widget.manga,
      entries: entries ?? const [],
    );
  }

  ImageProvider _resolveCoverProvider() {
    return widget.manga.customCoverImage != null
        ? MemoryImage(widget.manga.customCoverImage as Uint8List)
            as ImageProvider
        : CustomExtendedNetworkImageProvider(
            toImgUrl(
              widget.manga.customCoverFromTracker ??
                  widget.manga.imageUrl ??
                  '',
            ),
            headers: widget.manga.isLocalArchive!
                ? null
                : ref.watch(
                    headersProvider(
                      source: widget.manga.source!,
                      lang: widget.manga.lang!,
                      sourceId: widget.manga.sourceId,
                    ),
                  ),
          );
  }

  Future<void> _openWebView() async {
    final manga = widget.manga;
    final source = getSource(
      widget.manga.lang!,
      widget.manga.source!,
      widget.manga.sourceId,
    );
    if (source == null) return;
    final baseUrl = source.baseUrl;
    if (baseUrl == null) return;
    final link = widget.manga.link!.getUrlWithoutDomain;
    final String url;
    if (baseUrl.endsWith('/') && link.startsWith('/')) {
      url = baseUrl + link.substring(1);
    } else if (!baseUrl.endsWith('/') && !link.startsWith('/')) {
      url = '$baseUrl/$link';
    } else {
      url = '$baseUrl$link';
    }
    context.push(
      '/mangawebview',
      extra: {
        'url': url,
        'sourceId': source.id.toString(),
        'title': manga.name!,
      },
    );
  }

  Future<void> _addLocalEpisodes() async {
    final manga = widget.manga;
    if (manga.source == 'torrent') {
      addTorrent(context, manga: manga);
    } else {
      final splitChapters = manga.itemType == ItemType.novel
          ? await showSplitChaptersDialog(context)
          : true;
      if (!mounted) return;
      await ref.watch(
        importArchivesFromFileProvider(
          itemType: manga.itemType,
          manga,
          init: false,
          splitChapters: splitChapters,
        ).future,
      );
    }
  }

  /// Aniyomi's AnimeInfoBox + AnimeActionRow + ExpandableAnimeDescription.
  Widget _buildAniyomiHeader(BuildContext context, AppLocalizations l10n) {
    final imageProvider = _resolveCoverProvider();
    final isLarge = _large;
    final coverWidth = isLarge
        ? min(260.0, MediaQuery.sizeOf(context).height * 0.45 * coverAspect)
        : 100.0;
    final id = widget.manga.id;
    final coverImage = ClipRRect(
      // shiori: Aniyomi's own value, for its desktop look
      borderRadius: BorderRadius.circular(4),
      child: ColoredBox(
        // shiori: Aniyomi's own value, for its desktop look
        color: const Color(0x1F888888),
        child: Image(
          image: thumbnailProviderGlitch(imageProvider),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
    final coverWidget = Semantics(
      button: true,
      label: widget.manga.name,
      child: GestureDetector(
        onTap: () => _openImage(imageProvider),
        child: SizedBox(
          width: coverWidth,
          height: coverWidth / coverAspect,
          child: id == null
              ? coverImage
              : Hero(
                  tag: coverHeroTag(id),
                  flightShuttleBuilder: coverFlightShuttleGlitch,
                  child: coverImage,
                ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            Positioned.fill(child: AniyomiInfoBackdrop(image: imageProvider)),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: isLarge
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        coverWidget,
                        const SizedBox(height: 16),
                        _titles(),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        coverWidget,
                        const SizedBox(width: 16),
                        Expanded(child: _titles()),
                      ],
                    ),
            ),
            if (widget.isLocalArchive)
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filledTonal(
                  tooltip: l10n.edit,
                  onPressed: () => showEditLocalArchiveDialog(
                    context,
                    manga: widget.manga,
                    l10n: l10n,
                  ),
                  icon: const Icon(Symbols.edit_rounded),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: widget.action),
              if (!widget.isLocalArchive)
                Expanded(
                  child: AniyomiDetailActionButton(
                    icon: Symbols.hourglass_empty_rounded,
                    active: widget.manga.smartUpdateDays != null,
                    label: widget.manga.smartUpdateDays != null
                        ? l10n.every_n_days(widget.manga.smartUpdateDays!)
                        : l10n.update_interval_unknown,
                    onPressed: () => context.push(
                      '/calendarScreen',
                      extra: widget.manga.itemType,
                    ),
                  ),
                ),
              _aniyomiTrackingAction(),
              if (!widget.isLocalArchive)
                Expanded(
                  child: AniyomiDetailActionButton(
                    icon: Symbols.public_rounded,
                    label: l10n.webview,
                    onPressed: _openWebView,
                  ),
                ),
            ],
          ),
        ),
        AniyomiExpandableDescription(
          description: widget.manga.description,
          tags: widget.manga.genre ?? const [],
          defaultExpanded: context.isTablet,
          onTagSearchLibrary: (tag) {
            final idx = widget.manga.genre?.indexOf(tag) ?? -1;
            if (idx >= 0) _selectGenre(idx, 0, l10n);
          },
          onTagSearchSource: (tag) {
            final idx = widget.manga.genre?.indexOf(tag) ?? -1;
            if (idx >= 0) _selectGenre(idx, 1, l10n);
          },
        ),
        if (!context.isTablet)
          AniyomiItemHeader(
            manga: widget.manga,
            count: widget.chapterLength,
            enabled: !ref.watch(isLongPressedStateProvider),
            onClick: () => widget.onShowFilterMenu?.call(),
            onJumpToCurrent: widget.onJumpToCurrent,
            onAddLocal: widget.isLocalArchive ? _addLocalEpisodes : null,
          ),
      ],
    );
  }

  Widget _aniyomiTrackingAction() {
    return StreamBuilder(
      stream: trackRepository.watchAllWithSyncId(),
      builder: (context, snapshot) {
        final entries = snapshot.hasData ? snapshot.data! : <TrackPreference>[];
        if (entries.isEmpty) return const SizedBox.shrink();
        return Expanded(
          child: StreamBuilder(
            stream: trackRepository.watchByMangaId(widget.manga.id!),
            builder: (context, snapshot) {
              final l10n = l10nLocalizations(context)!;
              final trackRes = snapshot.hasData ? snapshot.data! : <Track>[];
              final tracked = trackRes.isNotEmpty;
              return AniyomiDetailActionButton(
                icon: tracked ? Symbols.done_rounded : Symbols.sync_rounded,
                active: tracked,
                label: tracked
                    ? (trackRes.length == 1
                        ? l10n.one_tracker
                        : l10n.n_tracker(trackRes.length))
                    : l10n.tracking,
                onPressed: () => _trackingDraggableMenu(entries),
              );
            },
          ),
        );
      },
    );
  }
}
