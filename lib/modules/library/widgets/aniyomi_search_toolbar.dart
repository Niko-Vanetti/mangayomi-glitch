// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:shiori/shiori.dart';

/// Shared Aniyomi-style search app bar matching `presentation/components/AppBar.kt`.
///
/// While searching, the back arrow replaces the leading button, a borderless
/// 18sp text field fills the title, a clear (X) icon resets the text while
/// keeping focus (hidden when empty), and the regular actions remain visible.
/// Enter submits, Escape or the back arrow closes search, and Ctrl+F opens
/// or focuses it on desktop.
class AniyomiSearchToolbar extends StatefulWidget
    implements PreferredSizeWidget {
  const AniyomiSearchToolbar({
    super.key,
    required this.isSearch,
    required this.controller,
    required this.title,
    this.onSearchOpen,
    this.onSearchClose,
    this.onChanged,
    this.onSearch,
    this.onClear,
    this.navigateUp,
    this.searchEnabled = true,
    this.onShortcutSearch,
    this.placeholderText,
    this.actions = const [],
    this.bottom,
    this.autofocusOnOpen = true,
  });

  final bool isSearch;
  final TextEditingController controller;
  final Widget title;
  final VoidCallback? onSearchOpen;
  final VoidCallback? onSearchClose;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSearch;
  final VoidCallback? onClear;
  final VoidCallback? navigateUp;
  final bool searchEnabled;

  /// Invoked on desktop Ctrl+F when [searchEnabled] is false (e.g. Browse
  /// Sources opening Global Search).
  final VoidCallback? onShortcutSearch;
  final String? placeholderText;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;

  /// Whether the field requests focus immediately when built in search mode.
  final bool autofocusOnOpen;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  State<AniyomiSearchToolbar> createState() => _AniyomiSearchToolbarState();
}

class _AniyomiSearchToolbarState extends State<AniyomiSearchToolbar> {
  final FocusNode _focusNode = FocusNode();
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    if (widget.isSearch && widget.autofocusOnOpen) {
      _requestFieldFocus();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    final tickerEnabled = TickerMode.of(context);
    _isActive = isCurrentRoute && tickerEnabled;
  }

  @override
  void didUpdateWidget(AniyomiSearchToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isSearch && widget.isSearch) {
      _requestFieldFocus();
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _focusNode.dispose();
    super.dispose();
  }

  void _requestFieldFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.isSearch) {
        _focusNode.requestFocus();
      }
    });
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted || !_isActive) return false;

    final keyboard = HardwareKeyboard.instance;
    final primaryModifier = isApple
        ? keyboard.isMetaPressed &&
              !keyboard.isControlPressed &&
              !keyboard.isAltPressed
        : keyboard.isControlPressed &&
              !keyboard.isAltPressed &&
              !keyboard.isMetaPressed;

    if (isDesktop &&
        primaryModifier &&
        event.logicalKey == LogicalKeyboardKey.keyF) {
      if (widget.searchEnabled) {
        if (widget.isSearch) {
          _focusNode.requestFocus();
          widget.controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: widget.controller.text.length,
          );
        } else {
          widget.onSearchOpen?.call();
        }
        return true;
      }
      if (widget.onShortcutSearch != null) {
        widget.onShortcutSearch!();
        return true;
      }
    }

    if (widget.isSearch && event.logicalKey == LogicalKeyboardKey.escape) {
      // Let an open overflow menu dismiss itself before closing search.
      final focusedContext = FocusManager.instance.primaryFocus?.context;
      if (focusedContext?.findAncestorWidgetOfExactType<MenuItemButton>() !=
          null) {
        return false;
      }
      if (widget.onSearchClose != null) {
        widget.onSearchClose!();
        return true;
      }
    }

    return false;
  }

  void _submitSearch(String value) {
    if (value.trim().isEmpty) return;
    widget.onSearch?.call(value);
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = l10nLocalizations(context)!;
    final materialL10n = MaterialLocalizations.of(context);
    final fieldStyle =
        (Theme.of(context).textTheme.titleMedium ?? const TextStyle()).copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w400,
          fontSize: 18,
        );

    final Widget? leading;
    if (widget.isSearch) {
      leading = IconButton(
        tooltip: materialL10n.backButtonTooltip,
        onPressed: widget.onSearchClose,
        icon: const Icon(Symbols.arrow_back_rounded),
      );
    } else if (widget.navigateUp != null) {
      leading = IconButton(
        tooltip: materialL10n.backButtonTooltip,
        onPressed: widget.navigateUp,
        icon: const Icon(Symbols.arrow_back_rounded),
      );
    } else {
      leading = null;
    }

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: leading,
      title: widget.isSearch
          ? TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              style: fieldStyle,
              cursorColor: scheme.onSurface,
              maxLines: 1,
              textInputAction: TextInputAction.search,
              onChanged: widget.onChanged,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: widget.placeholderText ?? l10n.search,
                hintStyle: fieldStyle.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.78),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            )
          : widget.title,
      actions: [
        if (widget.searchEnabled && !widget.isSearch)
          IconButton(
            tooltip: materialL10n.searchFieldLabel,
            onPressed: widget.onSearchOpen,
            icon: const Icon(Symbols.search_rounded),
          )
        else if (widget.searchEnabled && widget.isSearch)
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.controller,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: materialL10n.clearButtonTooltip,
                onPressed: () {
                  widget.controller.clear();
                  widget.onClear?.call();
                  _focusNode.requestFocus();
                },
                icon: const Icon(Symbols.close_rounded),
              );
            },
          ),
        ...widget.actions,
      ],
      bottom: widget.bottom,
    );
  }
}

/// Aniyomi's `EmptyScreen.kt`: a random kaomoji face over a centred message.
class AniyomiEmptyScreen extends StatefulWidget {
  const AniyomiEmptyScreen({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<AniyomiEmptyScreen> createState() => _AniyomiEmptyScreenState();
}

class _AniyomiEmptyScreenState extends State<AniyomiEmptyScreen> {
  static const _errorFaces = <String>[
    '(･o･;)',
    'Σ(ಠ_ಠ)',
    'ಥ_ಥ',
    '(˘･_･˘)',
    '(；￣Д￣)',
    '(･Д･。',
    '(╬ಠ益ಠ)',
    '(╥﹏╥)',
    '(⋟﹏⋞)',
    'Ò︵Ó',
    ' ˙ᯅ˙)',
    '(¬_¬)',
  ];

  late final String _face = _errorFaces[Random().nextInt(_errorFaces.length)];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
        ).add(pageBottomInsets(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: Opacity(
                opacity: 0.78,
                child: Text(_face, style: textTheme.displayMedium),
              ),
            ),
            Baseline(
              baseline: 24,
              baselineType: TextBaseline.alphabetic,
              child: Opacity(
                opacity: 0.78,
                child: Text(
                  widget.message,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            if (widget.actionLabel != null && widget.onAction != null) ...[
              const SizedBox(height: 24),
              TextButton(
                onPressed: widget.onAction,
                child: Text(widget.actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
