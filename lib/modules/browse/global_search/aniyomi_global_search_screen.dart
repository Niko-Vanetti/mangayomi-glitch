// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/eval/model/m_manga.dart';
import 'package:mangayomi/glitch/modules/widgets/cover_image_glitch.dart';
import 'package:mangayomi/glitch/services/isolate_service_glitch.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/source.dart';
import 'package:mangayomi/modules/browse/global_search/global_search_screen.dart';
import 'package:mangayomi/modules/library/widgets/aniyomi_search_toolbar.dart';
import 'package:mangayomi/modules/manga/home/manga_home_screen.dart';
import 'package:mangayomi/modules/manga/widgets/manga_image_card_widget.dart';
import 'package:mangayomi/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/repositories/manga_repository.dart';
import 'package:mangayomi/repositories/source_repository.dart';
import 'package:mangayomi/router/router.dart';
import 'package:mangayomi/services/fetch_gate.dart';
import 'package:mangayomi/services/search.dart';
import 'package:mangayomi/utils/constant.dart';
import 'package:mangayomi/utils/headers.dart';
import 'package:mangayomi/utils/item_type_localization.dart';
import 'package:mangayomi/utils/language.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

/// Aniyomi's Global Search screen matching `GlobalAnimeSearchScreen.kt`,
/// `GlobalAnimeSearchToolbar.kt`, `GlobalSearchResultItems.kt`,
/// `GlobalSerachCard.kt`, and `AnimeSearchScreenModel.kt`.
class AniyomiGlobalSearchScreen extends ConsumerStatefulWidget {
  const AniyomiGlobalSearchScreen({
    super.key,
    this.search,
    required this.itemType,
  });

  final String? search;
  final ItemType itemType;

  @override
  ConsumerState<AniyomiGlobalSearchScreen> createState() =>
      _AniyomiGlobalSearchScreenState();
}

enum _SourceFilter { pinnedOnly, all }

sealed class _SearchItemResult {
  const _SearchItemResult();

  bool isVisible(bool onlyShowHasResults) =>
      !onlyShowHasResults ||
      (this is _SuccessResult && !(this as _SuccessResult).isEmpty);
}

final class _LoadingResult extends _SearchItemResult {
  const _LoadingResult();
}

final class _ErrorResult extends _SearchItemResult {
  const _ErrorResult(this.message);
  final String message;
}

final class _SuccessResult extends _SearchItemResult {
  const _SuccessResult(this.items);
  final List<MManga> items;
  bool get isEmpty => items.isEmpty;
}

class _AniyomiGlobalSearchScreenState
    extends ConsumerState<AniyomiGlobalSearchScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.search ?? '',
  );
  late final bool _showNSFW = ref.read(showNSFWStateProvider);
  late final List<Source> _installedSources = sourceRepository
      .getAddedByItemType(widget.itemType);

  late _SourceFilter _sourceFilter =
      ref.read(onlyIncludePinnedSourceStateProvider)
      ? _SourceFilter.pinnedOnly
      : _SourceFilter.all;
  bool _onlyShowHasResults = false;

  String? _lastQuery;
  _SourceFilter? _lastSourceFilter;
  final Map<int, _SearchItemResult> _results = {};
  final Map<int, _SearchItemResult> _queryCache = {};
  final Set<int> _inFlightIds = {};
  List<Source> _sortedSources = const [];

  final FetchGate _fetchGate = FetchGate(4);
  GlitchRequestCancellation? _cancellation;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    final initial = (widget.search ?? '').trim();
    if (initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _search(initial);
      });
    }
  }

  @override
  void dispose() {
    _cancellation?.cancel();
    _controller.dispose();
    super.dispose();
  }

  List<Source> _getEnabledSources(_SourceFilter filter) {
    final sources = _installedSources.where((s) {
      if (s.id == null) return false;
      if (!(s.isActive ?? true)) return false;
      if (!_showNSFW && (s.isNsfw ?? false)) return false;
      if (filter == _SourceFilter.pinnedOnly && !(s.isPinned ?? false)) {
        return false;
      }
      return true;
    }).toList();
    sources.sort(_compareSources);
    return sources;
  }

  // Matches AnimeSearchScreenModel.sortComparator:
  // 1) sources with non-empty results first
  // 2) pinned sources before unpinned
  // 3) alphabetical by "${name.lowercase()} ($lang)"
  int _compareSources(Source a, Source b) {
    final resA = _results[a.id];
    final resB = _results[b.id];
    final emptyA = resA is _SuccessResult ? resA.isEmpty : true;
    final emptyB = resB is _SuccessResult ? resB.isEmpty : true;
    if (emptyA != emptyB) return emptyA ? 1 : -1;

    final notPinnedA = !(a.isPinned ?? false);
    final notPinnedB = !(b.isPinned ?? false);
    if (notPinnedA != notPinnedB) return notPinnedA ? 1 : -1;

    final keyA = '${(a.name ?? '').toLowerCase()} (${a.lang ?? ''})';
    final keyB = '${(b.name ?? '').toLowerCase()} (${b.lang ?? ''})';
    return keyA.compareTo(keyB);
  }

  void _setSourceFilter(_SourceFilter filter) {
    if (_sourceFilter == filter) return;
    setState(() => _sourceFilter = filter);
    final query = _controller.text.trim();
    if (query.isNotEmpty) {
      _search(query);
    }
  }

  void _search(String rawQuery) {
    final query = rawQuery.trim();
    if (query.isEmpty) return;

    final sameQuery = _lastQuery == query;
    if (sameQuery && _lastSourceFilter == _sourceFilter) return;

    _lastQuery = query;
    _lastSourceFilter = _sourceFilter;

    if (!sameQuery) {
      _cancellation?.cancel();
      _cancellation = GlitchRequestCancellation();
      _generation++;
      _queryCache.clear();
      _inFlightIds.clear();
    } else {
      _cancellation ??= GlitchRequestCancellation();
    }

    final sources = _getEnabledSources(_sourceFilter);
    final nextResults = <int, _SearchItemResult>{};
    for (final source in sources) {
      final id = source.id!;
      nextResults[id] = _queryCache[id] ?? const _LoadingResult();
    }

    setState(() {
      _results
        ..clear()
        ..addAll(nextResults);
      _sortedSources = List<Source>.of(sources)..sort(_compareSources);
    });

    final gen = _generation;
    final cancellation = _cancellation!;
    for (final source in sources) {
      final id = source.id!;
      if (_results[id] is _LoadingResult && _inFlightIds.add(id)) {
        unawaited(_fetchSource(source, query, gen, cancellation));
      }
    }
  }

  Future<void> _fetchSource(
    Source source,
    String query,
    int generation,
    GlitchRequestCancellation cancellation,
  ) async {
    final id = source.id!;
    await _fetchGate.acquire();
    if (!mounted || generation != _generation) {
      _inFlightIds.remove(id);
      _fetchGate.release();
      return;
    }

    _SearchItemResult result;
    try {
      final pages = await ref.read(
        searchProvider(
          source: source,
          cancellation: cancellation,
          page: 1,
          query: query,
          filterList: const [],
        ).future,
      );
      result = _SuccessResult(pages?.list ?? const <MManga>[]);
    } catch (e) {
      result = _ErrorResult(e.toString());
    } finally {
      _inFlightIds.remove(id);
      _fetchGate.release();
    }

    if (!mounted || generation != _generation) return;
    _queryCache[id] = result;
    if (!_results.containsKey(id)) return;
    setState(() {
      _results[id] = result;
      _sortedSources = List<Source>.of(_sortedSources)..sort(_compareSources);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = _sortedSources.length;
    final progress = _sortedSources
        .where((s) => _results[s.id] is! _LoadingResult)
        .length;

    final visibleSources = _sortedSources.where((s) {
      final res = _results[s.id];
      return res != null && res.isVisible(_onlyShowHasResults);
    }).toList();

    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Column(
        children: [
          ColoredBox(
            color: scheme.surface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: kToolbarHeight + topPadding,
                  child: Stack(
                    children: [
                      AniyomiSearchToolbar(
                        isSearch: true,
                        controller: _controller,
                        title: const SizedBox.shrink(),
                        autofocusOnOpen: (widget.search ?? '').trim().isEmpty,
                        onSearchClose: () => Navigator.pop(context),
                        onSearch: _search,
                        onClear: () {},
                      ),
                      if (progress > 0 && progress < total)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: LinearProgressIndicator(
                            value: progress / total,
                            minHeight: 3,
                          ),
                        ),
                    ],
                  ),
                ),
                ScrollConfiguration(
                  behavior: const _DesktopHorizontalScrollBehavior(),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      spacing: 8,
                      children: [
                        _GlobalFilterChip(
                          selected: _sourceFilter == _SourceFilter.pinnedOnly,
                          icon: Symbols.push_pin_rounded,
                          label: _pinnedChipLabel(context),
                          onTap: () =>
                              _setSourceFilter(_SourceFilter.pinnedOnly),
                        ),
                        _GlobalFilterChip(
                          selected: _sourceFilter == _SourceFilter.all,
                          icon: Symbols.done_all_rounded,
                          label: _allChipLabel(context),
                          onTap: () => _setSourceFilter(_SourceFilter.all),
                        ),
                        SizedBox(
                          height: 24,
                          child: VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: scheme.outlineVariant,
                          ),
                        ),
                        _GlobalFilterChip(
                          selected: _onlyShowHasResults,
                          icon: Symbols.filter_list_rounded,
                          label: _hasResultsChipLabel(context),
                          onTap: () => setState(
                            () => _onlyShowHasResults = !_onlyShowHasResults,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 1),
              ],
            ),
          ),
          Expanded(
            child: _buildBody(context, visibleSources, progress, total),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<Source> visibleSources,
    int progress,
    int total,
  ) {
    final l10n = l10nLocalizations(context)!;
    final activeQuery = _lastQuery ?? '';

    if (_lastQuery != null && _sortedSources.isEmpty) {
      final (String message, String hint) = switch (noSourcesReason(
        installed: _installedSources.length,
        pinnedOnly: _sourceFilter == _SourceFilter.pinnedOnly,
      )) {
        NoSourcesReason.noneInstalled => (
          l10n.global_search_no_sources(widget.itemType.localized(l10n)),
          l10n.global_search_no_sources_hint,
        ),
        NoSourcesReason.nonePinned => (
          l10n.global_search_only_pinned(_installedSources.length),
          l10n.global_search_only_pinned_hint,
        ),
        NoSourcesReason.allNsfw => (
          l10n.global_search_all_nsfw,
          l10n.global_search_all_nsfw_hint,
        ),
      };
      return AniyomiEmptyScreen(message: '$message\n$hint');
    }

    if (_lastQuery != null &&
        visibleSources.isEmpty &&
        total > 0 &&
        progress >= total) {
      return AniyomiEmptyScreen(message: _noResultsFoundLabel(context));
    }

    return ListView.builder(
      padding: pageBottomInsets(context),
      itemCount: visibleSources.length,
      itemBuilder: (context, index) {
        final source = visibleSources[index];
        final result = _results[source.id] ?? const _LoadingResult();
        return _AniyomiGlobalSearchResultItem(
          key: ValueKey(source.id),
          source: source,
          result: result,
          onClickSource: () {
            Navigator.push(
              context,
              createRoute(
                page: MangaHomeScreen(
                  query: activeQuery,
                  source: source,
                  isSearch: activeQuery.isNotEmpty,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _GlobalFilterChip extends StatelessWidget {
  const _GlobalFilterChip({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilterChip(
      selected: selected,
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: selected ? Colors.transparent : scheme.outline),
      backgroundColor: Colors.transparent,
      selectedColor: scheme.secondaryContainer,
      avatar: Icon(
        icon,
        size: 18,
        color: selected ? scheme.onSecondaryContainer : scheme.primary,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: selected ? scheme.onSecondaryContainer : scheme.onSurface,
        ),
      ),
      onSelected: (_) => onTap(),
    );
  }
}

/// Source header row (title + language + forward arrow) with its result body.
class _AniyomiGlobalSearchResultItem extends StatelessWidget {
  const _AniyomiGlobalSearchResultItem({
    super.key,
    required this.source,
    required this.result,
    required this.onClickSource,
  });

  final Source source;
  final _SearchItemResult result;
  final VoidCallback onClickSource;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onClickSource,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 16,
              end: 4,
              top: 4,
              bottom: 4,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        source.name ?? '',
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        languageName(context, source.lang ?? ''),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: source.name,
                  onPressed: onClickSource,
                  icon: const Icon(Symbols.arrow_forward_rounded),
                ),
              ],
            ),
          ),
        ),
        switch (result) {
          _LoadingResult() => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          _ErrorResult(:final message) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Symbols.error_rounded, color: scheme.onSurface),
                const SizedBox(height: 4),
                Text(
                  message.trim().isEmpty
                      ? _unknownErrorLabel(context)
                      : message,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          _SuccessResult(:final items) when items.isEmpty => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(_noResultsFoundLabel(context)),
          ),
          _SuccessResult(:final items) => _AniyomiGlobalSearchCardRow(
            titles: items,
            source: source,
          ),
        },
      ],
    );
  }
}

/// Horizontal row of 96dp cards supporting mouse drag and Shift+wheel scroll.
class _AniyomiGlobalSearchCardRow extends StatefulWidget {
  const _AniyomiGlobalSearchCardRow({
    required this.titles,
    required this.source,
  });

  final List<MManga> titles;
  final Source source;

  @override
  State<_AniyomiGlobalSearchCardRow> createState() =>
      _AniyomiGlobalSearchCardRowState();
}

class _AniyomiGlobalSearchCardRowState
    extends State<_AniyomiGlobalSearchCardRow> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent ||
        !HardwareKeyboard.instance.isShiftPressed ||
        !_scrollController.hasClients) {
      return;
    }
    final delta = event.scrollDelta.dx != 0
        ? event.scrollDelta.dx
        : event.scrollDelta.dy;
    if (delta == 0) return;

    final position = _scrollController.position;
    final target = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;

    // Claim the signal so the outer vertical list does not scroll too.
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      (_) => _scrollController.jumpTo(target),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textHeight = MediaQuery.textScalerOf(context).scale(18) * 3;
    // 16 list padding + 8 card padding + 132 cover (88 * 3/2) + 8 title padding + 4 buffer.
    final rowHeight = 168.0 + textHeight;
    return Listener(
      onPointerSignal: _onPointerSignal,
      child: SizedBox(
        height: rowHeight,
        child: ScrollConfiguration(
          behavior: const _DesktopHorizontalScrollBehavior(),
          child: ListView.separated(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            itemCount: widget.titles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 4),
            itemBuilder: (context, index) => _AniyomiGlobalSearchCard(
              manga: widget.titles[index],
              source: widget.source,
            ),
          ),
        ),
      ),
    );
  }
}

/// 96dp cover card with 3-line title, library badge, and 0.34 alpha for
/// favourites, matching `GlobalSerachCard.kt` and `CommonEntryItem.kt`.
class _AniyomiGlobalSearchCard extends ConsumerStatefulWidget {
  const _AniyomiGlobalSearchCard({
    required this.manga,
    required this.source,
  });

  final MManga manga;
  final Source source;

  @override
  ConsumerState<_AniyomiGlobalSearchCard> createState() =>
      _AniyomiGlobalSearchCardState();
}

class _AniyomiGlobalSearchCardState
    extends ConsumerState<_AniyomiGlobalSearchCard>
    with AutomaticKeepAliveClientMixin {
  static const _cardWidth = 96.0;
  static const _coverWidth = 88.0;
  static const _coverHeight = 132.0;
  static const _browseFavoriteCoverAlpha = 0.34;
  static const _coverPlaceholderColor = Color(0x1F888888);

  void _open() {
    pushToMangaReaderDetail(
      ref: ref,
      context: context,
      getManga: widget.manga,
      lang: widget.source.lang ?? '',
      itemType: widget.source.itemType,
      useMaterialRoute: true,
      source: widget.source.name ?? '',
      sourceId: widget.source.id,
    );
  }

  void _quickAddToLibrary() {
    pushToMangaReaderDetail(
      ref: ref,
      context: context,
      getManga: widget.manga,
      lang: widget.source.lang ?? '',
      itemType: widget.source.itemType,
      source: widget.source.name ?? '',
      sourceId: widget.source.id,
      addToFavourite: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = l10nLocalizations(context)!;

    return SizedBox(
      width: _cardWidth,
      child: StreamBuilder<List<Manga>>(
        stream: mangaRepository.watchFavoritesByItemTypeAndName(
          widget.source.itemType,
          widget.manga.name,
        ),
        builder: (context, snapshot) {
          final favorites = snapshot.data ?? const <Manga>[];
          final sameSource = favorites.where(
            (m) =>
                m.lang == widget.source.lang && m.source == widget.source.name,
          );
          final matched = sameSource.isNotEmpty
              ? sameSource.first
              : (favorites.isNotEmpty ? favorites.first : null);
          final hasData = matched != null;
          final isFavorite = hasData && (matched.favorite ?? false);

          final Widget coverImage =
              hasData && matched.customCoverImage != null
              ? Image.memory(
                  matched.customCoverImage as Uint8List,
                  width: _coverWidth,
                  height: _coverHeight,
                  fit: BoxFit.cover,
                )
              : cachedCoverImageGlitch(
                  headers: ref.watch(
                    headersProvider(
                      source: widget.source.name ?? '',
                      lang: widget.source.lang ?? '',
                      sourceId: widget.source.id,
                    ),
                  ),
                  imageUrl: toImgUrl(
                    hasData
                        ? matched.customCoverFromTracker ??
                              matched.imageUrl ??
                              ''
                        : widget.manga.imageUrl ?? '',
                  ),
                  width: _coverWidth,
                  height: _coverHeight,
                  fit: BoxFit.cover,
                );

          return Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _open,
              onLongPress: _quickAddToLibrary,
              onSecondaryTap: _quickAddToLibrary,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 2 / 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Opacity(
                            opacity: isFavorite
                                ? _browseFavoriteCoverAlpha
                                : 1.0,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: ColoredBox(
                                color: _coverPlaceholderColor,
                                child: coverImage,
                              ),
                            ),
                          ),
                          if (isFavorite)
                            PositionedDirectional(
                              top: 4,
                              start: 4,
                              child: Tooltip(
                                message: l10n.in_library,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.secondary,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Icon(
                                    Symbols.collections_bookmark_rounded,
                                    size: 13,
                                    color: scheme.onSecondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        widget.manga.name ?? '',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style:
                            (theme.textTheme.titleSmall ?? const TextStyle())
                                .copyWith(
                                  fontSize: 12,
                                  height: 18 / 12,
                                  color: scheme.onSurface,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

class _DesktopHorizontalScrollBehavior extends MaterialScrollBehavior {
  const _DesktopHorizontalScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

bool _isSpanish(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'es';

String _pinnedChipLabel(BuildContext context) =>
    _isSpanish(context) ? 'Ancladas' : 'Pinned';

String _allChipLabel(BuildContext context) =>
    _isSpanish(context) ? 'Todos' : 'All';

String _hasResultsChipLabel(BuildContext context) =>
    _isSpanish(context) ? 'Con resultados' : 'Has results';

String _noResultsFoundLabel(BuildContext context) =>
    _isSpanish(context) ? 'No se encontraron resultados' : 'No results found';

String _unknownErrorLabel(BuildContext context) =>
    _isSpanish(context) ? 'Error desconocido' : 'Unknown error';
