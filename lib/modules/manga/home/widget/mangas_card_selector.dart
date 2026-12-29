import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:mangayomi/modules/widgets/tv_pill.dart';
import 'package:mangayomi/utils/platform_utils.dart';

class MangasCardSelector extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;
  const MangasCardSelector({
    super.key,
    required this.text,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    // On TV this is the same kind of switcher as the home categories and the
    // Browse tabs, so use the shared pill. It brings the accent focus state,
    // remote OK handling and scroll-into-view that the plain button lacks, and
    // keeps the source page consistent with the rest of the TV UI.
    if (isTv) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ShioriSpace.s4,
          vertical: ShioriSpace.s8,
        ),
        child: TvPill(
          label: text,
          icon: icon,
          selected: selected,
          onTap: onPressed,
        ),
      );
    }
    if (aniyomiUi) {
      final scheme = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: FilterChip(
          selected: selected,
          showCheckmark: false,
          selectedColor: scheme.secondaryContainer,
          shape: RoundedRectangleBorder(
            // shiori: Aniyomi's own value, for its desktop look
            borderRadius: BorderRadius.circular(8),
          ),
          side: selected
              ? BorderSide.none
              : BorderSide(color: scheme.outline),
          avatar: Icon(
            icon,
            size: 18,
            fill: selected ? 1 : 0,
            color: selected
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
          ),
          label: Text(
            text,
            style: TextStyle(
              color: selected
                  ? scheme.onSecondaryContainer
                  : scheme.onSurfaceVariant,
            ),
          ),
          onSelected: (_) => onPressed(),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: ShioriSpace.s8,
        top: ShioriSpace.s4,
        bottom: ShioriSpace.s4,
      ),
      child: ChoiceChip(
        selected: selected,
        showCheckmark: false,
        avatar: Icon(icon, fill: selected ? 1 : 0),
        label: Text(text),
        onSelected: (_) => onPressed(),
      ),
    );
  }
}
