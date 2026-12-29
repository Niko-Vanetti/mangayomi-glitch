import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import 'alphas.dart';
import 'aniyomi_schemes.dart';
import 'components/tab_indicator.dart';
import 'page_transitions.dart';
import 'tokens.dart';

/// The sub-theme settings both brightnesses share.
///
/// Shapes come from [ShioriShape], so every Material dialog, sheet, card,
/// menu and field in the app takes Shiori's radii without its screen being
/// touched. Tinting the surfaces changes colour only, never shape.
const _subThemes = FlexSubThemesData(
  blendOnLevel: 10,
  thinBorderWidth: 2.0,
  unselectedToggleIsColored: true,
  inputDecoratorRadius: ShioriShape.card,
  // Material chips are filters and choices, which Shiori draws as pills.
  chipRadius: ShioriShape.pill,
  cardRadius: ShioriShape.card,
  popupMenuRadius: ShioriShape.card,
  menuRadius: ShioriShape.card,
  tooltipRadius: ShioriShape.badge,
  snackBarRadius: ShioriShape.card,
  dialogRadius: ShioriShape.sheet,
  datePickerDialogRadius: ShioriShape.sheet,
  timePickerDialogRadius: ShioriShape.sheet,
  bottomSheetRadius: ShioriShape.sheet,
);

/// Builds the app's theme for one brightness.
///
/// [colors] is the user's palette. With [tintSurfaces] off, the Shiori
/// default, it only drives the accent roles and every surface comes from
/// [ShioriNeutrals]; [blendLevel] then has nothing to blend and is ignored.
/// With it on, the palette colours the surfaces too, at [blendLevel], as the
/// app did before Shiori.
///
/// Either way the theme carries [ShioriTokens], so `context.shiori` always
/// works. The font is set to [fontFamily] if provided, otherwise
/// [shioriFontFamily].
///
/// With [aniyomi] the interface takes Aniyomi's type, tabs and floating
/// button; with [aniyomiScheme] also its colours, surfaces included, in place
/// of [colors].
ThemeData buildShioriTheme({
  required Brightness brightness,
  required FlexSchemeColor colors,
  required bool tintSurfaces,
  required int blendLevel,
  required ShioriDensity density,
  bool pureBlack = false,
  String? fontFamily,
  bool aniyomi = false,
  AniyomiScheme? aniyomiScheme,
}) {
  final resolvedFontFamily =
      fontFamily ?? (aniyomi ? aniyomiFontFamily : shioriFontFamily);
  final light = brightness == Brightness.light;
  final pure = !light && pureBlack;

  if (aniyomi && aniyomiScheme != null) {
    var scheme = aniyomiScheme.of(brightness);
    // Aniyomi's own pure black: the bar behind the navigation stays a step
    // off it, as content scrolls under it.
    if (pure) {
      // shiori: Aniyomi's own value, for its desktop look
      const raised = Color(0xFF0C0C0C);
      scheme = scheme.copyWith(
        // shiori: Aniyomi's own value, for its desktop look
        surface: const Color(0xFF000000),
        // shiori: Aniyomi's own value, for its desktop look
        onSurface: const Color(0xFFFFFFFF),
        surfaceContainerLowest: raised,
        surfaceContainerLow: raised,
        surfaceContainer: raised,
        // shiori: Aniyomi's own value, for its desktop look
        surfaceContainerHigh: const Color(0xFF131313),
        // shiori: Aniyomi's own value, for its desktop look
        surfaceContainerHighest: const Color(0xFF1B1B1B),
      );
    }
    final build = light ? FlexThemeData.light : FlexThemeData.dark;
    return _withTokens(
      build(
        colorScheme: scheme,
        blendLevel: 0,
        scaffoldBackground: scheme.surface,
        appBarOpacity: 0.00,
        subThemesData: _subThemes,
        useMaterial3ErrorColors: true,
        visualDensity: FlexColorScheme.comfortablePlatformDensity,
        useMaterial3: true,
        fontFamily: resolvedFontFamily,
      ),
      density,
      resolvedFontFamily,
      aniyomi: true,
    );
  }

  if (tintSurfaces) {
    final theme = light
        ? FlexThemeData.light(
            colors: colors,
            surfaceMode: FlexSurfaceMode.highScaffoldLevelSurface,
            blendLevel: blendLevel,
            appBarOpacity: 0.00,
            subThemesData: _subThemes,
            useMaterial3ErrorColors: true,
            visualDensity: FlexColorScheme.comfortablePlatformDensity,
            useMaterial3: true,
            fontFamily: resolvedFontFamily,
          )
        : FlexThemeData.dark(
            colors: colors,
            surfaceMode: FlexSurfaceMode.level,
            // Pure black means pure black: a blend chosen beforehand would
            // otherwise go on tinting every surface that is not the
            // scaffold. The stored level is left alone, so turning pure
            // black off restores it.
            blendLevel: pure ? 0 : blendLevel,
            appBarOpacity: 0.00,
            darkIsTrueBlack: pure,
            subThemesData: _subThemes,
            useMaterial3ErrorColors: true,
            visualDensity: FlexColorScheme.comfortablePlatformDensity,
            useMaterial3: true,
            fontFamily: resolvedFontFamily,
          );
    return _withTokens(theme, density, resolvedFontFamily, aniyomi: aniyomi);
  }

  final neutrals = ShioriNeutrals.of(brightness, pureBlack: pure);
  // The palette's full Material 3 scheme, so primary, secondary, tertiary
  // and their containers are exactly what the palette produces; only the
  // surface roles are swapped for the neutral ramp.
  final paletteScheme = light
      ? FlexColorScheme.light(
          colors: colors,
          useMaterial3: true,
          useMaterial3ErrorColors: true,
        ).toScheme
      : FlexColorScheme.dark(
          colors: colors,
          useMaterial3: true,
          useMaterial3ErrorColors: true,
        ).toScheme;
  final scheme = neutrals.applyTo(paletteScheme);

  final theme = light
      ? FlexThemeData.light(
          colorScheme: scheme,
          blendLevel: 0,
          scaffoldBackground: neutrals.ground,
          appBarOpacity: 0.00,
          subThemesData: _subThemes,
          useMaterial3ErrorColors: true,
          visualDensity: FlexColorScheme.comfortablePlatformDensity,
          useMaterial3: true,
          fontFamily: resolvedFontFamily,
        )
      : FlexThemeData.dark(
          colorScheme: scheme,
          blendLevel: 0,
          scaffoldBackground: neutrals.ground,
          appBarOpacity: 0.00,
          subThemesData: _subThemes,
          useMaterial3ErrorColors: true,
          visualDensity: FlexColorScheme.comfortablePlatformDensity,
          useMaterial3: true,
          fontFamily: resolvedFontFamily,
        );
  return _withTokens(theme, density, resolvedFontFamily, aniyomi: aniyomi);
}

ThemeData _withTokens(
  ThemeData theme,
  ShioriDensity density,
  String fontFamily, {
  bool aniyomi = false,
}) {
  final colors = ShioriColors.fromScheme(
    theme.colorScheme,
    ground: theme.scaffoldBackgroundColor,
    aniyomi: aniyomi,
  );
  final text = aniyomi
      ? ShioriType.aniyomi(fontFamily: fontFamily)
      : ShioriType.scaled(density.typeScale, fontFamily: fontFamily);
  final themed = theme.copyWith(
    textTheme: _materialTextTheme(theme.textTheme, text),
    // App bars title a screen in the section size: the screen's own large
    // title, where it has one, is set in the content.
    // A rule between rows is a hairline, as everywhere Shiori draws one;
    // Material's default is a full-strength outline.
    dividerColor: colors.hairline,
    dividerTheme: DividerThemeData(color: colors.hairline, thickness: 0.5),
    appBarTheme: theme.appBarTheme.copyWith(
      titleTextStyle: text.section.copyWith(color: colors.fg),
    ),
    // A floating action is the screen's main one: the accent, as a primary
    // button, read on it with onAccent and round as a pill. Material's own
    // primary container drew it a darker shade than every other button.
    // Every page moves on Shiori's shared axis, the same on every platform,
    // so a screen opened from More moves as one opened from the library.
    // Pages move on Material's shared axis, as Mihon's do, everywhere but
    // Apple, which keeps Cupertino's and its edge swipe back.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: ShioriPageTransitionsBuilder(),
        TargetPlatform.fuchsia: ShioriPageTransitionsBuilder(),
        TargetPlatform.linux: ShioriPageTransitionsBuilder(),
        TargetPlatform.windows: ShioriPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.accent,
      foregroundColor: colors.onAccent,
      extendedTextStyle: text.row.copyWith(fontWeight: FontWeight.w700),
      shape: const StadiumBorder(),
    ),
    // Tabs, the second level of switching under a segmented control: the
    // current one on a pill tinted with the accent and set in accent ink,
    // the rest muted, no rule across the width. The pill follows a swipe
    // between pages as the underline did.
    tabBarTheme: TabBarThemeData(
      labelColor: colors.accentInk,
      unselectedLabelColor: colors.fgMuted,
      labelStyle: text.row.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle: text.row.copyWith(fontWeight: FontWeight.w500),
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      // TabBar wraps each tab in an Expanded InkWell without a rectCallback,
      // so a non-transparent overlayColor would paint across the entire half-
      // or third-screen cell. Instead, suppress the full-cell highlight and
      // paint the press feedback via ShioriTabSplashFactory strictly inside
      // the indicator's pill bounds.
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: ShioriTabSplashFactory(
        color: colors.fg.withValues(alpha: Alphas.tint),
        height: 32 * density.typeScale,
      ),
      splashBorderRadius: BorderRadius.circular(ShioriShape.pill),
      indicator: ShioriTabIndicator(
        color: colors.accent.withValues(alpha: Alphas.accentTint),
        height: 32 * density.typeScale,
      ),
    ),
    // Rows, the bulk of every settings screen: a title in the body size, a
    // muted caption under it, icons that step back from the text.
    listTileTheme: ListTileThemeData(
      titleTextStyle: text.body.copyWith(
        color: colors.fg,
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
      subtitleTextStyle: text.meta.copyWith(color: colors.fgMuted),
      leadingAndTrailingTextStyle: text.meta.copyWith(color: colors.fgMuted),
      iconColor: colors.fgMuted,
      selectedColor: colors.accentInk,
      minTileHeight: density.rowHeight,
      contentPadding: const EdgeInsets.symmetric(horizontal: ShioriSpace.s16),
    ),
    extensions: [
      ...theme.extensions.values,
      ShioriTokens(
        color: colors,
        density: density,
        fontFamily: fontFamily,
        aniyomi: aniyomi,
      ),
    ],
  );
  return aniyomi ? _aniyomiParts(themed, text) : themed;
}

/// The parts Aniyomi shapes differently from Shiori: underlined tabs over a
/// rule, Material 3's floating button, and a toned navigation rail.
ThemeData _aniyomiParts(ThemeData theme, ShioriType text) {
  final scheme = theme.colorScheme;
  final label = text.row.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );
  return theme.copyWith(
    appBarTheme: theme.appBarTheme.copyWith(
      titleTextStyle: text.screenTitle.copyWith(color: scheme.onSurface),
    ),
    listTileTheme: theme.listTileTheme.copyWith(
      titleTextStyle: text.row.copyWith(color: scheme.onSurface),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurface,
      labelStyle: label,
      unselectedLabelStyle: label,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: scheme.outlineVariant,
      dividerHeight: 1,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: scheme.primary, width: 3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      extendedTextStyle: label,
      // shiori: Aniyomi's own value, for its desktop look
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.secondaryContainer,
      indicatorShape: const StadiumBorder(),
      groupAlignment: 0,
      minWidth: 80,
      labelType: NavigationRailLabelType.all,
      selectedIconTheme: IconThemeData(
        size: 24,
        color: scheme.onSecondaryContainer,
      ),
      unselectedIconTheme: IconThemeData(
        size: 24,
        color: scheme.onSurfaceVariant,
      ),
      selectedLabelTextStyle: text.meta.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      unselectedLabelTextStyle: text.meta.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      ),
    ),
  );
}

/// Material's text roles mapped onto Shiori's scale, so a widget that still
/// asks for `titleMedium` or `bodySmall` gets a Shiori size and weight. Only
/// size, weight, height and tracking move; colour stays the theme's.
TextTheme _materialTextTheme(TextTheme base, ShioriType t) {
  TextStyle? onto(TextStyle? style, TextStyle role, {FontWeight? weight}) =>
      style?.copyWith(
        fontSize: role.fontSize,
        fontWeight: weight ?? role.fontWeight,
        height: role.height,
        letterSpacing: role.letterSpacing,
      );
  return base.copyWith(
    headlineLarge: onto(base.headlineLarge, t.screenTitle),
    headlineMedium: onto(base.headlineMedium, t.screenTitle),
    headlineSmall: onto(base.headlineSmall, t.seriesTitle),
    titleLarge: onto(base.titleLarge, t.seriesTitle, weight: FontWeight.w700),
    titleMedium: onto(base.titleMedium, t.section, weight: FontWeight.w600),
    titleSmall: onto(base.titleSmall, t.row),
    bodyLarge: onto(base.bodyLarge, t.body),
    bodyMedium: onto(base.bodyMedium, t.row, weight: FontWeight.w400),
    bodySmall: onto(base.bodySmall, t.meta, weight: FontWeight.w400),
    labelLarge: onto(base.labelLarge, t.row, weight: FontWeight.w600),
    labelMedium: onto(base.labelMedium, t.meta),
    labelSmall: onto(base.labelSmall, t.badge, weight: FontWeight.w600),
  );
}
