import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import 'note_providers.dart';
import 'note_refresh.dart';

/// S-12/F-010 version history with a 50-snapshot cap.
Future<void> showVersionHistorySheet({
  required BuildContext context,
  required int noteId,
}) {
  return showAppSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      return _VersionHistorySheet(noteId: noteId);
    },
  );
}

class _VersionHistorySheet extends ConsumerWidget {
  const _VersionHistorySheet({required this.noteId});

  final int noteId;

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    NoteVersion version,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: 'Restore this version?',
          icon: Icons.history_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Restore'),
            ),
          ],
          child: const Text(
            'The current note is saved as a new version first, so nothing is lost.',
          ),
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.notes.restoreVersion(noteId, version.id);
    refreshNoteSurfaces(ref, noteId: noteId);
    if (navigator.canPop()) {
      navigator.pop();
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Version restored')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<NoteVersion>> versions = ref.watch(
      noteVersionsProvider(noteId),
    );
    return SafeArea(
      top: false,
      child: Padding(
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(
                l10n.editorVersionHistory,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            versions.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (Object error, StackTrace stack) => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Version history could not be loaded.',
                  style: TextStyle(color: context.colors.error),
                ),
              ),
              data: (List<NoteVersion> list) {
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      l10n.editorNoVersions,
                      style: TextStyle(color: context.colors.textTertiary),
                    ),
                  );
                }
                return Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: list.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: context.colors.outlineVariant),
                    itemBuilder: (BuildContext context, int index) {
                      final NoteVersion version = list[index];
                      final String preview = version.plainText
                          .replaceAll(RegExp(r'\s+'), ' ')
                          .trim();
                      return ListTile(
                        title: Text(
                          version.title.trim().isEmpty
                              ? l10n.commonUntitled
                              : version.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${formatFullDate(version.createdAt)} · '
                          '${preview.isEmpty ? 'Empty note' : preview}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: TextButton(
                          onPressed: () => _restore(context, ref, version),
                          child: Text(l10n.commonRestore),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
