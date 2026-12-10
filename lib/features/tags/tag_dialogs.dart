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
import '../home/home_providers.dart';
import '../search/search_providers.dart';

@immutable
class TagDraft {
  const TagDraft({required this.name, required this.colorHex});

  final String name;
  final String colorHex;
}

Future<TagDraft?> showTagEditorDialog(BuildContext context, {Tag? tag}) {
  return showDialog<TagDraft>(
    context: context,
    builder: (BuildContext dialogContext) => _TagEditorDialog(tag: tag),
  );
}

/// Multi-select tag picker that can create new tags inline (S-14).
Future<Set<int>?> showTagPickerDialog(
  BuildContext context, {
  required Set<int> selected,
}) {
  return showDialog<Set<int>>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _TagPickerDialog(initialSelection: selected);
    },
  );
}

class _TagEditorDialog extends StatefulWidget {
  const _TagEditorDialog({this.tag});

  final Tag? tag;

  @override
  State<_TagEditorDialog> createState() => _TagEditorDialogState();
}

class _TagEditorDialogState extends State<_TagEditorDialog> {
  late final TextEditingController _name;
  late Color _color;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.tag?.name ?? '');
    _color = widget.tag?.color ?? AppPalette.categoryPresets[6];
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give this tag a name.');
      return;
    }
    Navigator.of(
      context,
    ).pop(TagDraft(name: name, colorHex: AppPalette.hex(_color)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AppDialog(
      title: widget.tag == null ? l10n.tagsAdd : l10n.tagsEdit,
      icon: Icons.sell_outlined,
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
            textCapitalization: TextCapitalization.none,
            decoration: InputDecoration(
              hintText: l10n.tagsNameHint,
              prefixText: '#',
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.categoriesColor,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              for (final Color color in AppPalette.categoryPresets)
                InkWell(
                  onTap: () => setState(() => _color = color),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color == _color
                            ? context.colors.textPrimary
                            : context.colors.card,
                        width: color == _color ? 2.5 : 1,
                      ),
                    ),
                    child: color == _color
                        ? Icon(
                            Icons.check_rounded,
                            size: 20,
                            color: context.colors.onPrimary,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagPickerDialog extends ConsumerStatefulWidget {
  const _TagPickerDialog({required this.initialSelection});

  final Set<int> initialSelection;

  @override
  ConsumerState<_TagPickerDialog> createState() => _TagPickerDialogState();
}

class _TagPickerDialogState extends ConsumerState<_TagPickerDialog> {
  late final Set<int> _selected;
  final TextEditingController _newTag = TextEditingController();
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _selected = <int>{...widget.initialSelection};
  }

  @override
  void dispose() {
    _newTag.dispose();
    super.dispose();
  }

  Future<void> _createTag() async {
    final String name = _newTag.text.trim();
    if (name.isEmpty || _creating) {
      return;
    }
    setState(() => _creating = true);
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final int id = await bootstrap.tags.findOrCreate(
        name: name,
        colorHex: AppPalette.hex(
          AppPalette.categoryPresets[(_selected.length + 2) %
              AppPalette.categoryPresets.length],
        ),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _selected.add(id);
        _newTag.clear();
      });
      ref.invalidate(homeTagsProvider);
      ref.invalidate(searchTagsProvider);
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<Tag>> tags = ref.watch(searchTagsProvider);
    return AppDialog(
      title: l10n.tagPickerTitle,
      icon: Icons.sell_outlined,
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: Text(l10n.commonDone),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _newTag,
                  decoration: InputDecoration(
                    hintText: l10n.tagCreate,
                    prefixText: '#',
                  ),
                  onSubmitted: (_) => _createTag(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: _creating ? null : _createTag,
                child: _creating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.commonAdd),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          tags.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: LinearProgressIndicator(),
            ),
            error: (Object error, StackTrace stack) => Text(
              'Tags could not be loaded.',
              style: TextStyle(color: context.colors.error),
            ),
            data: (List<Tag> list) {
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    l10n.tagsEmptyBody,
                    style: TextStyle(color: context.colors.textTertiary),
                  ),
                );
              }
              return Column(
                children: <Widget>[
                  for (final Tag tag in list)
                    CheckboxListTile(
                      value: _selected.contains(tag.id),
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            _selected.add(tag.id);
                          } else {
                            _selected.remove(tag.id);
                          }
                        });
                      },
                      controlAffinity: ListTileControlAffinity.leading,
                      secondary: CategoryDot(color: tag.color, size: 12),
                      title: Text('#${tag.name}'),
                      subtitle: Text('${tag.noteCount} notes'),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
