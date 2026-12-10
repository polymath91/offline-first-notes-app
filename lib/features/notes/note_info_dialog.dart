import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/models.dart';
import '../../core/database/note_document_codec.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/category_dot.dart';
import 'note_providers.dart';

Future<void> showNoteInfoDialog({
  required BuildContext context,
  required WidgetRef ref,
  required Note note,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final AppLocalizations l10n = AppLocalizations.of(dialogContext);
      final AsyncValue<List<NoteVersion>> versions = ref.watch(
        noteVersionsProvider(note.id),
      );
      return AppDialog(
        title: l10n.noteInfoTitle,
        icon: Icons.info_outline_rounded,
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonClose),
          ),
        ],
        child: Column(
          children: <Widget>[
            _InfoRow(label: l10n.editorType, value: _typeLabel(note.type)),
            _InfoRow(
              label: l10n.editorCreated,
              value: formatFullDate(note.createdAt),
            ),
            _InfoRow(
              label: l10n.editorUpdated,
              value: formatFullDate(note.updatedAt),
            ),
            _InfoRow(
              label: l10n.editorWords,
              value: '${NoteDocumentCodec.wordCount(note.contentDelta)}',
            ),
            _InfoRow(
              label: l10n.editorCharacters,
              value: '${NoteDocumentCodec.characterCount(note.contentDelta)}',
            ),
            _InfoRow(
              label: l10n.editorCategory,
              value: note.categoryName ?? l10n.categoriesUncategorized,
              leading: note.categoryColor == null
                  ? null
                  : CategoryDot(color: note.categoryColor!, size: 8),
            ),
            _InfoRow(
              label: l10n.editorTags,
              value: note.tags.isEmpty
                  ? l10n.commonNone
                  : note.tags.map((Tag tag) => '#${tag.name}').join(', '),
            ),
            _InfoRow(
              label: l10n.editorSnapshots,
              value: versions.valueOrNull?.length.toString() ?? '—',
            ),
            _InfoRow(label: 'UUID', value: note.uuid),
          ],
        ),
      );
    },
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.leading});

  final String label;
  final String value;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.colors.textTertiary,
              ),
            ),
          ),
          if (leading != null) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 5, right: 6),
              child: leading,
            ),
          ],
          Expanded(
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _typeLabel(NoteType type) {
  return switch (type) {
    NoteType.text => 'Text note',
    NoteType.rich => 'Rich text',
    NoteType.checklist => 'Checklist',
    NoteType.drawing => 'Drawing',
  };
}
