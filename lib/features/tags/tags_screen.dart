import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../home/home_providers.dart';
import 'tag_dialogs.dart';

/// S-17 Tag manager. Tapping a tag opens the filtered note list (S-18).
class TagsScreen extends ConsumerWidget {
  const TagsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final TagDraft? draft = await showTagEditorDialog(context);
    if (draft == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.tags.create(name: draft.name, colorHex: draft.colorHex);
    ref.invalidate(homeTagsProvider);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Tag tag) async {
    final TagDraft? draft = await showTagEditorDialog(context, tag: tag);
    if (draft == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.tags.update(
      tag.id,
      name: draft.name,
      colorHex: draft.colorHex,
      notes: bootstrap.notes,
    );
    ref.invalidate(homeTagsProvider);
    ref.invalidate(homeNotesProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Tag tag) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppLocalizations l10n = AppLocalizations.of(dialogContext);
        return AppDialog(
          title: l10n.tagsDeleteTitle,
          icon: Icons.sell_outlined,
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
          child: Text(l10n.tagsDeleteBody),
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.tags.delete(tag.id, notes: bootstrap.notes);
    ref.invalidate(homeTagsProvider);
    ref.invalidate(homeNotesProvider);
    ref.invalidate(homeCountsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<Tag>> tags = ref.watch(homeTagsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tagsTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.tagsAdd,
            onPressed: () => _create(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: tags.when(
        loading: () => const LoadingState(message: 'Loading tags…'),
        error: (Object error, StackTrace stack) => ErrorState(
          message: 'Tags could not be loaded.',
          onRetry: () => ref.invalidate(homeTagsProvider),
        ),
        data: (List<Tag> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.sell_outlined,
              title: l10n.tagsEmptyTitle,
              message: l10n.tagsEmptyBody,
              action: FilledButton.icon(
                onPressed: () => _create(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.tagsAdd),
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
              final List<Tag> next = <Tag>[...list];
              final Tag moved = next.removeAt(oldIndex);
              next.insert(newIndex, moved);
              final bootstrap = await ref.read(appBootstrapProvider.future);
              await bootstrap.tags.reorder(
                next.map((Tag tag) => tag.id).toList(),
              );
              ref.invalidate(homeTagsProvider);
            },
            itemBuilder: (BuildContext context, int index) {
              final Tag tag = list[index];
              return Padding(
                key: ValueKey<int>(tag.id),
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: ListTile(
                    onTap: () {
                      ref.read(homeFilterProvider.notifier).state =
                          HomeFilter.tag(tag);
                      context.go('/home');
                    },
                    leading: CategoryDot(color: tag.color, size: 14),
                    title: Text('#${tag.name}'),
                    subtitle: Text('${tag.noteCount} notes'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: l10n.tagsEdit,
                          onPressed: () => _edit(context, ref, tag),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: l10n.commonDelete,
                          onPressed: () => _delete(context, ref, tag),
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
