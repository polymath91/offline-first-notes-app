import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/count_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/search_field.dart';
import 'widget_providers.dart';

/// S-42 note picker for a single-note widget.
Future<NoteSummary?> showWidgetNotePicker(BuildContext context) {
  return showAppSheet<NoteSummary>(
    context: context,
    builder: (BuildContext sheetContext) => const _WidgetNotePicker(),
  );
}

/// S-42 category picker for a category widget.
Future<Category?> showWidgetCategoryPicker(BuildContext context) {
  return showAppSheet<Category>(
    context: context,
    builder: (BuildContext sheetContext) => const _WidgetCategoryPicker(),
  );
}

class _WidgetNotePicker extends ConsumerStatefulWidget {
  const _WidgetNotePicker();

  @override
  ConsumerState<_WidgetNotePicker> createState() => _WidgetNotePickerState();
}

class _WidgetNotePickerState extends ConsumerState<_WidgetNotePicker> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AsyncValue<List<NoteSummary>> async = ref.watch(
      widgetNoteSearchProvider(_query),
    );
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SheetHeader(
            title: 'Choose a note',
            subtitle: 'Search your notes or checklists. The widget shows one.',
            onClose: () => Navigator.of(context).pop(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SearchField(
              controller: _controller,
              hintText: 'Search notes',
              onChanged: (String value) => setState(() => _query = value),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: async.when(
              loading: () =>
                  const LoadingState(message: 'Looking through notes…'),
              error: (Object error, StackTrace stackTrace) => ErrorState(
                message: 'Notes could not be loaded.',
                onRetry: () => ref.invalidate(widgetNoteSearchProvider(_query)),
              ),
              data: (List<NoteSummary> notes) {
                if (notes.isEmpty) {
                  return EmptyState(
                    icon: Icons.note_alt_outlined,
                    title: _query.isEmpty
                        ? 'No notes yet'
                        : 'No matching notes',
                    message: _query.isEmpty
                        ? 'Create a note first, then come back to place it on your home screen.'
                        : 'Try a shorter phrase or clear the search.',
                    compact: true,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  itemCount: notes.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      Divider(height: 1, color: colors.outlineVariant),
                  itemBuilder: (BuildContext context, int index) {
                    final NoteSummary note = notes[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: colors.accentTint,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          _iconFor(note),
                          size: 19,
                          color: colors.primary,
                        ),
                      ),
                      title: Text(
                        note.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        note.plainText.trim().isEmpty
                            ? 'Empty note'
                            : note.plainText.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                      trailing: note.categoryName == null
                          ? null
                          : CategoryDot(
                              color: note.categoryColor ?? colors.primary,
                              size: 9,
                            ),
                      onTap: () => Navigator.of(context).pop(note),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(NoteSummary note) {
    return switch (note.type) {
      NoteType.checklist => Icons.checklist_rounded,
      NoteType.drawing => Icons.brush_rounded,
      NoteType.rich => Icons.notes_rounded,
      NoteType.text => Icons.subject_rounded,
    };
  }
}

class _WidgetCategoryPicker extends ConsumerStatefulWidget {
  const _WidgetCategoryPicker();

  @override
  ConsumerState<_WidgetCategoryPicker> createState() =>
      _WidgetCategoryPickerState();
}

class _WidgetCategoryPickerState extends ConsumerState<_WidgetCategoryPicker> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AsyncValue<List<Category>> async = ref.watch(
      widgetCategoryChoicesProvider,
    );
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.74,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SheetHeader(
            title: 'Choose a category',
            subtitle: 'The widget lists a few notes from one category.',
            onClose: () => Navigator.of(context).pop(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SearchField(
              controller: _controller,
              hintText: 'Search categories',
              onChanged: (String value) => setState(() => _query = value),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: async.when(
              loading: () => const LoadingState(message: 'Loading categories…'),
              error: (Object error, StackTrace stackTrace) => ErrorState(
                message: 'Categories could not be loaded.',
                onRetry: () => ref.invalidate(widgetCategoryChoicesProvider),
              ),
              data: (List<Category> categories) {
                final String query = _query.trim().toLowerCase();
                final List<Category> filtered = query.isEmpty
                    ? categories
                    : categories
                          .where(
                            (Category category) =>
                                category.name.toLowerCase().contains(query) ||
                                (category.description ?? '')
                                    .toLowerCase()
                                    .contains(query),
                          )
                          .toList(growable: false);
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.folder_open_rounded,
                    title: categories.isEmpty
                        ? 'No categories yet'
                        : 'No matching categories',
                    message: categories.isEmpty
                        ? 'Create a category and add a few notes, then place it here.'
                        : 'Try a different word, or clear the search.',
                    compact: true,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      Divider(height: 1, color: colors.outlineVariant),
                  itemBuilder: (BuildContext context, int index) {
                    final Category category = filtered[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      leading: CategoryDot(color: category.color, size: 14),
                      title: Text(category.name),
                      subtitle: category.description?.trim().isEmpty == false
                          ? Text(
                              category.description!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      trailing: CountBadge(
                        count: category.noteCount,
                        color: category.color,
                      ),
                      onTap: () => Navigator.of(context).pop(category),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textTertiary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Close',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}
