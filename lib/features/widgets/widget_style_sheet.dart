import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_sheet.dart';
import 'widget_models.dart';
import 'widget_preview.dart';
import 'widget_style_catalog.dart';

Future<WidgetStyle?> showWidgetStyleSheet(
  BuildContext context, {
  required WidgetFamily family,
  required String selectedId,
}) {
  return showAppSheet<WidgetStyle>(
    context: context,
    builder: (BuildContext sheetContext) {
      return _StyleSheet(family: family, selectedId: selectedId);
    },
  );
}

class _StyleSheet extends StatefulWidget {
  const _StyleSheet({required this.family, required this.selectedId});

  final WidgetFamily family;
  final String selectedId;

  @override
  State<_StyleSheet> createState() => _StyleSheetState();
}

class _StyleSheetState extends State<_StyleSheet> {
  WidgetStyleGroup? _group;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final List<WidgetStyleGroup> groups = WidgetStyleCatalog.groupsFor(
      widget.family,
    );
    final List<WidgetStyle> styles = WidgetStyleCatalog.forFamily(widget.family)
        .where((WidgetStyle style) => _group == null || style.group == _group)
        .toList(growable: false);
    final double width = MediaQuery.sizeOf(context).width;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.74,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Choose a style',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${WidgetStyleCatalog.forFamily(widget.family).length} always-free styles for ${widget.family.label.toLowerCase()}.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _group == null,
                    onSelected: (_) => setState(() => _group = null),
                  ),
                ),
                for (final WidgetStyleGroup group in groups)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(group.label),
                      selected: _group == group,
                      onSelected: (_) => setState(() => _group = group),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: width >= 760 ? 3 : 2,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                childAspectRatio: 0.92,
              ),
              itemCount: styles.length,
              itemBuilder: (BuildContext context, int index) {
                final WidgetStyle style = styles[index];
                return _StyleOption(
                  style: style,
                  selected: style.id == widget.selectedId,
                  onTap: () => Navigator.of(context).pop(style),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StyleOption extends StatelessWidget {
  const _StyleOption({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final WidgetStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: WidgetPreview(
                    family: style.family,
                    style: style,
                    config: WidgetConfig(styleId: style.id),
                    data: WidgetPreviewData.sample(style.family),
                    showShadow: false,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      style.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 17,
                      color: colors.primary,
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
