import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../catalog/catalog_models.dart';
import '../catalog/font_catalog.dart';

@immutable
class TypographySelection {
  const TypographySelection({
    required this.fontKey,
    required this.fontSize,
    required this.lineHeight,
    required this.textAlign,
  });

  final String fontKey;
  final double fontSize;
  final double lineHeight;
  final int textAlign;
}

Future<String?> showFontPickerSheet(
  BuildContext context, {
  String? selectedKey,
}) {
  return showAppSheet<String>(
    context: context,
    builder: (BuildContext sheetContext) =>
        _FontPickerSheet(selectedKey: selectedKey),
  );
}

Future<TypographySelection?> showTypographySheet(
  BuildContext context, {
  required String fontKey,
  required double fontSize,
  required double lineHeight,
  required int textAlign,
}) {
  return showAppSheet<TypographySelection>(
    context: context,
    builder: (BuildContext sheetContext) => _TypographySheet(
      fontKey: fontKey,
      fontSize: fontSize,
      lineHeight: lineHeight,
      textAlign: textAlign,
    ),
  );
}

class _FontPickerSheet extends StatelessWidget {
  const _FontPickerSheet({required this.selectedKey});

  final String? selectedKey;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Note font',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          Text(
            'Eighteen open font roles. Every font is included for everyone.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: NoteFontCatalog.all.length,
              separatorBuilder: (BuildContext context, int index) =>
                  Divider(height: 1, color: colors.outlineVariant),
              itemBuilder: (BuildContext context, int index) {
                final NoteFont font = NoteFontCatalog.all[index];
                final bool selected = font.key == selectedKey;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  title: Text(
                    font.label,
                    style: font.styleFor(
                      18,
                      color: selected ? colors.primary : colors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    font.previewText,
                    style: font.styleFor(14, color: colors.textTertiary),
                  ),
                  trailing: selected
                      ? Icon(Icons.check_circle_rounded, color: colors.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(font.key),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TypographySheet extends StatefulWidget {
  const _TypographySheet({
    required this.fontKey,
    required this.fontSize,
    required this.lineHeight,
    required this.textAlign,
  });

  final String fontKey;
  final double fontSize;
  final double lineHeight;
  final int textAlign;

  @override
  State<_TypographySheet> createState() => _TypographySheetState();
}

class _TypographySheetState extends State<_TypographySheet> {
  late String _fontKey;
  late double _size;
  late double _lineHeight;
  late int _align;

  @override
  void initState() {
    super.initState();
    _fontKey = widget.fontKey;
    _size = widget.fontSize.clamp(8, 40);
    _lineHeight = widget.lineHeight.clamp(0.8, 2);
    _align = widget.textAlign.clamp(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final NoteFont font = NoteFontCatalog.byKey(_fontKey);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Typography',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(
                  TypographySelection(
                    fontKey: _fontKey,
                    fontSize: _size,
                    lineHeight: _lineHeight,
                    textAlign: _align,
                  ),
                ),
                child: const Text('Apply'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: () async {
              final String? key = await showFontPickerSheet(
                context,
                selectedKey: _fontKey,
              );
              if (key != null && mounted) {
                setState(() => _fontKey = key);
              }
            },
            borderRadius: AppRadius.mdAll,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colors.surfaceLow,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          font.label,
                          style: font.styleFor(20, color: colors.textPrimary),
                        ),
                        Text(
                          font.previewText,
                          style: font.styleFor(14, color: colors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: colors.textHint),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Size ${_size.round()}',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: colors.textSecondary),
          ),
          Slider(
            value: _size,
            min: 8,
            max: 40,
            divisions: 32,
            label: '${_size.round()}',
            onChanged: (double value) => setState(() => _size = value),
          ),
          Text(
            'Line spacing ${_lineHeight.toStringAsFixed(1)}',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: colors.textSecondary),
          ),
          Slider(
            value: _lineHeight,
            min: 0.8,
            max: 2,
            divisions: 12,
            label: _lineHeight.toStringAsFixed(1),
            onChanged: (double value) => setState(() => _lineHeight = value),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Alignment',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(
                value: 0,
                icon: Icon(Icons.format_align_left_rounded),
                tooltip: 'Left',
              ),
              ButtonSegment<int>(
                value: 1,
                icon: Icon(Icons.format_align_center_rounded),
                tooltip: 'Center',
              ),
              ButtonSegment<int>(
                value: 2,
                icon: Icon(Icons.format_align_right_rounded),
                tooltip: 'Right',
              ),
              ButtonSegment<int>(
                value: 3,
                icon: Icon(Icons.format_align_justify_rounded),
                tooltip: 'Justify',
              ),
            ],
            selected: <int>{_align},
            onSelectionChanged: (Set<int> value) {
              setState(() => _align = value.first);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surfaceLowest,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Text(
              'The quiet page keeps every word in view.',
              textAlign: switch (_align) {
                1 => TextAlign.center,
                2 => TextAlign.right,
                3 => TextAlign.justify,
                _ => TextAlign.left,
              },
              style: font.styleFor(
                _size,
                color: colors.textPrimary,
                height: _lineHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
