import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi/repositories/category_repository.dart';
import 'package:mangayomi/repositories/manga_repository.dart';
import 'package:mangayomi/models/category.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:mangayomi/modules/library/providers/library_state_provider.dart';
import 'package:mangayomi/modules/library/widgets/list_tile_manga_category.dart';
import 'package:mangayomi/modules/manga/detail/providers/state_providers.dart';
import 'package:mangayomi/modules/manga/detail/widgets/chapter_filter_list_tile_widget.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/utils/extensions/build_context_extensions.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

void showCategorySelectionDialog({
  required BuildContext context,
  required WidgetRef ref,
  required ItemType itemType,
  Manga? singleManga,
  List<Manga>? bulkMangas,
}) {
  assert(
    (singleManga != null) ^ (bulkMangas != null),
    "Provide either singleManga or bulkMangas, not both.",
  );
  if (aniyomiUi) {
    _showAniyomiChangeCategoryDialog(
      context: context,
      ref: ref,
      itemType: itemType,
      singleManga: singleManga,
      bulkMangas: bulkMangas,
    );
    return;
  }
  final l10n = l10nLocalizations(context)!;
  final bool isBulk = bulkMangas != null;
  final bool isFavorite = !isBulk && (singleManga!.favorite ?? false);
  List<int> categoryIds = [];
  if (!isBulk && isFavorite) {
    categoryIds = List<int>.from(singleManga.categories ?? []);
  }
  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => ShioriDialog(
        title: l10n.set_categories,
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: context.height(0.55)),
            child: StreamBuilder(
              stream: categoryRepository.watchByItemType(itemType),
              builder: (context, snapshot) {
                final empty = ShioriEmptyState(
                  icon: Symbols.category_rounded,
                  title: l10n.library_no_category_exist,
                  compact: true,
                );
                if (!snapshot.hasData || snapshot.data!.isEmpty) return empty;
                var entries = (snapshot.data!
                  ..sort((a, b) => (a.pos ?? 0).compareTo(b.pos ?? 0)));
                if (isFavorite || isBulk) {
                  // When item is in library, hide hidden categories in list
                  entries = entries.where((e) => !(e.hide ?? false)).toList();
                }
                if (entries.isEmpty) return empty;
                return SuperListView.builder(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final category = entries[index];
                    final isSelected = categoryIds.contains(category.id);
                    if (!isBulk) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: ShioriSpace.s8),
                        child: ListTileChapterFilter(
                          label: category.name!,
                          onTap: () {
                            setState(() {
                              isSelected
                                  ? categoryIds.remove(category.id)
                                  : categoryIds.add(category.id!);
                            });
                          },
                          type: isSelected ? 1 : 0,
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: ShioriSpace.s8),
                      child: ListTileMangaCategory(
                        category: category,
                        categoryIds: categoryIds,
                        mangasList: bulkMangas,
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              categoryIds.remove(category.id);
                            } else {
                              categoryIds.add(category.id!);
                            }
                          });
                        },
                        res: (res) {
                          if (res.isNotEmpty && !isSelected) {
                            categoryIds.add(category.id!);
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        actions: [
          ShioriButton.quiet(
            icon: Symbols.edit_rounded,
            label: l10n.edit,
            onPressed: () {
              context.push(
                "/categories",
                extra: (
                  true,
                  itemType == ItemType.manga
                      ? 0
                      : itemType == ItemType.anime
                      ? 1
                      : 2,
                ),
              );
              Navigator.pop(context);
            },
          ),
          ShioriButton.quiet(
            label: l10n.cancel,
            onPressed: () => Navigator.pop(context),
          ),
          ShioriButton(
            label: l10n.ok,
            onPressed: () {
              if (isBulk) {
                final now = DateTime.now().millisecondsSinceEpoch;
                for (var manga in bulkMangas) {
                  manga
                    ..categories = categoryIds
                    ..updatedAt = now;
                }
                mangaRepository.putAll(bulkMangas);
                ref.read(mangasListStateProvider.notifier).clear();
                ref.read(isLongPressedStateProvider.notifier).update(false);
              } else {
                if (!isFavorite) {
                  singleManga!.favorite = true;
                  singleManga.dateAdded = DateTime.now().millisecondsSinceEpoch;
                }
                singleManga.categories = categoryIds;
                mangaRepository.save(singleManga);
              }
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    ),
  );
}

class _CategoryCheckboxItem {
  _CategoryCheckboxItem({
    required this.category,
    required this.isTriState,
    required this.value,
  });

  final Category category;

  /// True when bulk selection had a mix of entries with/without this category.
  final bool isTriState;

  /// `true` = include, `false` = remove/unchecked, `null` = mixed (unchanged).
  bool? value;

  void toggle() {
    if (!isTriState) {
      value = !(value ?? false);
      return;
    }
    // Aniyomi CheckboxState.TriState cycle: Exclude (indeterminate) -> Include
    // (checked) -> None (unchecked) -> Exclude (indeterminate).
    value = switch (value) {
      null => true,
      true => false,
      false => null,
    };
  }
}

void _showAniyomiChangeCategoryDialog({
  required BuildContext context,
  required WidgetRef ref,
  required ItemType itemType,
  Manga? singleManga,
  List<Manga>? bulkMangas,
}) {
  final l10n = l10nLocalizations(context)!;
  final bool isBulk = bulkMangas != null;
  final bool isFavorite = !isBulk && (singleManga!.favorite ?? false);

  var categories = categoryRepository.getByItemType(itemType)
    ..sort((a, b) => (a.pos ?? 0).compareTo(b.pos ?? 0));
  if (isFavorite || isBulk) {
    categories = categories.where((e) => !(e.hide ?? false)).toList();
  }

  void openEditCategories(BuildContext dialogContext) {
    Navigator.pop(dialogContext);
    if (isBulk) {
      ref.read(mangasListStateProvider.notifier).clear();
      ref.read(isLongPressedStateProvider.notifier).update(false);
    }
    context.push(
      '/categories',
      extra: (
        true,
        itemType == ItemType.manga
            ? 0
            : itemType == ItemType.anime
            ? 1
            : 2,
      ),
    );
  }

  if (categories.isEmpty) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.set_categories),
        content: Text(l10n.library_no_category_exist),
        actions: [
          TextButton(
            onPressed: () => openEditCategories(dialogContext),
            child: Text(l10n.edit_categories),
          ),
        ],
      ),
    );
    return;
  }

  final items = <_CategoryCheckboxItem>[];
  if (isBulk) {
    for (final cat in categories) {
      final id = cat.id;
      var matchCount = 0;
      for (final manga in bulkMangas) {
        if (id != null && (manga.categories?.contains(id) ?? false)) {
          matchCount++;
        }
      }
      if (matchCount == bulkMangas.length && bulkMangas.isNotEmpty) {
        items.add(
          _CategoryCheckboxItem(category: cat, isTriState: false, value: true),
        );
      } else if (matchCount == 0) {
        items.add(
          _CategoryCheckboxItem(category: cat, isTriState: false, value: false),
        );
      } else {
        items.add(
          _CategoryCheckboxItem(category: cat, isTriState: true, value: null),
        );
      }
    }
  } else {
    final existingIds = singleManga!.categories ?? const <int>[];
    for (final cat in categories) {
      items.add(
        _CategoryCheckboxItem(
          category: cat,
          isTriState: false,
          value: cat.id != null && existingIds.contains(cat.id),
        ),
      );
    }
  }

  showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: Text(l10n.set_categories),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: 280,
            maxWidth: 400,
            maxHeight: context.height(0.55),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items)
                  InkWell(
                    onTap: () => setState(item.toggle),
                    // shiori: Aniyomi's own value, for its desktop look
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      children: [
                        Checkbox(
                          tristate: item.isTriState,
                          value: item.value,
                          onChanged: (_) => setState(item.toggle),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              item.category.name ?? '',
                              style: Theme.of(dialogContext)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(
                                      dialogContext,
                                    ).colorScheme.onSurface,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => openEditCategories(dialogContext),
            child: Text(l10n.edit),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () {
                  final addIds = <int>[
                    for (final item in items)
                      if (item.value == true && item.category.id != null)
                        item.category.id!,
                  ];
                  final removeIds = <int>{
                    for (final item in items)
                      if (item.value == false && item.category.id != null)
                        item.category.id!,
                  };
                  if (isBulk) {
                    final now = DateTime.now().millisecondsSinceEpoch;
                    for (final manga in bulkMangas) {
                      final next = List<int>.from(
                        manga.categories ?? const <int>[],
                      );
                      next.removeWhere(removeIds.contains);
                      for (final id in addIds) {
                        if (!next.contains(id)) next.add(id);
                      }
                      manga
                        ..categories = next
                        ..updatedAt = now;
                    }
                    mangaRepository.putAll(bulkMangas);
                    ref.read(mangasListStateProvider.notifier).clear();
                    ref.read(isLongPressedStateProvider.notifier).update(false);
                  } else {
                    if (!isFavorite) {
                      singleManga!.favorite = true;
                      singleManga.dateAdded =
                          DateTime.now().millisecondsSinceEpoch;
                    }
                    final visibleIds = {
                      for (final c in categories)
                        if (c.id != null) c.id!,
                    };
                    final preservedHidden = (singleManga.categories ?? const [])
                        .where((id) => !visibleIds.contains(id))
                        .toList();
                    singleManga.categories = [...preservedHidden, ...addIds];
                    mangaRepository.save(singleManga);
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: Text(l10n.ok),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
