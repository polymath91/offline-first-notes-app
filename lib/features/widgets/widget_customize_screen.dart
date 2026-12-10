import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/loading_state.dart';
import '../notes/note_providers.dart';
import 'widget_bridge.dart';
import 'widget_models.dart';
import 'widget_preview.dart';
import 'widget_providers.dart';
import 'widget_refresh_service.dart';
import 'widget_selection_sheets.dart';
import 'widget_style_catalog.dart';
import 'widget_style_sheet.dart';
import 'widget_tutorial_screen.dart';

/// S-40 widget customization with a live preview and a style chooser.
class WidgetCustomizeScreen extends ConsumerStatefulWidget {
  const WidgetCustomizeScreen({
    super.key,
    required this.initialDraft,
    this.widgetId,
  });

  final WidgetDraft initialDraft;
  final int? widgetId;

  @override
  ConsumerState<WidgetCustomizeScreen> createState() =>
      _WidgetCustomizeScreenState();
}

class _WidgetCustomizeScreenState extends ConsumerState<WidgetCustomizeScreen> {
  late WidgetDraft _draft;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialDraft;
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final WidgetStyle style =
        WidgetStyleCatalog.byId(_draft.config.styleId) ??
        WidgetStyleCatalog.defaultStyle(_draft.family);
    final AsyncValue<WidgetPreviewData> previewAsync = ref.watch(
      widgetPreviewProvider(_draft),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.widgetId == null ? 'Add a widget' : 'Edit widget'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Widget guide',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => const WidgetTutorialScreen(),
              ),
            ),
            icon: const Icon(Icons.help_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.huge,
        ),
        children: <Widget>[
          _PreviewCard(
            family: _draft.family,
            style: style,
            config: _draft.config,
            previewAsync: previewAsync,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_draft.family == WidgetFamily.note)
            _NoteTargetCard(noteId: _draft.noteId, onChoose: _chooseNote),
          if (_draft.family == WidgetFamily.category)
            _CategoryTargetCard(
              categoryId: _draft.categoryId,
              onChoose: _chooseCategory,
            ),
          if (_draft.family == WidgetFamily.note)
            _SettingsCard(
              title: 'Widget content',
              subtitle: 'Show the note itself or only its checklist.',
              child: SegmentedButton<WidgetNoteContent>(
                expandedInsets: EdgeInsets.zero,
                showSelectedIcon: false,
                segments: const <ButtonSegment<WidgetNoteContent>>[
                  ButtonSegment<WidgetNoteContent>(
                    value: WidgetNoteContent.note,
                    label: Text('Note text'),
                    icon: Icon(Icons.subject_rounded, size: 16),
                  ),
                  ButtonSegment<WidgetNoteContent>(
                    value: WidgetNoteContent.checklist,
                    label: Text('Checklist'),
                    icon: Icon(Icons.checklist_rounded, size: 16),
                  ),
                ],
                selected: <WidgetNoteContent>{_draft.config.noteContent},
                onSelectionChanged: (Set<WidgetNoteContent> value) =>
                    _updateConfig(
                      _draft.config.copyWith(noteContent: value.first),
                    ),
              ),
            ),
          _SettingsCard(
            title: 'Style',
            subtitle:
                '${WidgetStyleCatalog.forFamily(_draft.family).length} base styles, all free.',
            trailing: TextButton(
              onPressed: _chooseStyle,
              child: const Text('Change'),
            ),
            child: _StyleSummary(style: style, onTap: _chooseStyle),
          ),
          _SettingsCard(
            title: 'Theme',
            subtitle: 'The background and ink used by the widget.',
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (final WidgetTheme theme in WidgetTheme.values)
                  ChoiceChip(
                    label: Text(theme.label),
                    selected: _draft.config.theme == theme,
                    onSelected: (_) =>
                        _updateConfig(_draft.config.copyWith(theme: theme)),
                  ),
              ],
            ),
          ),
          _SettingsCard(
            title: 'Text size',
            subtitle: 'Every size is available without a purchase.',
            child: SegmentedButton<WidgetFontScale>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              segments: <ButtonSegment<WidgetFontScale>>[
                for (final WidgetFontScale scale in WidgetFontScale.values)
                  ButtonSegment<WidgetFontScale>(
                    value: scale,
                    label: Text(scale.label),
                  ),
              ],
              selected: <WidgetFontScale>{_draft.config.fontScale},
              onSelectionChanged: (Set<WidgetFontScale> value) =>
                  _updateConfig(_draft.config.copyWith(fontScale: value.first)),
            ),
          ),
          _SettingsCard(
            title: 'Background',
            subtitle: 'Paper textures sit behind the content.',
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (final WidgetBackground background
                    in WidgetBackground.values)
                  ChoiceChip(
                    label: Text(background.label),
                    selected: _draft.config.background == background,
                    onSelected: (_) => _updateConfig(
                      _draft.config.copyWith(background: background),
                    ),
                  ),
              ],
            ),
          ),
          _SettingsCard(
            title: 'Alignment',
            subtitle: 'Where the words sit inside the card.',
            child: SegmentedButton<WidgetAlignmentOption>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              segments: <ButtonSegment<WidgetAlignmentOption>>[
                for (final WidgetAlignmentOption alignment
                    in WidgetAlignmentOption.values)
                  ButtonSegment<WidgetAlignmentOption>(
                    value: alignment,
                    label: Text(alignment.label),
                  ),
              ],
              selected: <WidgetAlignmentOption>{_draft.config.alignment},
              onSelectionChanged: (Set<WidgetAlignmentOption> value) =>
                  _updateConfig(_draft.config.copyWith(alignment: value.first)),
            ),
          ),
          if (_draft.family == WidgetFamily.note)
            _SettingsCard(
              title: 'Image position',
              subtitle: 'Used when the note has an attached photo.',
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  for (final WidgetImagePosition position
                      in WidgetImagePosition.values)
                    ChoiceChip(
                      label: Text(position.label),
                      selected: _draft.config.imagePosition == position,
                      onSelected: (_) => _updateConfig(
                        _draft.config.copyWith(imagePosition: position),
                      ),
                    ),
                ],
              ),
            ),
          if (_draft.family.isCalendar)
            _SettingsCard(
              title: 'Calendar',
              subtitle:
                  'Dots mark days with notes. Today is highlighted automatically.',
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'The calendar refreshes at midnight, on note changes, and when the app resumes.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Widgets are updated when a note changes. All sizes, styles, themes, and text scales are free.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textHint,
              height: 1.4,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.widgets_rounded, size: 18),
          label: Text(_saving ? 'Saving…' : 'Save widget'),
        ),
      ),
    );
  }

  void _updateConfig(WidgetConfig config) {
    setState(() {
      _draft = _draft.copyWith(config: config);
    });
  }

  Future<void> _chooseStyle() async {
    final WidgetStyle? style = await showWidgetStyleSheet(
      context,
      family: _draft.family,
      selectedId: _draft.config.styleId,
    );
    if (style == null || !mounted) {
      return;
    }
    _updateConfig(_draft.config.copyWith(styleId: style.id));
  }

  Future<void> _chooseNote() async {
    final NoteSummary? note = await showWidgetNotePicker(context);
    if (note == null || !mounted) {
      return;
    }
    setState(() {
      _draft = _draft.copyWith(noteId: note.id);
    });
  }

  Future<void> _chooseCategory() async {
    final Category? category = await showWidgetCategoryPicker(context);
    if (category == null || !mounted) {
      return;
    }
    setState(() {
      _draft = _draft.copyWith(categoryId: category.id);
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    if (_draft.family == WidgetFamily.note && _draft.noteId == null) {
      _message('Choose a note for this widget first.');
      return;
    }
    if (_draft.family == WidgetFamily.category && _draft.categoryId == null) {
      _message('Choose a category for this widget first.');
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = await ref.read(widgetRepositoryProvider.future);
      if (widget.widgetId == null) {
        await repo.create(_draft);
      } else {
        await repo.update(widget.widgetId!, _draft);
      }
      await WidgetRefreshService.instance.refreshNow();
      bool pinned = false;
      if (widget.widgetId == null) {
        pinned = await WidgetBridge.instance.requestPin(_draft.family);
      }
      if (!mounted) {
        return;
      }
      ref.invalidate(widgetListProvider);
      _message(
        pinned
            ? 'Widget saved. Confirm placement on your home screen.'
            : 'Widget saved. Add it from your home screen when you are ready.',
      );
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      _message('This widget could not be saved. Please try again.');
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.family,
    required this.style,
    required this.config,
    required this.previewAsync,
  });

  final WidgetFamily family;
  final WidgetStyle style;
  final WidgetConfig config;
  final AsyncValue<WidgetPreviewData> previewAsync;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceLow,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(family.icon, color: colors.primary, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      family.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      '${style.name} · ${family.sizeLabel}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Text(
                  'Live preview',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 250,
            child: previewAsync.when(
              loading: () => const Center(
                child: LoadingState(message: 'Building preview…'),
              ),
              error: (Object error, StackTrace stackTrace) => Center(
                child: Text(
                  'Preview unavailable',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                ),
              ),
              data: (WidgetPreviewData data) => Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: WidgetPreview(
                    family: family,
                    style: style,
                    config: config,
                    data: data,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteTargetCard extends ConsumerWidget {
  const _NoteTargetCard({required this.noteId, required this.onChoose});

  final int? noteId;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    if (noteId == null) {
      return _SettingsCard(
        title: 'Note',
        subtitle: 'Pick the one note this widget should show.',
        child: OutlinedButton.icon(
          onPressed: onChoose,
          icon: const Icon(Icons.note_alt_outlined, size: 18),
          label: const Text('Choose a note'),
        ),
      );
    }
    final AsyncValue<Note?> async = ref.watch(noteByIdProvider(noteId!));
    final Note? note = async.valueOrNull;
    return _SettingsCard(
      title: 'Note',
      subtitle: note?.plainText.trim().isNotEmpty == true
          ? _oneLine(note!.plainText, 90)
          : 'A note for this widget.',
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.accentTint,
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(
              note?.type == NoteType.checklist
                  ? Icons.checklist_rounded
                  : Icons.subject_rounded,
              color: colors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              note?.displayTitle ?? 'Loading note…',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: onChoose, child: const Text('Change')),
        ],
      ),
    );
  }

  static String _oneLine(String value, int max) {
    final String text = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.length <= max ? text : '${text.substring(0, max).trimRight()}…';
  }
}

class _CategoryTargetCard extends ConsumerWidget {
  const _CategoryTargetCard({required this.categoryId, required this.onChoose});

  final int? categoryId;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    if (categoryId == null) {
      return _SettingsCard(
        title: 'Category',
        subtitle: 'Pick the category whose notes should appear.',
        child: OutlinedButton.icon(
          onPressed: onChoose,
          icon: const Icon(Icons.folder_outlined, size: 18),
          label: const Text('Choose a category'),
        ),
      );
    }
    final AsyncValue<List<Category>> async = ref.watch(
      widgetCategoryChoicesProvider,
    );
    Category? category;
    for (final Category item in async.valueOrNull ?? const <Category>[]) {
      if (item.id == categoryId) {
        category = item;
        break;
      }
    }
    return _SettingsCard(
      title: 'Category',
      subtitle: category == null
          ? 'A category for this widget.'
          : '${category.noteCount} ${category.noteCount == 1 ? 'note' : 'notes'} right now.',
      child: Row(
        children: <Widget>[
          CategoryDot(color: category?.color ?? colors.primary, size: 14),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              category?.name ?? 'Loading category…',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: onChoose, child: const Text('Change')),
        ],
      ),
    );
  }
}

class _StyleSummary extends StatelessWidget {
  const _StyleSummary({required this.style, required this.onTap});

  final WidgetStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    colors.primary.withValues(alpha: 0.14),
                    colors.primary.withValues(alpha: 0.04),
                  ],
                ),
                borderRadius: AppRadius.smAll,
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Icon(
                Icons.style_outlined,
                color: colors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    style.name,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    style.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: colors.textHint, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitle!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colors.textTertiary,
                                  height: 1.35,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}
