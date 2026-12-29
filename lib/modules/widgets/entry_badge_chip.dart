import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

/// A small label on a cover or a list row: the Local, download-count and
/// language badges, a relation, a genre, a rating. [tone] colours it; the
/// default is a neutral raised surface. [strong] sets the label in bold, for
/// the one tag a row is there for.
class EntryBadgeChip extends StatelessWidget {
  const EntryBadgeChip({
    super.key,
    required this.label,
    this.tone,
    this.strong = false,
    this.joined = false,
  });

  final String label;
  final ShioriStatus? tone;
  final bool strong;

  /// One of an [EntryBadgeGroup], which rounds the corners for all of them.
  final bool joined;

  /// The accent, filled: the tag that matters most on a row.
  static ShioriStatus accent(BuildContext context) {
    final ink = context.shiori.color.accentInk;
    return ShioriStatus(ink, ShioriColors.onFill(ink));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.shiori;
    final tone = this.tone ?? ShioriStatus(tokens.color.ink3, tokens.color.fg);
    return Container(
      constraints: BoxConstraints(minWidth: tokens.scaled(18)),
      padding: EdgeInsets.symmetric(
        horizontal: tokens.aniyomi ? 3 : ShioriSpace.s4 + 1,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: joined
            ? null
            : BorderRadius.circular(tokens.aniyomi ? 4 : ShioriShape.badge),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: tokens.text.badge.copyWith(
          color: tone.foreground,
          fontWeight: strong ? FontWeight.w700 : null,
        ),
      ),
    );
  }
}

/// The badges at a cover's corner: apart in Shiori's style, joined into one
/// strip in Aniyomi's.
class EntryBadgeGroup extends StatelessWidget {
  const EntryBadgeGroup({super.key, required this.badges});

  final List<(String label, ShioriStatus? tone)> badges;

  @override
  Widget build(BuildContext context) {
    final joined = context.shiori.aniyomi;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: joined ? 0 : 2,
      children: [
        for (final (label, tone) in badges)
          EntryBadgeChip(label: label, tone: tone, joined: joined),
      ],
    );
    return joined
        // shiori: Aniyomi's own value, for its desktop look
        ? ClipRRect(borderRadius: BorderRadius.circular(4), child: row)
        : row;
  }
}

/// How many there are, beside a title or a tab's name.
class CountPill extends StatelessWidget {
  const CountPill(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.shiori;
    if (!tokens.aniyomi) return EntryBadgeChip(label: '$count');
    final fg = tokens.color.fg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: ShapeDecoration(
        color: fg.withValues(
          alpha: Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.08,
        ),
        shape: const StadiumBorder(),
      ),
      child: Text('$count', style: tokens.text.badge.copyWith(color: fg)),
    );
  }
}
