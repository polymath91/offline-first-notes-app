import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/database/note_document_codec.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/category_dot.dart';
import '../categories/category_dialogs.dart';
import '../export/note_export_sheet.dart';
import '../locks/lock_flows.dart';
import '../reminders/reminder_editor_sheet.dart';
import '../reminders/reminder_schedule.dart';
import '../reminders/reminders_providers.dart';
import '../tags/tag_dialogs.dart';
import 'note_info_dialog.dart';
import 'note_providers.dart';
import 'note_refresh.dart';
import 'version_history_sheet.dart';

/// S-14 Note options. Actions are grouped so the sheet stays readable on a
/// phone and scrolls on a tablet.
Future<void> showNoteOptionsSheet({
  required BuildContext context,
  required int noteId,
  VoidCallback? onEdit,
}) {
  return showAppSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      return _NoteOptionsSheet(noteId: noteId, onEdit: onEdit);
    },
  );
}

class _NoteOptionsSheet extends ConsumerWidget {
  const _NoteOptionsSheet({required this.noteId, this.onEdit});

  final int noteId;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<Note?> noteAsync = ref.watch(noteByIdProvider(noteId));

    return noteAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xxl),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (Object error, StackTrace stack) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Text(
          'This note could not be loaded.',
          style: TextStyle(color: context.colors.error),
        ),
      ),
      data: (Note? note) {
        if (note == null) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.xxl),
            child: Text('This note no longer exists.'),
          );
        }
        return _OptionsBody(note: note, l10n: l10n, onEdit: onEdit);
      },
    );
  }
}

class _OptionsBody extends ConsumerWidget {
  const _OptionsBody({required this.note, required this.l10n, this.onEdit});

  final Note note;
  final AppLocalizations l10n;
  final VoidCallback? onEdit;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action, {
    String? message,
  }) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    try {
      await action();
      refreshNoteSurfaces(ref, noteId: note.id);
      if (navigator.canPop()) {
        navigator.pop();
      }
      if (message != null) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: title,
          icon: destructive
              ? Icons.warning_amber_rounded
              : Icons.help_outline_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: context.colors.danger,
                    )
                  : null,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.colors.textSecondary,
              height: 1.5,
            ),
          ),
        );
      },
    );
    return result ?? false;
  }

  Future<void> _chooseCategory(BuildContext context, WidgetRef ref) async {
    final CategoryChoice? choice = await showCategoryPickerDialog(
      context,
      selectedId: note.categoryId,
    );
    if (choice == null || !context.mounted) {
      return;
    }
    await _run(context, ref, () async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.setCategory(note.id, choice.categoryId);
    }, message: 'Category updated');
  }

  Future<void> _chooseTags(BuildContext context, WidgetRef ref) async {
    final Set<int>? tags = await showTagPickerDialog(
      context,
      selected: note.tags.map((Tag tag) => tag.id).toSet(),
    );
    if (tags == null || !context.mounted) {
      return;
    }
    await _run(context, ref, () async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.setTags(note.id, tags);
    }, message: 'Tags updated');
  }

  Future<void> _convert(BuildContext context, WidgetRef ref) async {
    final NoteType? target = await showDialog<NoteType>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: l10n.editorConvert,
          icon: Icons.swap_horiz_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonCancel),
            ),
          ],
          child: Column(
            children: <Widget>[
              for (final NoteType type in NoteType.values)
                if (type != NoteType.drawing)
                  ListTile(
                    leading: Icon(_typeIcon(type)),
                    title: Text(_typeLabel(type)),
                    trailing: note.type == type
                        ? Icon(
                            Icons.check_rounded,
                            color: context.colors.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(dialogContext).pop(type),
                  ),
            ],
          ),
        );
      },
    );
    if (target == null || target == note.type || !context.mounted) {
      return;
    }
    final bool confirmed = await _confirm(
      context,
      title: l10n.editorConvertTitle,
      message: l10n.editorConvertBody,
      confirmLabel: l10n.editorConvert,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    final String delta = switch (target) {
      NoteType.checklist => NoteDocumentCodec.textToChecklistDelta(
        note.plainText,
      ),
      NoteType.rich ||
      NoteType.text => NoteDocumentCodec.textDelta(note.plainText),
      NoteType.drawing => note.contentDelta,
    };
    await _run(context, ref, () async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.updateContent(
        note.id,
        title: note.title,
        contentDelta: delta,
        noteType: target,
        reason: 'convert',
      );
    }, message: l10n.editorConverted);
  }

  Future<void> _duplicate(BuildContext context, WidgetRef ref) async {
    await _run(context, ref, () async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.duplicate(note.id);
    }, message: l10n.noteDuplicated);
  }

  Future<void> _trash(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await _confirm(
      context,
      title: l10n.homeTrash,
      message: l10n.noteTrashConfirm,
      confirmLabel: l10n.homeTrash,
      destructive: true,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    await _run(context, ref, () async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.trash(<int>[note.id]);
    }, message: l10n.homeNotesTrashed);
  }

  Future<void> _deleteForever(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await _confirm(
      context,
      title: l10n.noteDeleteForever,
      message: l10n.noteDeleteForeverConfirm,
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    await _run(context, ref, () async {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      await bootstrap.notes.deleteForever(<int>[note.id]);
    }, message: l10n.homeNotesDeleted);
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: note.plainText));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.noteCopied)));
  }

  Future<void> _toggleLock(BuildContext context, WidgetRef ref) async {
    final bool? locked = await toggleNoteLock(
      context,
      ref,
      noteId: note.id,
      currentlyLocked: note.locked,
    );
    if (locked == null || !context.mounted) {
      return;
    }
    refreshNoteSurfaces(ref, noteId: note.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(locked ? 'Note locked' : 'Note unlocked')),
      );
  }

  String _reminderSubtitle(WidgetRef ref) {
    final List<Reminder> reminders =
        ref.watch(noteRemindersProvider(note.id)).valueOrNull ??
        const <Reminder>[];
    if (reminders.isEmpty) {
      return 'Off';
    }
    final Reminder reminder = reminders.first;
    final DateTime? next = ReminderSchedule.nextAfter(
      reminder.triggerAt,
      reminder.repeat,
      DateTime.now(),
    );
    final DateTime when = (next ?? reminder.triggerAt).toLocal();
    final String label = DateFormat.MMMd().add_jm().format(when);
    if (reminder.repeat == ReminderRepeat.none) {
      return label;
    }
    return '$label · ${reminder.repeat.label}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  note.displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    if (note.categoryName != null) ...<Widget>[
                      CategoryDot(
                        color: note.categoryColor ?? context.colors.primary,
                        size: 8,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        note.categoryName!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.colors.textTertiary,
                        ),
                      ),
                    ] else
                      Text(
                        l10n.categoriesUncategorized,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.colors.textTertiary,
                        ),
                      ),
                    if (note.tags.isNotEmpty) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          note.tags.map((Tag tag) => '#${tag.name}').join('  '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.colors.textTertiary),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(color: context.colors.outlineVariant),
          _ActionTile(
            icon: note.pinned
                ? Icons.push_pin_outlined
                : Icons.push_pin_rounded,
            title: note.pinned ? l10n.commonUnpin : l10n.commonPin,
            onTap: () => _run(
              context,
              ref,
              () async {
                final bootstrap = await ref.read(appBootstrapProvider.future);
                await bootstrap.notes.setPinned(note.id, !note.pinned);
              },
              message: note.pinned
                  ? l10n.homeNotesUnpinned
                  : l10n.homeNotesPinned,
            ),
          ),
          _ActionTile(
            icon: note.favorite
                ? Icons.star_rounded
                : Icons.star_outline_rounded,
            title: note.favorite ? l10n.commonUnfavorite : l10n.commonFavorite,
            onTap: () => _run(
              context,
              ref,
              () async {
                final bootstrap = await ref.read(appBootstrapProvider.future);
                await bootstrap.notes.setFavorite(note.id, !note.favorite);
              },
              message: note.favorite
                  ? l10n.homeNotesUnfavorited
                  : l10n.homeNotesFavorited,
            ),
          ),
          _ActionTile(
            icon: Icons.folder_outlined,
            title: l10n.noteMoveTo,
            onTap: () => _chooseCategory(context, ref),
          ),
          _ActionTile(
            icon: Icons.sell_outlined,
            title: l10n.noteTags,
            onTap: () => _chooseTags(context, ref),
          ),
          _ActionTile(
            icon: Icons.swap_horiz_rounded,
            title: l10n.editorConvert,
            onTap: () => _convert(context, ref),
          ),
          _ActionTile(
            icon: Icons.copy_all_rounded,
            title: l10n.noteDuplicate,
            onTap: () => _duplicate(context, ref),
          ),
          _ActionTile(
            icon: Icons.content_copy_rounded,
            title: l10n.commonCopy,
            onTap: () => _copy(context),
          ),
          _ActionTile(
            icon: Icons.info_outline_rounded,
            title: l10n.noteInfo,
            onTap: () async {
              await showNoteInfoDialog(context: context, ref: ref, note: note);
            },
          ),
          _ActionTile(
            icon: Icons.history_rounded,
            title: l10n.editorVersionHistory,
            onTap: () async {
              await showVersionHistorySheet(context: context, noteId: note.id);
            },
          ),
          if (onEdit != null)
            _ActionTile(
              icon: Icons.edit_outlined,
              title: l10n.commonEdit,
              onTap: () {
                Navigator.of(context).pop();
                onEdit!();
              },
            ),
          if (note.isTrashed)
            _ActionTile(
              icon: Icons.restore_rounded,
              title: l10n.noteRestore,
              onTap: () => _run(context, ref, () async {
                final bootstrap = await ref.read(appBootstrapProvider.future);
                await bootstrap.notes.restore(<int>[note.id]);
              }, message: l10n.homeTrashRestored),
            )
          else
            _ActionTile(
              icon: note.archived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
              title: note.archived ? l10n.commonUnarchive : l10n.commonArchive,
              onTap: () => _run(
                context,
                ref,
                () async {
                  final bootstrap = await ref.read(appBootstrapProvider.future);
                  await bootstrap.notes.setArchived(<int>[
                    note.id,
                  ], !note.archived);
                },
                message: note.archived
                    ? l10n.homeNotesUnarchived
                    : l10n.homeNotesArchived,
              ),
            ),
          _ActionTile(
            icon: note.locked ? Icons.lock_rounded : Icons.lock_outline_rounded,
            title: note.locked ? 'Unlock note' : l10n.noteLock,
            subtitle: note.locked ? 'Protected by your app secret' : null,
            onTap: () => _toggleLock(context, ref),
          ),
          _ActionTile(
            icon: Icons.alarm_add_rounded,
            title: l10n.noteReminder,
            subtitle: _reminderSubtitle(ref),
            onTap: () async {
              final bool? changed = await showReminderEditor(
                context: context,
                noteId: note.id,
              );
              if (changed == true && context.mounted) {
                refreshReminderSurfaces(ref, noteId: note.id);
              }
            },
          ),
          _ActionTile(
            icon: Icons.ios_share_rounded,
            title: l10n.noteExport,
            onTap: () =>
                showNoteExportSheet(context: context, ref: ref, note: note),
          ),
          Divider(color: context.colors.outlineVariant),
          _ActionTile(
            icon: note.isTrashed
                ? Icons.delete_forever_rounded
                : Icons.delete_outline_rounded,
            title: note.isTrashed ? l10n.noteDeleteForever : l10n.homeTrash,
            destructive: true,
            onTap: () => note.isTrashed
                ? _deleteForever(context, ref)
                : _trash(context, ref),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final Color color = destructive
        ? context.colors.danger
        : context.colors.textPrimary;
    return ListTile(
      leading: Icon(icon, color: destructive ? color : null),
      title: Text(title, style: TextStyle(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

IconData _typeIcon(NoteType type) {
  return switch (type) {
    NoteType.text => Icons.notes_rounded,
    NoteType.rich => Icons.format_shapes_rounded,
    NoteType.checklist => Icons.checklist_rounded,
    NoteType.drawing => Icons.brush_rounded,
  };
}

String _typeLabel(NoteType type) {
  return switch (type) {
    NoteType.text => 'Text note',
    NoteType.rich => 'Rich text',
    NoteType.checklist => 'Checklist',
    NoteType.drawing => 'Drawing',
  };
}
