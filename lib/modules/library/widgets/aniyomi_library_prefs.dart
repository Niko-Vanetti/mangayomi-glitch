// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/glitch/services/file_setting_glitch.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:material_ui/material_ui.dart';

/// Private localization fallback for strings missing from AppLocalizations.
String aniyomiTr(
  BuildContext context, {
  required String en,
  required String es,
}) {
  return Localizations.localeOf(context).languageCode == 'es' ? es : en;
}

/// Tracks whether the desktop user explicitly toggled "Show category tabs".
///
/// Old Mangayomi Settings defaulted `libraryShowCategoryTabs` to `false`, so on
/// desktop we ignore that stored `false` until the user explicitly chooses a
/// value here. Stored in a tiny local file so Isar schema stays untouched.
class AniyomiCategoryTabsOverrideNotifier
    extends Notifier<Map<ItemType, bool?>> {
  final Map<ItemType, FileSettingGlitch<bool?>> _stores = {};
  final Set<ItemType> _loaded = {};

  FileSettingGlitch<bool?> _storeFor(ItemType itemType) => _stores.putIfAbsent(
    itemType,
    () => FileSettingGlitch<bool?>(
      'aniyomi_category_tabs_${itemType.name}',
      null,
      (text) {
        final trimmed = text.trim();
        if (trimmed == 'true') return true;
        if (trimmed == 'false') return false;
        return null;
      },
      (value) => value,
    ),
  );

  @override
  Map<ItemType, bool?> build() {
    for (final type in ItemType.values) {
      if (_loaded.add(type)) {
        final store = _storeFor(type);
        store.load().then((_) {
          if (ref.mounted && store.current != state[type]) {
            state = {...state, type: store.current};
          }
        });
      }
    }
    return {for (final type in ItemType.values) type: _storeFor(type).current};
  }

  Future<void> setExplicit(ItemType itemType, bool value) async {
    state = {...state, itemType: value};
    await _storeFor(itemType).save(value);
  }
}

final aniyomiCategoryTabsOverrideProvider =
    NotifierProvider<AniyomiCategoryTabsOverrideNotifier, Map<ItemType, bool?>>(
      AniyomiCategoryTabsOverrideNotifier.new,
    );

/// Resolves whether category tabs should be shown on desktop (`aniyomiUi`).
///
/// Defaults to `true` when the user never explicitly toggled the setting on
/// desktop, ignoring the legacy `false` default in Settings.
bool resolveAniyomiShowCategoryTabs(
  WidgetRef ref, {
  required ItemType itemType,
  required bool storedShowCategoryTabs,
}) {
  final override = ref.watch(aniyomiCategoryTabsOverrideProvider)[itemType];
  if (override != null) return override;
  // Legacy Settings defaults to false, so show tabs until user opts out.
  return true;
}

/// Data for a single tab in [AniyomiLibraryTabs].
class AniyomiTabItem {
  const AniyomiTabItem({required this.label, this.count});

  final String label;
  final int? count;
}

/// Aniyomi's `LibraryTabs` (`PrimaryScrollableTabRow` + `TabText` + full-width
/// `HorizontalDivider`), adapted to PC with mouse-wheel horizontal scrolling.
class AniyomiLibraryTabs extends StatefulWidget {
  const AniyomiLibraryTabs({
    super.key,
    required this.controller,
    required this.tabs,
  });

  final TabController controller;
  final List<AniyomiTabItem> tabs;

  @override
  State<AniyomiLibraryTabs> createState() => _AniyomiLibraryTabsState();
}

class _AniyomiLibraryTabsState extends State<AniyomiLibraryTabs> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _rowKey = GlobalKey();
  List<GlobalKey> _tabKeys = const [];
  List<GlobalKey> _contentKeys = const [];
  int _lastScrolledIndex = -1;

  @override
  void initState() {
    super.initState();
    _syncKeys();
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {});
      _scrollSelectedIntoView(animate: false);
    });
  }

  @override
  void didUpdateWidget(AniyomiLibraryTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
    if (oldWidget.tabs.length != widget.tabs.length) {
      _syncKeys();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {});
        _scrollSelectedIntoView(animate: false);
      });
    } else if (_tabsChanged(oldWidget.tabs, widget.tabs)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  bool _tabsChanged(List<AniyomiTabItem> a, List<AniyomiTabItem> b) {
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i].label != b[i].label || a[i].count != b[i].count) return true;
    }
    return false;
  }

  void _syncKeys() {
    _tabKeys = List.generate(widget.tabs.length, (_) => GlobalKey());
    _contentKeys = List.generate(widget.tabs.length, (_) => GlobalKey());
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (widget.controller.index != _lastScrolledIndex) {
      _scrollSelectedIntoView(animate: true);
    }
  }

  void _scrollSelectedIntoView({required bool animate}) {
    final index = widget.controller.index;
    if (index < 0 || index >= _tabKeys.length) return;
    _lastScrolledIndex = index;
    final tabContext = _tabKeys[index].currentContext;
    if (tabContext == null) return;
    Scrollable.ensureVisible(
      tabContext,
      alignment: 0.5,
      alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      duration: animate ? const Duration(milliseconds: 220) : Duration.zero,
      curve: Curves.easeOutCubic,
    );
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final delta = event.scrollDelta.dy != 0
        ? event.scrollDelta.dy
        : event.scrollDelta.dx;
    if (delta == 0) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      if (!mounted) return;
      if (_scrollController.hasClients &&
          _scrollController.position.maxScrollExtent > 0) {
        final target = (_scrollController.offset + delta).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        _scrollController.jumpTo(target);
      } else if (widget.tabs.length > 1) {
        final step = delta > 0 ? 1 : -1;
        final next = (widget.controller.index + step).clamp(
          0,
          widget.tabs.length - 1,
        );
        if (next != widget.controller.index) {
          widget.controller.animateTo(next);
        }
      }
    });
  }

  (double left, double width)? _measureContent(int index) {
    if (index < 0 || index >= _contentKeys.length) return null;
    final rowBox = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _contentKeys[index].currentContext?.findRenderObject() as RenderBox?;
    if (rowBox == null ||
        itemBox == null ||
        !rowBox.attached ||
        !itemBox.attached) {
      return null;
    }
    final offset = itemBox.localToGlobal(Offset.zero, ancestor: rowBox);
    return (offset.dx, itemBox.size.width);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pillAlpha = dark ? 0.12 : 0.08;
    final animation = widget.controller.animation;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 48,
          child: Listener(
            onPointerSignal: _handlePointerSignal,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                scrollbars: false,
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                child: AnimatedBuilder(
                  animation: animation ?? widget.controller,
                  builder: (context, _) {
                    final maxIndex = (widget.tabs.length - 1).clamp(0, 9999);
                    final animValue = (animation?.value ??
                            widget.controller.index.toDouble())
                        .clamp(0.0, maxIndex.toDouble());
                    final selectedIndex = animValue.round();
                    final fromIdx = animValue.floor();
                    final toIdx = animValue.ceil();
                    final t = animValue - fromIdx;

                    final fromRect = _measureContent(fromIdx);
                    final toRect = _measureContent(toIdx);
                    double? indicatorLeft;
                    double? indicatorWidth;
                    if (fromRect != null && toRect != null) {
                      indicatorLeft =
                          fromRect.$1 + (toRect.$1 - fromRect.$1) * t;
                      indicatorWidth =
                          fromRect.$2 + (toRect.$2 - fromRect.$2) * t;
                    } else if (fromRect != null) {
                      indicatorLeft = fromRect.$1;
                      indicatorWidth = fromRect.$2;
                    }

                    return Stack(
                      children: [
                        Row(
                          key: _rowKey,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < widget.tabs.length; i++)
                              _buildTab(
                                index: i,
                                item: widget.tabs[i],
                                selected: i == selectedIndex,
                                scheme: scheme,
                                pillAlpha: pillAlpha,
                                drawFallbackIndicator:
                                    indicatorLeft == null &&
                                    i == selectedIndex,
                              ),
                          ],
                        ),
                        if (indicatorLeft != null && indicatorWidth != null)
                          Positioned(
                            left: indicatorLeft,
                            bottom: 0,
                            width: indicatorWidth,
                            height: 3,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
      ],
    );
  }

  Widget _buildTab({
    required int index,
    required AniyomiTabItem item,
    required bool selected,
    required ColorScheme scheme,
    required double pillAlpha,
    required bool drawFallbackIndicator,
  }) {
    // M3 PrimaryScrollableTabRow: 48dp height, 14sp medium text, 16dp horizontal
    // padding, TabText pill with 4dp start padding, 6x1 inner padding, 10sp text.
    final textStyle = TextStyle(
      fontFamily: Theme.of(context).textTheme.titleSmall?.fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      height: 20 / 14,
      letterSpacing: 0.1,
      color: selected ? scheme.primary : scheme.onSurface,
    );

    return Material(
      key: _tabKeys[index],
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => widget.controller.animateTo(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  key: _contentKeys[index],
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle,
                    ),
                    if (item.count != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 4),
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: scheme.onSurface.withValues(
                              alpha: pillAlpha,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            child: Text(
                              '${item.count}',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: textStyle.fontFamily,
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                                height: 14 / 10,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (drawFallbackIndicator)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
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
