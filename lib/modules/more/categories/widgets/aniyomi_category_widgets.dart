// shiori-file: sizes and colours copied from Aniyomi, whose look the desktop app follows
import 'package:mangayomi/models/category.dart';
import 'package:mangayomi/modules/library/widgets/aniyomi_library_prefs.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

/// Aniyomi's `CategoryListItem` (`ElevatedCard` with drag handle, title, and
/// rename / hide / delete icon buttons).
class AniyomiCategoryCard extends StatelessWidget {
  const AniyomiCategoryCard({
    super.key,
    required this.index,
    required this.category,
    required this.onRename,
    required this.onHide,
    required this.onDelete,
  });

  final int index;
  final Category category;
  final VoidCallback onRename;
  final VoidCallback onHide;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final hidden = category.hide ?? false;
    final skipUpdates = !(category.shouldUpdate ?? true);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onRename,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Icon(
                      Symbols.drag_handle_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Opacity(
                  opacity: hidden ? 0.55 : 1.0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        category.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      if (skipUpdates)
                        Text(
                          l10n.skip_updates,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.rename_category,
                onPressed: onRename,
                icon: const Icon(Symbols.edit_rounded),
              ),
              IconButton(
                tooltip: hidden ? l10n.show_category : l10n.hide_category,
                onPressed: onHide,
                icon: Icon(
                  hidden
                      ? Symbols.visibility_rounded
                      : Symbols.visibility_off_rounded,
                ),
              ),
              IconButton(
                tooltip: l10n.delete,
                onPressed: onDelete,
                icon: const Icon(Symbols.delete_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aniyomi's `CategoryCreateDialog`.
Future<String?> showAniyomiCategoryCreateDialog(
  BuildContext context, {
  required List<Category> existing,
}) {
  final existingNames = existing.map((c) => c.name ?? '').toSet();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) =>
        _AniyomiCategoryCreateDialog(existingNames: existingNames),
  );
}

class _AniyomiCategoryCreateDialog extends StatefulWidget {
  const _AniyomiCategoryCreateDialog({required this.existingNames});

  final Set<String> existingNames;

  @override
  State<_AniyomiCategoryCreateDialog> createState() =>
      _AniyomiCategoryCreateDialogState();
}

class _AniyomiCategoryCreateDialogState
    extends State<_AniyomiCategoryCreateDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = _controller.text.trim();
    final exists = name.isNotEmpty && widget.existingNames.contains(name);
    final canSubmit = name.isNotEmpty && !exists;

    void submit() {
      if (!canSubmit) return;
      Navigator.pop(context, name);
    }

    return AlertDialog(
      title: Text(l10n.add_category),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => submit(),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: l10n.name,
          helperText: exists
              ? null
              : aniyomiTr(context, en: '*required', es: '*obligatorio'),
          errorText: exists ? l10n.add_category_error_exist : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: canSubmit ? submit : null,
          child: Text(l10n.add),
        ),
      ],
    );
  }
}

/// Result of [showAniyomiCategoryRenameDialog]: keeps the app's "Skip updates"
/// setting reachable without cluttering the Aniyomi category card.
class AniyomiCategoryEditResult {
  const AniyomiCategoryEditResult({
    required this.name,
    required this.shouldUpdate,
  });

  final String name;
  final bool shouldUpdate;
}

/// Aniyomi's `CategoryRenameDialog` with the app's `skip_updates` option.
Future<AniyomiCategoryEditResult?> showAniyomiCategoryRenameDialog(
  BuildContext context, {
  required Category category,
  required List<Category> existing,
}) {
  final existingNames = existing
      .where((c) => c.id != category.id)
      .map((c) => c.name ?? '')
      .toSet();
  return showDialog<AniyomiCategoryEditResult>(
    context: context,
    builder: (dialogContext) => _AniyomiCategoryRenameDialog(
      initialName: category.name ?? '',
      initialShouldUpdate: category.shouldUpdate ?? true,
      existingNames: existingNames,
    ),
  );
}

class _AniyomiCategoryRenameDialog extends StatefulWidget {
  const _AniyomiCategoryRenameDialog({
    required this.initialName,
    required this.initialShouldUpdate,
    required this.existingNames,
  });

  final String initialName;
  final bool initialShouldUpdate;
  final Set<String> existingNames;

  @override
  State<_AniyomiCategoryRenameDialog> createState() =>
      _AniyomiCategoryRenameDialogState();
}

class _AniyomiCategoryRenameDialogState
    extends State<_AniyomiCategoryRenameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName)
        ..selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.initialName.length,
        );
  late bool _shouldUpdate = widget.initialShouldUpdate;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = _controller.text.trim();
    final nameChanged = name != widget.initialName;
    final exists = nameChanged && widget.existingNames.contains(name);
    final anyChanged = nameChanged || _shouldUpdate != widget.initialShouldUpdate;
    final canSubmit = name.isNotEmpty && !exists && anyChanged;

    void submit() {
      if (!canSubmit) return;
      Navigator.pop(
        context,
        AniyomiCategoryEditResult(name: name, shouldUpdate: _shouldUpdate),
      );
    }

    return AlertDialog(
      title: Text(l10n.rename_category),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => submit(),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: l10n.name,
              helperText: exists
                  ? null
                  : aniyomiTr(context, en: '*required', es: '*obligatorio'),
              errorText: exists ? l10n.add_category_error_exist : null,
            ),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l10n.skip_updates),
            value: !_shouldUpdate,
            onChanged: (v) => setState(() => _shouldUpdate = !(v ?? false)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: canSubmit ? submit : null,
          child: Text(l10n.ok),
        ),
      ],
    );
  }
}

/// Aniyomi's `CategoryDeleteDialog`.
Future<bool> showAniyomiCategoryDeleteDialog(
  BuildContext context, {
  required String categoryName,
}) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.delete_category),
      content: Text(l10n.delete_category_msg(categoryName)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.ok),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Confirmation dialog for sorting categories alphabetically.
Future<bool> showAniyomiCategorySortDialog(BuildContext context) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        aniyomiTr(
          dialogContext,
          en: 'Sort alphabetically',
          es: 'Ordenar alfabéticamente',
        ),
      ),
      content: Text(
        aniyomiTr(
          dialogContext,
          en: 'Categories will be sorted alphabetically.',
          es: 'Las categorías se ordenarán alfabéticamente.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.ok),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
