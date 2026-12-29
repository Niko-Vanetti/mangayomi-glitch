import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:material_ui/material_ui.dart' show ColorScheme;
import 'package:mangayomi/providers/theme_mode_state_provider.dart';
import 'package:mangayomi/repositories/settings_repository.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shiori/shiori.dart' show AniyomiScheme, aniyomiSchemes;
part 'flex_scheme_color_state_provider.g.dart';

/// Provides both the selected theme index and the resolved FlexSchemeColor.
///
/// Returns a tuple `(color, index)`:
/// - `color` -> the resolved FlexSchemeColor (light or dark variant),
///              depending on the current theme mode
/// - `index` -> the selected FlexSchemeColor index stored in Isar
@riverpod
class FlexSchemeColorState extends _$FlexSchemeColorState {
  @override
  (FlexSchemeColor color, int index) build() {
    final index = ThemeAA.valid(
      settingsRepository.current.flexSchemeColorIndex!,
    );
    final color = ref.read(themeModeStateProvider)
        ? ThemeAA.schemes[index].dark
        : ThemeAA.schemes[index].light;
    return (color, index);
  }

  void setTheme(FlexSchemeColor color, int index) {
    state = (color, index);
    settingsRepository.update((s) => s.flexSchemeColorIndex = index);
  }
}

class ThemeAA {
  /// The palette the app starts with.
  static const defaultIndex = 2;

  /// The palettes on offer. On the desktop the default is one of
  /// Aniyomi's, and its
  /// other themes follow the shared list, so an index means the same palette
  /// on every device that has it.
  static List<FlexSchemeData> get schemes =>
      aniyomiUi ? _desktopSchemes : FlexColor.schemesList;

  /// Aniyomi's themes, the one the desktop starts with first.
  static final List<AniyomiScheme> _own = [
    ...aniyomiSchemes.where((s) => s.name == 'Teal & Turquoise'),
    ...aniyomiSchemes.where((s) => s.name != 'Teal & Turquoise'),
  ];

  static final List<FlexSchemeData> _desktopSchemes = [
    for (final (i, scheme) in FlexColor.schemesList.indexed)
      i == defaultIndex ? _fromAniyomi(_own.first) : scheme,
    ..._own.skip(1).map(_fromAniyomi),
  ];

  /// The indices of [schemes] in the order they are shown: Aniyomi's first.
  static List<int> get displayOrder => [
    if (aniyomiUi) ...[
      defaultIndex,
      for (var i = FlexColor.schemesList.length; i < schemes.length; i++) i,
    ],
    for (var i = 0; i < FlexColor.schemesList.length; i++)
      if (!aniyomiUi || i != defaultIndex) i,
  ];

  /// [index], or the default when this device has no such palette, as with a
  /// backup made on a desktop.
  static int valid(int index) =>
      index >= 0 && index < schemes.length ? index : defaultIndex;

  /// The whole Aniyomi theme behind [index], or null for a shared palette.
  static AniyomiScheme? aniyomi(int index) {
    if (!aniyomiUi) return null;
    if (index == defaultIndex) return _own.first;
    final own = index - FlexColor.schemesList.length + 1;
    return own >= 1 && own < _own.length ? _own[own] : null;
  }

  static FlexSchemeData _fromAniyomi(AniyomiScheme scheme) => FlexSchemeData(
    name: scheme.name,
    description: scheme.name,
    light: _accents(scheme.light),
    dark: _accents(scheme.dark),
  );

  static FlexSchemeColor _accents(ColorScheme scheme) => FlexSchemeColor(
    primary: scheme.primary,
    primaryContainer: scheme.primaryContainer,
    secondary: scheme.secondary,
    secondaryContainer: scheme.secondaryContainer,
    tertiary: scheme.tertiary,
    tertiaryContainer: scheme.tertiaryContainer,
  );
}
