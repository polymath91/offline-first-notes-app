import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/section_header.dart';
import 'widget_bridge.dart';
import 'widget_customize_screen.dart';
import 'widget_models.dart';
import 'widget_preview.dart';
import 'widget_providers.dart';
import 'widget_refresh_service.dart';
import 'widget_selection_sheets.dart';
import 'widget_style_catalog.dart';
import 'widget_tutorial_screen.dart';

/// S-39 widget picker: family cards, existing widgets, and the entry point to
/// the style chooser and tutorial.
class WidgetPickerScreen extends ConsumerWidget {
  const WidgetPickerScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(widgetListProvider);
    await ref.read(widgetListProvider.future);
  }

  Future<void> _openFamily(
    BuildContext context,
    WidgetRef ref,
    WidgetFamily family,
  ) async {
    WidgetDraft draft = WidgetDraft.defaults(family);
    if (family == WidgetFamily.note) {
      final note = await showWidgetNotePicker(context);
      if (note == null || !context.mounted) {
        return;
      }
      draft = draft.copyWith(noteId: note.id);
    } else if (family == WidgetFamily.category) {
      final category = await showWidgetCategoryPicker(context);
      if (category == null || !context.mounted) {
        return;
      }
      draft = draft.copyWith(categoryId: category.id);
    }
    if (!context.mounted) {
      return;
    }
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WidgetCustomizeScreen(initialDraft: draft),
      ),
    );
    if (saved == true && context.mounted) {
      ref.invalidate(widgetListProvider);
    }
  }

  Future<void> _editWidget(
    BuildContext context,
    WidgetRef ref,
    AppWidget widget,
  ) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WidgetCustomizeScreen(
          initialDraft: WidgetDraft.fromWidget(widget),
          widgetId: widget.id,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      ref.invalidate(widgetListProvider);
    }
  }

  Future<void> _deleteWidget(
    BuildContext context,
    WidgetRef ref,
    AppWidget widget,
  ) async {
    final bool confirmed = await showConfirmSheet(
      context: context,
      title: 'Remove this widget?',
      message:
          'The configuration is deleted. A widget already placed on your home screen '
          'will keep showing its last content until you remove it there.',
      confirmLabel: 'Remove',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    try {
      final repo = await ref.read(widgetRepositoryProvider.future);
      await repo.delete(widget.id);
      await WidgetRefreshService.instance.refreshNow();
      if (!context.mounted) {
        return;
      }
      ref.invalidate(widgetListProvider);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Widget removed')));
    } on Object {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('The widget could not be removed.')),
        );
    }
  }

  Future<void> _pinWidget(BuildContext context, WidgetFamily family) async {
    final bool requested = await WidgetBridge.instance.requestPin(family);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            requested
                ? 'Confirm placement on your home screen.'
                : 'Pinning is not available on this launcher. Add the widget from your home screen.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    final AsyncValue<List<AppWidget>> widgetsAsync = ref.watch(
      widgetListProvider,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home screen widgets'),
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
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.huge,
          ),
          children: <Widget>[
            _IntroCard(
              onAdd: () => _openFamily(context, ref, WidgetFamily.note),
              onGuide: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => const WidgetTutorialScreen(),
                ),
              ),
            ),
            if (!WidgetBridge.instance.isSupported)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: _DesktopNotice(),
              ),
            widgetsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: AppSpacing.lg),
                child: SizedBox(
                  height: 130,
                  child: LoadingState(message: 'Loading your widgets…'),
                ),
              ),
              error: (Object error, StackTrace stackTrace) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: SizedBox(
                  height: 180,
                  child: ErrorState(
                    message: 'Your widgets could not be loaded.',
                    onRetry: () => ref.invalidate(widgetListProvider),
                  ),
                ),
              ),
              data: (List<AppWidget> widgets) {
                if (widgets.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SectionHeader(
                      title: 'Your widgets',
                      subtitle:
                          '${widgets.length} configured · edit or pin any time',
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.xl,
                        AppSpacing.sm,
                        AppSpacing.sm,
                      ),
                    ),
                    for (final AppWidget widget in widgets)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _ExistingWidgetCard(
                          widget: widget,
                          onEdit: () => _editWidget(context, ref, widget),
                          onPin: () => _pinWidget(context, widget.family),
                          onDelete: () => _deleteWidget(context, ref, widget),
                        ),
                      ),
                  ],
                );
              },
            ),
            SectionHeader(
              title: 'Choose a widget',
              subtitle: 'Single note, category, calendar, or quick shortcut.',
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
            ),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final int columns = constraints.maxWidth >= 760 ? 3 : 2;
                const double gap = AppSpacing.md;
                final double cardWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: <Widget>[
                    for (final WidgetFamily family in WidgetFamily.pickerOrder)
                      SizedBox(
                        width: cardWidth,
                        child: _FamilyCard(
                          family: family,
                          onTap: () => _openFamily(context, ref, family),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colors.accentTint,
                borderRadius: AppRadius.lgAll,
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.sync_rounded, color: colors.primary, size: 20),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Widgets refresh when a note changes and at midnight. '
                      'No refresh, style, or size is locked.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.onAdd, required this.onGuide});

  final VoidCallback onAdd;
  final VoidCallback onGuide;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            colors.primary.withValues(alpha: 0.16),
            colors.primary.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: colors.primary.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(
                  Icons.widgets_rounded,
                  color: colors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Your notes, at a glance',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Keep one note, a category list, the month ahead, or a quick capture '
            'button on your home screen. Every style is free and every widget '
            'opens the note it shows.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Start with a note'),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextButton(onPressed: onGuide, child: const Text('How it works')),
            ],
          ),
        ],
      ),
    );
  }
}

class _DesktopNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceHigh,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            color: colors.textTertiary,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Home-screen widgets appear on Android and iPhone. You can design '
              'and preview them here, and they will be ready when the app runs on a phone.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textTertiary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({required this.family, required this.onTap});

  final WidgetFamily family;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final WidgetStyle style = WidgetStyleCatalog.defaultStyle(family);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                height: 96,
                child: WidgetPreview(
                  family: family,
                  style: style,
                  config: WidgetConfig(styleId: style.id),
                  data: WidgetPreviewData.sample(family),
                  showShadow: false,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  Icon(family.icon, color: colors.primary, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      family.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                family.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accentTint,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      family.sizeLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: colors.textHint,
                    size: 17,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExistingWidgetCard extends ConsumerWidget {
  const _ExistingWidgetCard({
    required this.widget,
    required this.onEdit,
    required this.onPin,
    required this.onDelete,
  });

  final AppWidget widget;
  final VoidCallback onEdit;
  final VoidCallback onPin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    final WidgetStyle style =
        WidgetStyleCatalog.byId(widget.config.styleId) ??
        WidgetStyleCatalog.defaultStyle(widget.family);
    final AsyncValue<WidgetPreviewData> previewAsync = ref.watch(
      widgetPreviewProvider(WidgetDraft.fromWidget(widget)),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 132,
            height: 98,
            child: previewAsync.when(
              loading: () => const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (Object error, StackTrace stackTrace) => const SizedBox(),
              data: (WidgetPreviewData data) => WidgetPreview(
                family: widget.family,
                style: style,
                config: widget.config,
                data: data,
                showShadow: false,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  widget.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.family.label} · ${style.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.displayDetail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textHint,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: <Widget>[
                    OutlinedButton(
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                      ),
                      child: const Text('Edit'),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'More',
                      onSelected: (String value) {
                        switch (value) {
                          case 'pin':
                            onPin();
                            break;
                          case 'delete':
                            onDelete();
                            break;
                        }
                      },
                      itemBuilder: (BuildContext context) =>
                          const <PopupMenuEntry<String>>[
                            PopupMenuItem<String>(
                              value: 'pin',
                              child: Text('Pin to home screen'),
                            ),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Text('Remove configuration'),
                            ),
                          ],
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.more_horiz_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
