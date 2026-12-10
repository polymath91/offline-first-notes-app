import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/database/daos/settings_dao.dart';
import '../../../core/settings/editing_defaults.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/loading_state.dart';
import '../catalog/catalog_models.dart';
import '../catalog/font_catalog.dart';
import '../catalog/note_background_catalog.dart';
import '../data/capture_providers.dart';
import '../widgets/background_widgets.dart';
import '../widgets/typography_sheet.dart';

/// S-34: defaults for every new note, plus the capture toolbar order.
class EditingPreferencesScreen extends ConsumerStatefulWidget {
  const EditingPreferencesScreen({super.key});

  @override
  ConsumerState<EditingPreferencesScreen> createState() =>
      _EditingPreferencesScreenState();
}

class _EditingPreferencesScreenState
    extends ConsumerState<EditingPreferencesScreen> {
  EditingDefaults? _draft;
  bool _saving = false;
  bool _dirty = false;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<EditingDefaults> async = ref.watch(
      editingDefaultsProvider,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editing preferences'),
        actions: <Widget>[
          TextButton(
            onPressed: _draft == null || _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingState(message: 'Loading defaults…'),
        error: (Object error, StackTrace stack) =>
            Center(child: Text('Editing defaults could not be loaded: $error')),
        data: (EditingDefaults defaults) {
          _draft ??= defaults;
          final EditingDefaults draft = _draft!;
          final AppColors colors = context.colors;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.huge,
                ),
                children: <Widget>[
                  _Card(
                    title: 'New note typography',
                    subtitle: 'Fonts and spacing apply to notes you create.',
                    child: Column(
                      children: <Widget>[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Font'),
                          subtitle: Text(
                            NoteFontCatalog.labelFor(draft.fontKey),
                            style: TextStyle(color: colors.textTertiary),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () async {
                            final String? key = await showFontPickerSheet(
                              context,
                              selectedKey: draft.fontKey,
                            );
                            if (key != null && mounted) {
                              setState(() {
                                _draft = draft.copyWith(fontKey: key);
                                _dirty = true;
                              });
                            }
                          },
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Font size ${draft.fontSize.round()}'),
                          subtitle: Slider(
                            value: draft.fontSize.clamp(8, 40),
                            min: 8,
                            max: 40,
                            divisions: 32,
                            label: '${draft.fontSize.round()}',
                            onChanged: (double value) {
                              setState(() {
                                _draft = draft.copyWith(fontSize: value);
                                _dirty = true;
                              });
                            },
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Line spacing ${draft.lineHeight.toStringAsFixed(1)}',
                          ),
                          subtitle: Slider(
                            value: draft.lineHeight.clamp(0.8, 2),
                            min: 0.8,
                            max: 2,
                            divisions: 12,
                            label: draft.lineHeight.toStringAsFixed(1),
                            onChanged: (double value) {
                              setState(() {
                                _draft = draft.copyWith(lineHeight: value);
                                _dirty = true;
                              });
                            },
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SegmentedButton<int>(
                            showSelectedIcon: false,
                            segments: const <ButtonSegment<int>>[
                              ButtonSegment<int>(
                                value: 0,
                                icon: Icon(Icons.format_align_left_rounded),
                              ),
                              ButtonSegment<int>(
                                value: 1,
                                icon: Icon(Icons.format_align_center_rounded),
                              ),
                              ButtonSegment<int>(
                                value: 2,
                                icon: Icon(Icons.format_align_right_rounded),
                              ),
                              ButtonSegment<int>(
                                value: 3,
                                icon: Icon(Icons.format_align_justify_rounded),
                              ),
                            ],
                            selected: <int>{draft.textAlign},
                            onSelectionChanged: (Set<int> value) {
                              setState(() {
                                _draft = draft.copyWith(textAlign: value.first);
                                _dirty = true;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Card(
                    title: 'Default paper',
                    subtitle:
                        'Pick a background for new notes, or keep it clean.',
                    child: Column(
                      children: <Widget>[
                        SizedBox(
                          height: 110,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: <Widget>[
                              _PaperChoice(
                                selected: draft.backgroundId == null,
                                label: 'None',
                                onTap: () => setState(() {
                                  _draft = draft.copyWith(
                                    clearBackground: true,
                                  );
                                  _dirty = true;
                                }),
                              ),
                              for (final background
                                  in NoteBackgroundCatalog.all.take(30))
                                _PaperChoice(
                                  background: background,
                                  selected: draft.backgroundId == background.id,
                                  label: background.name,
                                  onTap: () => setState(() {
                                    _draft = draft.copyWith(
                                      backgroundId: background.id,
                                    );
                                    _dirty = true;
                                  }),
                                ),
                            ],
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.text_format_rounded),
                          title: const Text('Default text color'),
                          trailing: CircleAvatar(
                            radius: 14,
                            backgroundColor:
                                _parse(draft.stickyColor) ?? colors.textPrimary,
                          ),
                          onTap: () async {
                            final Color?
                            color = await showModalBottomSheet<Color>(
                              context: context,
                              builder: (BuildContext sheetContext) => Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: SizedBox(
                                  height: 320,
                                  child: GridView.builder(
                                    itemCount: AppPalette.flat.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 10,
                                          mainAxisSpacing: 5,
                                          crossAxisSpacing: 5,
                                        ),
                                    itemBuilder:
                                        (BuildContext context, int index) {
                                          final Color color =
                                              AppPalette.flat[index];
                                          return InkWell(
                                            onTap: () => Navigator.of(
                                              sheetContext,
                                            ).pop(color),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: color,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                            ),
                                          );
                                        },
                                  ),
                                ),
                              ),
                            );
                            if (color != null && mounted) {
                              setState(() {
                                _draft = draft.copyWith(
                                  stickyColor: AppPalette.hex(color),
                                );
                                _dirty = true;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  _Card(
                    title: 'Editor behavior',
                    subtitle: 'A quieter editor, on your terms.',
                    child: Column(
                      children: <Widget>[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Auto-save while typing'),
                          value: draft.autoSave,
                          onChanged: (bool value) => setState(() {
                            _draft = draft.copyWith(autoSave: value);
                            _dirty = true;
                          }),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Show word count'),
                          value: draft.showWordCount,
                          onChanged: (bool value) => setState(() {
                            _draft = draft.copyWith(showWordCount: value);
                            _dirty = true;
                          }),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Spell check'),
                          value: draft.spellCheck,
                          onChanged: (bool value) => setState(() {
                            _draft = draft.copyWith(spellCheck: value);
                            _dirty = true;
                          }),
                        ),
                      ],
                    ),
                  ),
                  _Card(
                    title: 'Capture toolbar',
                    subtitle:
                        'These tools appear above the keyboard in the order below.',
                    child: Column(
                      children: <Widget>[
                        for (final (int index, String tool)
                            in draft.toolbarOrder.indexed)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: Icon(_toolIcon(tool), size: 20),
                            title: Text(_toolLabel(tool)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                IconButton(
                                  tooltip: 'Move up',
                                  onPressed: index == 0
                                      ? null
                                      : () => _moveTool(draft, index, -1),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_up_rounded,
                                    size: 20,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                IconButton(
                                  tooltip: 'Move down',
                                  onPressed:
                                      index == draft.toolbarOrder.length - 1
                                      ? null
                                      : () => _moveTool(draft, index, 1),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 20,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                          ),
                        TextButton.icon(
                          onPressed: () => setState(() {
                            _draft = const EditingDefaults().copyWith(
                              fontKey: draft.fontKey,
                              fontSize: draft.fontSize,
                              lineHeight: draft.lineHeight,
                              textAlign: draft.textAlign,
                              backgroundId: draft.backgroundId,
                              stickyColor: draft.stickyColor,
                              autoSave: draft.autoSave,
                              showWordCount: draft.showWordCount,
                              spellCheck: draft.spellCheck,
                            );
                            _dirty = true;
                          }),
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: const Text('Reset toolbar order'),
                        ),
                      ],
                    ),
                  ),
                  if (_dirty)
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(_saving ? 'Saving…' : 'Save preferences'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _moveTool(EditingDefaults defaults, int index, int delta) {
    final List<String> order = List<String>.of(defaults.toolbarOrder);
    final int target = index + delta;
    if (target < 0 || target >= order.length) {
      return;
    }
    final String tool = order.removeAt(index);
    order.insert(target, tool);
    setState(() {
      _draft = defaults.copyWith(toolbarOrder: order);
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (_draft == null || _saving) {
      return;
    }
    setState(() => _saving = true);
    final SettingsDao settings = await ref.read(settingsDaoProvider.future);
    await EditingDefaultsRepository(settings).save(_draft!);
    ref.invalidate(editingDefaultsProvider);
    if (mounted) {
      setState(() {
        _saving = false;
        _dirty = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Editing preferences saved.')),
        );
    }
  }

  static Color? _parse(String? hex) {
    if (hex == null) {
      return null;
    }
    final int? value = int.tryParse(
      hex.replaceFirst('#', '').padLeft(8, 'F'),
      radix: 16,
    );
    return value == null ? null : Color(value);
  }

  static IconData _toolIcon(String tool) {
    return switch (tool) {
      'image' => Icons.image_outlined,
      'drawing' => Icons.brush_rounded,
      'audio' => Icons.mic_none_rounded,
      'file' => Icons.attach_file_rounded,
      'speech' => Icons.record_voice_over_outlined,
      'emoji' => Icons.emoji_emotions_outlined,
      'color' => Icons.format_color_text_rounded,
      'highlight' => Icons.format_color_fill_rounded,
      'typography' => Icons.text_format_rounded,
      'background' => Icons.palette_outlined,
      'template' => Icons.article_outlined,
      _ => Icons.add_rounded,
    };
  }

  static String _toolLabel(String tool) {
    return switch (tool) {
      'image' => 'Photo',
      'drawing' => 'Drawing',
      'audio' => 'Voice note',
      'file' => 'File attachment',
      'speech' => 'Speech to text',
      'emoji' => 'Emoji',
      'color' => 'Text color',
      'highlight' => 'Highlight',
      'typography' => 'Typography and color',
      'background' => 'Note background',
      'template' => 'Template',
      _ => tool,
    };
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.colors.textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            child,
          ],
        ),
      ),
    );
  }
}

class _PaperChoice extends StatelessWidget {
  const _PaperChoice({
    required this.selected,
    required this.label,
    required this.onTap,
    this.background,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;
  final NoteBackground? background;

  @override
  Widget build(BuildContext context) {
    final Widget preview = background == null
        ? Container(
            color: context.colors.surfaceLow,
            child: Center(
              child: Text(
                'None',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          )
        : NoteBackgroundCanvas(
            background: background!,
            child: const SizedBox.expand(),
          );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 82,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? context.colors.primary
                  : context.colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: preview,
          ),
        ),
      ),
    );
  }
}
