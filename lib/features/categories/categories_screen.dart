import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/security/lock_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../home/home_providers.dart';
import '../locks/lock_flows.dart';
import 'category_dialogs.dart';

/// S-15 Category manager: create, rename, recolor, reorder, and delete with a
/// move-notes choice.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final CategoryDraft? draft = await showCategoryEditorDialog(context);
    if (draft == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.categories.create(
      name: draft.name,
      colorHex: draft.colorHex,
      description: draft.description,
    );
    ref.invalidate(homeCategoriesProvider);
    ref.invalidate(homeCountsProvider);
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final CategoryDraft? draft = await showCategoryEditorDialog(
      context,
      category: category,
    );
    if (draft == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.categories.update(
      category.id,
      name: draft.name,
      colorHex: draft.colorHex,
      description: draft.description,
      notes: bootstrap.notes,
    );
    ref.invalidate(homeCategoriesProvider);
  }

  Future<void> _toggleLock(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final bool? locked = await toggleCategoryLock(
      context,
      ref,
      categoryId: category.id,
      currentlyLocked: category.isLocked,
    );
    if (locked == null || !context.mounted) {
      return;
    }
    ref.invalidate(homeCategoriesProvider);
    ref.invalidate(lockedCategoryIdsProvider);
    ref.invalidate(homeNotesProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(locked ? 'Category locked' : 'Category unlocked'),
        ),
      );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppLocalizations l10n = AppLocalizations.of(dialogContext);
        return AppDialog(
          title: l10n.categoriesDeleteTitle,
          icon: Icons.folder_delete_outlined,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dialogContext.colors.danger,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonDelete),
            ),
          ],
          child: Text(l10n.categoriesDeleteBody),
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final CategoryChoice? moveTo = await showCategoryPickerDialog(
      context,
      excludeId: category.id,
    );
    if (moveTo == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.categories.delete(
      category.id,
      moveToCategoryId: moveTo.categoryId,
      notes: bootstrap.notes,
    );
    ref.invalidate(homeCategoriesProvider);
    ref.invalidate(homeNotesProvider);
    ref.invalidate(homeCountsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<Category>> categories = ref.watch(
      homeCategoriesProvider,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.categoriesTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.categoriesAdd,
            onPressed: () => _create(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: categories.when(
        loading: () => const LoadingState(message: 'Loading categories…'),
        error: (Object error, StackTrace stack) => ErrorState(
          message: 'Categories could not be loaded.',
          onRetry: () => ref.invalidate(homeCategoriesProvider),
        ),
        data: (List<Category> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.folder_outlined,
              title: l10n.categoriesEmptyTitle,
              message: l10n.categoriesEmptyBody,
              action: FilledButton.icon(
                onPressed: () => _create(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.categoriesAdd),
              ),
            );
          }
          return ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            itemCount: list.length,
            onReorderItem: (int oldIndex, int newIndex) async {
              final List<Category> next = <Category>[...list];
              final Category moved = next.removeAt(oldIndex);
              next.insert(newIndex, moved);
              final bootstrap = await ref.read(appBootstrapProvider.future);
              await bootstrap.categories.reorder(
                next.map((Category category) => category.id).toList(),
              );
              ref.invalidate(homeCategoriesProvider);
            },
            itemBuilder: (BuildContext context, int index) {
              final Category category = list[index];
              return Padding(
                key: ValueKey<int>(category.id),
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: ListTile(
                    onTap: () async {
                      if (category.isLocked) {
                        final Set<int> unlocked = ref.read(
                          unlockedCategoryIdsProvider,
                        );
                        if (!unlocked.contains(category.id)) {
                          final bool ok = await unlockCategoryForSession(
                            context,
                            ref,
                            category.id,
                          );
                          if (!ok || !context.mounted) {
                            return;
                          }
                          ref.invalidate(homeCategoriesProvider);
                        }
                      }
                      ref.read(homeFilterProvider.notifier).state =
                          HomeFilter.category(category);
                      context.go('/home');
                    },
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        CategoryDot(color: category.color, size: 14),
                        if (category.isLocked)
                          Padding(
                            padding: const EdgeInsets.only(left: 5),
                            child: Icon(
                              Icons.lock_rounded,
                              size: 13,
                              color: context.colors.textTertiary,
                            ),
                          ),
                      ],
                    ),
                    title: Text(category.name),
                    subtitle: category.description == null
                        ? Text(
                            category.isLocked
                                ? '${category.noteCount} notes · locked'
                                : '${category.noteCount} notes',
                          )
                        : Text(
                            '${category.noteCount} notes · '
                            '${category.description}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: category.isLocked
                              ? 'Remove category lock'
                              : 'Lock category',
                          onPressed: () => _toggleLock(context, ref, category),
                          icon: Icon(
                            category.isLocked
                                ? Icons.lock_rounded
                                : Icons.lock_open_rounded,
                            size: 20,
                            color: category.isLocked
                                ? context.colors.primary
                                : context.colors.textTertiary,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.categoriesEdit,
                          onPressed: () => _edit(context, ref, category),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: l10n.commonDelete,
                          onPressed: () => _delete(context, ref, category),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: context.colors.danger,
                          ),
                        ),
                        ReorderableDragStartListener(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Icon(
                              Icons.drag_handle_rounded,
                              color: context.colors.textHint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
