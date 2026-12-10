import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/palette_grid.dart';

@immutable
class ColorPickerResult {
  const ColorPickerResult({required this.color, this.reset = false});

  const ColorPickerResult.reset()
    : color = const Color(0x00000000),
      reset = true;

  final Color color;
  final bool reset;
}

Future<ColorPickerResult?> showColorPickerSheet(
  BuildContext context, {
  required String title,
  Color? selected,
  bool allowReset = true,
}) {
  return showAppSheet<ColorPickerResult>(
    context: context,
    builder: (BuildContext sheetContext) => _ColorPickerSheet(
      title: title,
      selected: selected,
      allowReset: allowReset,
    ),
  );
}

class _ColorPickerSheet extends ConsumerStatefulWidget {
  const _ColorPickerSheet({
    required this.title,
    required this.selected,
    required this.allowReset,
  });

  final String title;
  final Color? selected;
  final bool allowReset;

  @override
  ConsumerState<_ColorPickerSheet> createState() => _ColorPickerSheetState();
}

class _ColorPickerSheetState extends ConsumerState<_ColorPickerSheet> {
  late HSVColor _custom;
  late TextEditingController _hex;
  List<String> _recent = const <String>[];
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    final Color base = widget.selected ?? AppPalette.swatches.first.first;
    _custom = HSVColor.fromColor(base);
    _hex = TextEditingController(text: AppPalette.shortHex(base));
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    final List<String> values = await bootstrap.recentItems.list('color');
    if (mounted) {
      setState(() => _recent = values);
    }
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  Future<void> _pick(Color color) async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.recentItems.record('color', AppPalette.hex(color));
    if (mounted) {
      Navigator.of(context).pop(ColorPickerResult(color: color));
    }
  }

  void _setCustom(Color color) {
    setState(() {
      _custom = HSVColor.fromColor(color);
      _hex.text = AppPalette.shortHex(color);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final Color customColor = _custom.toColor();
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
                  widget.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (widget.allowReset)
                TextButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(const ColorPickerResult.reset()),
                  child: const Text('Reset'),
                ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(value: 0, label: Text('Palette')),
              ButtonSegment<int>(value: 1, label: Text('Custom')),
            ],
            selected: <int>{_tab},
            onSelectionChanged: (Set<int> value) {
              setState(() => _tab = value.first);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          if (_tab == 0)
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (_recent.isNotEmpty) ...<Widget>[
                      Text(
                        'Recent',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.textTertiary),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final String hex in _recent)
                            _RecentSwatch(
                              color: _parse(hex),
                              selected:
                                  _parse(hex).toARGB32() ==
                                  widget.selected?.toARGB32(),
                              onTap: () => _pick(_parse(hex)),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    PaletteGrid(
                      selectedColor: widget.selected,
                      onSelected: _pick,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      '120 shared swatches power text, highlights, drawing, categories, and widget accents.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textTertiary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      height: 72,
                      decoration: BoxDecoration(
                        color: customColor,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        AppPalette.shortHex(customColor),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color:
                                  ThemeData.estimateBrightnessForColor(
                                        customColor,
                                      ) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : colors.ink,
                            ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _channel(
                      label: 'Hue',
                      value: _custom.hue,
                      max: 360,
                      onChanged: (double value) {
                        _setCustom(
                          HSVColor.fromAHSV(
                            1,
                            value,
                            _custom.saturation,
                            _custom.value,
                          ).toColor(),
                        );
                      },
                    ),
                    _channel(
                      label: 'Saturation',
                      value: _custom.saturation,
                      max: 1,
                      onChanged: (double value) {
                        _setCustom(
                          HSVColor.fromAHSV(
                            1,
                            _custom.hue,
                            value,
                            _custom.value,
                          ).toColor(),
                        );
                      },
                    ),
                    _channel(
                      label: 'Brightness',
                      value: _custom.value,
                      max: 1,
                      onChanged: (double value) {
                        _setCustom(
                          HSVColor.fromAHSV(
                            1,
                            _custom.hue,
                            _custom.saturation,
                            value,
                          ).toColor(),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _hex,
                            decoration: const InputDecoration(
                              labelText: 'Hex color',
                              prefixText: '#',
                            ),
                            onSubmitted: (String value) {
                              final String clean = value.replaceFirst('#', '');
                              final int? parsed = int.tryParse(
                                clean.length == 6 ? 'FF$clean' : clean,
                                radix: 16,
                              );
                              if (parsed != null) {
                                _setCustom(Color(parsed));
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        FilledButton(
                          onPressed: () => _pick(customColor),
                          child: const Text('Use color'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _channel({
    required String label,
    required double value,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.colors.textTertiary),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(0, max),
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  static Color _parse(String hex) {
    final String clean = hex.replaceFirst('#', '');
    final int? parsed = int.tryParse(
      clean.length == 6 ? 'FF$clean' : clean,
      radix: 16,
    );
    return parsed == null ? const Color(0xFF149EFE) : Color(parsed);
  }
}

class _RecentSwatch extends StatelessWidget {
  const _RecentSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color check =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : context.colors.ink;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? context.colors.textPrimary
                : context.colors.textHint,
            width: selected ? 2 : 1,
          ),
        ),
        child: selected
            ? Icon(Icons.check_rounded, size: 16, color: check)
            : null,
      ),
    );
  }
}
