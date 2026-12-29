import '../../../../glitch/modules/browse/sources/widgets/source_latest_glitch.dart'; // GLITCH
import 'package:mangayomi/glitch/modules/widgets/cover_image_glitch.dart'; // GLITCH
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi/repositories/source_repository.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/source.dart';
import 'package:mangayomi/modules/widgets/entry_badge_chip.dart';
import 'package:mangayomi/modules/widgets/tv_row_button.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/utils/item_type_localization.dart';
import 'package:mangayomi/utils/language.dart';
import 'package:mangayomi/utils/platform_utils.dart';

String _tSource(BuildContext context, {required String en, required String es}) =>
    Localizations.localeOf(context).languageCode == 'es' ? es : en;

class SourceListTile extends StatelessWidget {
  final ItemType itemType;
  final Source source;

  bool get isLocal => source.name == "local" && source.lang == "";

  const SourceListTile({
    super.key,
    required this.source,
    required this.itemType,
  });

  @override
  Widget build(BuildContext context) {
    if (aniyomiUi) {
      return Consumer(
        builder: (context, ref, child) => _buildAniyomiRow(context, ref),
      );
    }
    return Consumer(
      builder: (context, ref, child) => ListTile(
        onTap: () {
          if (!isLocal) {
            sourceRepository.markLastUsed(itemType, source.id);
          }
          context.push('/mangaHome', extra: (source, swapPopularLatestGlitch(context))); // GLITCH
        },
        leading: SourceIcon(iconUrl: source.iconUrl),
        subtitle: SourceMeta(source: source),
        title: Text(
          !isLocal
              ? source.name!
              : "${context.l10n.local_source} ${source.itemType.localized(context.l10n)}",
        ),
        // As wide as its actions: a longer word for "Latest" in another
        // language is not cut.
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: ShioriSpace.s4,
          children: [
            ShioriButton.quiet(
              label: sourceLatestLabelGlitch(context, ref), // GLITCH
              onPressed: () =>
                  openSourceLatestGlitch(context, source, itemType), // GLITCH
            ),
            if (!isLocal)
              IconButton(
                padding: const EdgeInsets.all(0),
                onPressed: () {
                  sourceRepository.save(source..isPinned = !source.isPinned!);
                },
                tooltip: context.l10n.pin,
                icon: Icon(
                  Symbols.push_pin_rounded,
                  fill: source.isPinned! ? 1 : 0,
                  color: source.isPinned!
                      ? context.shiori.color.accentInk
                      : null,
                ),
              )
            else
              // The pin's room, kept so Latest lines up with the rows above.
              SizedBox.square(dimension: context.shiori.density.minTarget),
          ],
        ),
      ),
    );
  }

  /// Aniyomi's AnimeSourceItem (BaseBrowseItem + BaseAnimeSourceItem).
  Widget _buildAniyomiRow(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final pinned = source.isPinned ?? false;
    final title = !isLocal
        ? source.name!
        : '${context.l10n.local_source} ${source.itemType.localized(context.l10n)}';
    return InkWell(
      onTap: () {
        if (!isLocal) {
          sourceRepository.markLastUsed(itemType, source.id);
        }
        context.push(
          '/mangaHome',
          extra: (source, swapPopularLatestGlitch(context)),
        );
      },
      onLongPress: isLocal ? null : () => _showAniyomiOptions(context),
      onSecondaryTap: isLocal ? null : () => _showAniyomiOptions(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SourceIcon(iconUrl: source.iconUrl, size: 40),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    if (!isLocal)
                      Row(
                        spacing: 4,
                        children: [
                          Flexible(
                            fit: FlexFit.loose,
                            child: Text(
                              languageName(context, source.lang!.toLowerCase()),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.78,
                                    ),
                                  ),
                            ),
                          ),
                          if (source.isNsfw ?? false)
                            Text(
                              '18+',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: scheme.error),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  openSourceLatestGlitch(context, source, itemType),
              style: TextButton.styleFrom(foregroundColor: scheme.primary),
              child: Text(sourceLatestLabelGlitch(context, ref)),
            ),
            if (!isLocal)
              IconButton(
                onPressed: () {
                  sourceRepository.save(source..isPinned = !pinned);
                },
                tooltip: pinned
                    ? _tSource(context, en: 'Unpin', es: 'Desfijar')
                    : context.l10n.pin,
                icon: Icon(
                  Symbols.push_pin_rounded,
                  fill: pinned ? 1 : 0,
                  color: pinned
                      ? scheme.primary
                      : scheme.onSurface.withValues(alpha: 0.78),
                ),
              )
            else
              const SizedBox.square(dimension: 48),
          ],
        ),
      ),
    );
  }

  Future<void> _showAniyomiOptions(BuildContext context) {
    final pinned = source.isPinned ?? false;
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(source.name ?? ''),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () {
                sourceRepository.save(source..isPinned = !pinned);
                Navigator.pop(ctx);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  pinned
                      ? _tSource(ctx, en: 'Unpin', es: 'Desfijar')
                      : ctx.l10n.pin,
                ),
              ),
            ),
            InkWell(
              onTap: () {
                sourceRepository.save(source..isActive = false);
                Navigator.pop(ctx);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  _tSource(ctx, en: 'Disable', es: 'Deshabilitar'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// TV variant of [SourceListTile]: three independently d-pad-focusable buttons
/// in a row — the source (opens popular), Latest, and Pin — so the remote moves
/// Left/Right between them and Up/Down between rows. See #729.
class TvSourceRow extends StatelessWidget {
  final Source source;
  final ItemType itemType;
  final FocusNode? sourceNode;
  final FocusNode? latestNode;
  final FocusNode? pinNode;

  const TvSourceRow({
    super.key,
    required this.source,
    required this.itemType,
    this.sourceNode,
    this.latestNode,
    this.pinNode,
  });

  bool get isLocal => source.name == "local" && source.lang == "";

  void _openPopular(BuildContext context) {
    if (!isLocal) {
      final sources = sourceRepository.getByItemType(itemType);
      final now = DateTime.now().millisecondsSinceEpoch;
      for (var src in sources) {
        src
          ..lastUsed = src.id == source.id
          ..updatedAt = now;
      }
      sourceRepository.putAll(sources);
    }
    context.push('/mangaHome', extra: (source, swapPopularLatestGlitch(context))); // GLITCH
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) => TvListRow(
        children: [
          Expanded(
            child: TvRowButton(
              focusNode: sourceNode,
              onTap: () => _openPopular(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ShioriSpace.s12,
                  vertical: ShioriSpace.s8,
                ),
                child: Row(
                  children: [
                    SourceIcon(iconUrl: source.iconUrl),
                    const SizedBox(width: ShioriSpace.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            !isLocal
                                ? source.name!
                                : "${context.l10n.local_source} ${source.itemType.localized(context.l10n)}",
                            style: context.shiori.text.body,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SourceMeta(source: source),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: ShioriSpace.s8),
          TvRowButton(
            focusNode: latestNode,
            onTap: () => openSourceLatestGlitch(context, source, itemType), // GLITCH
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ShioriSpace.s12,
                vertical: ShioriSpace.s12,
              ),
              child: Text(
                sourceLatestLabelGlitch(context, ref), // GLITCH
                style: TextStyle(color: context.shiori.color.accentInk),
              ),
            ),
          ),
          if (!isLocal) ...[
            const SizedBox(width: ShioriSpace.s8),
            TvRowButton(
              focusNode: pinNode,
              onTap: () {
                sourceRepository.save(source..isPinned = !source.isPinned!);
              },
              child: Padding(
                padding: const EdgeInsets.all(ShioriSpace.s12),
                child: Icon(
                  Symbols.push_pin_rounded,
                  fill: source.isPinned! ? 1 : 0,
                  color: source.isPinned!
                      ? context.shiori.color.accentInk
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A source's or an extension's icon, on a quiet tile while it loads or
/// when it has none.
class SourceIcon extends StatelessWidget {
  const SourceIcon({super.key, required this.iconUrl, this.size = 37});

  final String? iconUrl;

  /// The side of the tile: a list row's by default, larger on a detail page.
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Center(
      child: Icon(Symbols.extension_rounded, size: size * 0.6),
    );
    final url = iconUrl ?? '';
    return Container(
      height: size,
      width: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.shiori.color.ink2,
        borderRadius: BorderRadius.circular(aniyomiUi ? 4 : ShioriShape.cover),
      ),
      child: url.isEmpty
          ? placeholder
          : cachedCoverImageGlitch( // GLITCH
              imageUrl: url,
              fit: BoxFit.contain,
              width: size,
              height: size,
              errorWidget: placeholder,
              useCustomNetworkImage: false,
            ),
    );
  }
}

/// A source's language, and an NSFW badge when it carries one.
class SourceMeta extends StatelessWidget {
  const SourceMeta({super.key, required this.source});

  final Source source;

  @override
  Widget build(BuildContext context) {
    final tokens = context.shiori;
    return Row(
      spacing: ShioriSpace.s4,
      children: [
        Text(
          languageName(context, source.lang!.toLowerCase()),
          style: tokens.caption,
        ),
        if (source.isNsfw ?? false)
          EntryBadgeChip(label: 'NSFW', tone: tokens.color.error),
      ],
    );
  }
}
