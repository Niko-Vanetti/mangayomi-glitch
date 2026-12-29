import 'dart:async';

import 'package:mangayomi/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

/// Bar, that appears at the bottom of the screen when long-pressing (selecting)
/// a Manga/Anime/Novel or Chapter/Episode
class BottomSelectBar extends StatelessWidget {
  final bool isVisible;
  final List<BottomSelectButton> actions;

  const BottomSelectBar({
    super.key,
    required this.isVisible,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    if (aniyomiUi) {
      return _AniyomiBottomActionMenu(isVisible: isVisible, actions: actions);
    }
    final tokens = context.shiori;
    final c = tokens.color;
    final height = tokens.density.rowHeight + ShioriSpace.s16;
    return AnimatedContainer(
      curve: ShioriMotion.standardCurve,
      duration: ShioriMotion.of(context, ShioriMotion.standard),
      height: isVisible ? height : 0,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.ink3,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(ShioriShape.sheet),
        ),
        border: Border(top: BorderSide(color: c.hairline)),
      ),
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: height,
        maxHeight: height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: actions,
        ),
      ),
    );
  }
}

/// Button for the BottomSelectBar
class BottomSelectButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback onPressed;

  /// Names the action for screen readers and on hover.
  final String? tooltip;

  const BottomSelectButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.shiori.color;
    return Expanded(
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        color: c.fg,
        icon: icon,
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ShioriShape.card),
          ),
          minimumSize: Size.fromHeight(context.shiori.density.rowHeight),
        ),
      ),
    );
  }
}

/// Aniyomi's `LibraryBottomActionMenu` / `EntryBottomActionMenu`:
/// `surfaceContainerHigh`, 16dp top radius, 8x12 padding, 48dp buttons with
/// hover tooltip and long-press label reveal.
class _AniyomiBottomActionMenu extends StatefulWidget {
  const _AniyomiBottomActionMenu({
    required this.isVisible,
    required this.actions,
  });

  final bool isVisible;
  final List<BottomSelectButton> actions;

  @override
  State<_AniyomiBottomActionMenu> createState() =>
      _AniyomiBottomActionMenuState();
}

class _AniyomiBottomActionMenuState extends State<_AniyomiBottomActionMenu> {
  int? _confirmIndex;
  Timer? _resetTimer;

  void _onLongPressAction(int index) {
    _resetTimer?.cancel();
    setState(() => _confirmIndex = index);
    _resetTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => _confirmIndex = null);
    });
  }

  @override
  void didUpdateWidget(_AniyomiBottomActionMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isVisible && _confirmIndex != null) {
      _resetTimer?.cancel();
      _confirmIndex = null;
    }
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnimatedSize(
      duration: ShioriMotion.of(context, const Duration(milliseconds: 220)),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: widget.isVisible
          ? Material(
              color: scheme.surfaceContainerHigh,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: EdgeInsets.fromLTRB(8, 12, 8, 12 + bottomInset),
                child: Row(
                  children: [
                    for (var i = 0; i < widget.actions.length; i++)
                      _AniyomiBottomActionButton(
                        action: widget.actions[i],
                        showLabel: _confirmIndex == i,
                        onLongPress: () => _onLongPressAction(i),
                      ),
                  ],
                ),
              ),
            )
          : const SizedBox(width: double.infinity, height: 0),
    );
  }
}

class _AniyomiBottomActionButton extends StatelessWidget {
  const _AniyomiBottomActionButton({
    required this.action,
    required this.showLabel,
    required this.onLongPress,
  });

  final BottomSelectButton action;
  final bool showLabel;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelSmall = Theme.of(context).textTheme.labelSmall;

    return TweenAnimationBuilder<double>(
      duration: ShioriMotion.of(context, const Duration(milliseconds: 200)),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(end: showLabel ? 2.0 : 1.0),
      builder: (context, weight, child) => Flexible(
        flex: (weight * 100).round(),
        fit: FlexFit.tight,
        child: child!,
      ),
      child: Tooltip(
        message: action.tooltip ?? '',
        child: InkResponse(
          onTap: action.onPressed,
          onLongPress: onLongPress,
          radius: 28,
          child: SizedBox(
            height: 48,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(color: scheme.onSurface, size: 24),
                  child: action.icon,
                ),
                AnimatedSize(
                  duration: ShioriMotion.of(
                    context,
                    const Duration(milliseconds: 160),
                  ),
                  curve: Curves.easeOutCubic,
                  child: showLabel && (action.tooltip?.isNotEmpty ?? false)
                      ? Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            action.tooltip!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // shiori: Aniyomi's own value, for its desktop look
                            style: (labelSmall ?? const TextStyle(fontSize: 11))
                                .copyWith(color: scheme.onSurface),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
