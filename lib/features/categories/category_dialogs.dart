import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/category_dot.dart';
import '../search/search_providers.dart';

/// Result of a single-select category dialog. A null [categoryId] means the
/// user explicitly chose "Uncategorized"; a null dialog result means cancel.
@immutable
class CategoryChoice {
  const CategoryChoice(this.categoryId, {this.name, this.colorHex});

  final int? categoryId;
  final String? name;
  final String? colorHex;
}

@immutable
class CategoryDraft {
  const CategoryDraft({
    required this.name,
    required this.colorHex,
    this.description = '',
  });

  final String name;
  final String description;
  final String colorHex;
}

/// Create or edit a category (S-15/S-16).
Future<CategoryDraft?> showCategoryEditorDialog(
  BuildContext context, {
  Category? category,
}) {
  return showDialog<CategoryDraft>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _CategoryEditorDialog(category: category);
    },
  );
}

/// Single-select category picker with an inline "create" action.
Future<CategoryChoice?> showCategoryPickerDialog(
  BuildContext context, {
  int? selectedId,
  int? excludeId,
}) {
  return showDialog<CategoryChoice>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _CategoryPickerDialog(
        selectedId: selectedId,
        excludeId: excludeId,
      );
    },
  );
}

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({this.category});

  final Category? category;

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late Color _color;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
    _description = TextEditingController(
      text: widget.category?.description ?? '',
    );
    _color = widget.category?.color ?? AppPalette.categoryPresets.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give this category a name.');
      return;
    }
    Navigator.of(context).pop(
      CategoryDraft(
        name: name,
        description: _description.text.trim(),
        colorHex: AppPalette.hex(_color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AppDialog(
      title: widget.category == null ? l10n.categoriesAdd : l10n.categoriesEdit,
      icon: Icons.folder_outlined,
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.commonSave)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: l10n.categoriesNameHint,
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _description,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: l10n.categoriesDescriptionHint,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.categoriesColor,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ColorGrid(
            selected: _color,
            onSelected: (Color value) => setState(() => _color = value),
          ),
        ],
      ),
    );
  }
}

class _CategoryPickerDialog extends ConsumerWidget {
  const _CategoryPickerDialog({this.selectedId, this.excludeId});

  final int? selectedId;
  final int? excludeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<Category>> categories = ref.watch(
      searchCategoriesProvider,
    );
    return AppDialog(
      title: l10n.categoryPickerTitle,
      icon: Icons.folder_outlined,
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
      ],
      child: categories.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: LinearProgressIndicator(),
        ),
        error: (Object error, StackTrace stack) => Text(
          'Categories could not be loaded.',
          style: TextStyle(color: context.colors.error),
        ),
        data: (List<Category> list) {
          final List<Category> choices = excludeId == null
              ? list
              : list
                    .where((Category category) => category.id != excludeId)
                    .toList(growable: false);
          return Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded),
                title: Text(l10n.categoryCreate),
                onTap: () async {
                  final CategoryDraft? draft = await showCategoryEditorDialog(
                    context,
                  );
                  if (draft == null || !context.mounted) {
                    return;
                  }
                  final bootstrap = await ref.read(appBootstrapProvider.future);
                  final int id = await bootstrap.categories.create(
                    name: draft.name,
                    colorHex: draft.colorHex,
                    description: draft.description,
                  );
                  ref.invalidate(searchCategoriesProvider);
                  if (!context.mounted) {
                    return;
                  }
                  Navigator.of(context).pop(
                    CategoryChoice(
                      id,
                      name: draft.name,
                      colorHex: draft.colorHex,
                    ),
                  );
                },
              ),
              Divider(color: context.colors.outlineVariant),
              ListTile(
                leading: const Icon(Icons.inbox_outlined),
                title: Text(l10n.categoriesUncategorized),
                trailing: selectedId == null
                    ? Icon(Icons.check_rounded, color: context.colors.primary)
                    : null,
                onTap: () =>
                    Navigator.of(context).pop(const CategoryChoice(null)),
              ),
              for (final Category category in choices)
                ListTile(
                  leading: CategoryDot(color: category.color, size: 14),
                  title: Text(category.name),
                  subtitle: category.description == null
                      ? null
                      : Text(
                          category.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: selectedId == category.id
                      ? Icon(Icons.check_rounded, color: context.colors.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(
                    CategoryChoice(
                      category.id,
                      name: category.name,
                      colorHex: category.colorHex,
                    ),
                  ),
                ),
              if (choices.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    l10n.categoriesEmptyBody,
                    style: TextStyle(color: context.colors.textTertiary),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ColorGrid extends StatelessWidget {
  const _ColorGrid({required this.selected, required this.onSelected});

  final Color selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (final Color color in AppPalette.categoryPresets)
          Semantics(
            button: true,
            selected: color == selected,
            label: AppPalette.shortHex(color),
            child: InkWell(
              onTap: () => onSelected(color),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color == selected ? colors.textPrimary : colors.card,
                    width: color == selected ? 2.5 : 1,
                  ),
                ),
                child: color == selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: colors.onPrimary,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
