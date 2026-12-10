import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/database/daos/notes_dao.dart';
import '../../core/database/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import 'reminder_editor_sheet.dart';
import 'reminder_repository.dart';
import 'reminder_ringtone.dart';
import 'reminder_schedule.dart';
import 'reminders_providers.dart';

/// S-09 Reminder list and S-37 manager.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(remindersProvider);
    await ref.read(reminderMaintenanceProvider.future);
    await ref.read(remindersProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Reminder>> remindersAsync = ref.watch(
      remindersProvider,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Calendar',
            onPressed: () => context.push('/calendar'),
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          IconButton(
            tooltip: 'Notification settings',
            onPressed: () => context.push('/settings/notifications'),
            icon: const Icon(Icons.notifications_active_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newReminder(context, ref),
        icon: const Icon(Icons.alarm_add_rounded),
        label: const Text('New reminder'),
      ),
      body: remindersAsync.when(
        loading: () => const LoadingState(message: 'Loading reminders…'),
        error: (Object error, StackTrace stackTrace) => ErrorState(
          message: 'Reminders could not be loaded.',
          onRetry: () => ref.invalidate(remindersProvider),
        ),
        data: (List<Reminder> reminders) {
          if (reminders.isEmpty) {
            return EmptyState(
              icon: Icons.alarm_add_rounded,
              title: 'No reminders yet',
              message:
                  'Set a date and time on any note and it will come back to '
                  'you exactly when you need it.',
              action: FilledButton.icon(
                onPressed: () => _newReminder(context, ref),
                icon: const Icon(Icons.add_alert_rounded, size: 18),
                label: const Text('Choose a note'),
              ),
            );
          }
          final DateTime now = DateTime.now();
          final List<_ReminderEntry> upcoming = <_ReminderEntry>[];
          final List<_ReminderEntry> past = <_ReminderEntry>[];
          for (final Reminder reminder in reminders) {
            final DateTime? next = reminder.enabled
                ? ReminderSchedule.nextAfter(
                    reminder.triggerAt,
                    reminder.repeat,
                    now,
                  )
                : null;
            if (next != null) {
              upcoming.add(_ReminderEntry(reminder, next, false));
            } else {
              past.add(
                _ReminderEntry(reminder, reminder.triggerAt.toLocal(), true),
              );
            }
          }
          upcoming.sort(
            (_ReminderEntry a, _ReminderEntry b) => a.when.compareTo(b.when),
          );
          past.sort(
            (_ReminderEntry a, _ReminderEntry b) => b.when.compareTo(a.when),
          );
          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                120,
              ),
              children: <Widget>[
                if (upcoming.isNotEmpty) ...<Widget>[
                  _SectionHeader(label: 'Upcoming', count: upcoming.length),
                  for (final _ReminderEntry entry in upcoming)
                    _ReminderTile(entry: entry),
                ],
                if (past.isNotEmpty) ...<Widget>[
                  _SectionHeader(label: 'Past', count: past.length),
                  for (final _ReminderEntry entry in past)
                    _ReminderTile(entry: entry),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _newReminder(BuildContext context, WidgetRef ref) async {
    final NoteSummary? note = await showAppSheet<NoteSummary>(
      context: context,
      builder: (BuildContext sheetContext) {
        return const _ReminderNotePicker();
      },
    );
    if (note == null || !context.mounted) {
      return;
    }
    final bool? saved = await showReminderEditor(
      context: context,
      noteId: note.id,
    );
    if (saved == true && context.mounted) {
      refreshReminderSurfaces(ref, noteId: note.id);
    }
  }
}

class _ReminderEntry {
  const _ReminderEntry(this.reminder, this.when, this.isPast);

  final Reminder reminder;
  final DateTime when;
  final bool isPast;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.colors.textTertiary,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$count',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.colors.textHint,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderTile extends ConsumerWidget {
  const _ReminderTile({required this.entry});

  final _ReminderEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    final Reminder reminder = entry.reminder;
    final bool active = reminder.enabled && !entry.isPast;
    final Color accent = active ? colors.primary : colors.textTertiary;
    final String repeatLabel = reminder.repeat == ReminderRepeat.none
        ? ''
        : ' · ${reminder.repeat.label}';
    final String whenLabel = DateFormat.yMMMEd().add_jm().format(
      entry.when.toLocal(),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: () => context.push('/note/${reminder.noteId}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  active
                      ? Icons.alarm_rounded
                      : reminder.enabled
                      ? Icons.history_rounded
                      : Icons.alarm_off_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      reminder.displayNoteTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${reminder.enabled ? whenLabel : 'Off'}'
                      '$repeatLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: entry.isPast
                            ? colors.textHint
                            : colors.textTertiary,
                      ),
                    ),
                    if (reminder.ringtoneUri != null)
                      Text(
                        reminderRingtoneLabel(reminder.ringtoneUri),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.textHint,
                          letterSpacing: 0,
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Reminder actions',
                onSelected: (String value) => _onAction(context, ref, value),
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'edit',
                    child: Text('Edit reminder'),
                  ),
                  if (reminder.enabled)
                    const PopupMenuItem<String>(
                      value: 'snooze',
                      child: Text('Snooze…'),
                    ),
                  PopupMenuItem<String>(
                    value: 'toggle',
                    child: Text(reminder.enabled ? 'Turn off' : 'Turn on'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'done',
                    child: Text('Mark done'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    switch (action) {
      case 'edit':
        final bool? saved = await showReminderEditor(
          context: context,
          noteId: entry.reminder.noteId,
          reminderId: entry.reminder.id,
        );
        if (saved == true && context.mounted) {
          refreshReminderSurfaces(ref, noteId: entry.reminder.noteId);
        }
      case 'snooze':
        await _showSnooze(context, ref);
      case 'toggle':
        final ReminderRepository repository = await ref.read(
          reminderRepositoryProvider.future,
        );
        await repository.setEnabled(entry.reminder, !entry.reminder.enabled);
        if (context.mounted) {
          refreshReminderSurfaces(ref, noteId: entry.reminder.noteId);
        }
      case 'done':
        final ReminderRepository repository = await ref.read(
          reminderRepositoryProvider.future,
        );
        await repository.markDone(entry.reminder);
        if (context.mounted) {
          refreshReminderSurfaces(ref, noteId: entry.reminder.noteId);
        }
      case 'delete':
        await _confirmDelete(context, ref);
    }
  }

  Future<void> _showSnooze(BuildContext context, WidgetRef ref) async {
    final int? minutes = await showAppSheet<int>(
      context: context,
      builder: (BuildContext sheetContext) {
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  'Snooze reminder',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final int value in <int>[10, 30, 60])
                ListTile(
                  leading: Icon(
                    Icons.snooze_rounded,
                    color: context.colors.primary,
                  ),
                  title: Text('$value minutes'),
                  onTap: () => Navigator.of(sheetContext).pop(value),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
            ],
          ),
        );
      },
    );
    if (minutes == null) {
      return;
    }
    final ReminderRepository repository = await ref.read(
      reminderRepositoryProvider.future,
    );
    await repository.snooze(entry.reminder, minutes);
    if (context.mounted) {
      refreshReminderSurfaces(ref, noteId: entry.reminder.noteId);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Snoozed for $minutes minutes')));
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete this reminder?'),
          content: const Text(
            'The note is kept. The reminder will no longer notify you.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.colors.danger,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final ReminderRepository repository = await ref.read(
      reminderRepositoryProvider.future,
    );
    await repository.delete(entry.reminder);
    if (context.mounted) {
      refreshReminderSurfaces(ref, noteId: entry.reminder.noteId);
    }
  }
}

class _ReminderNotePicker extends ConsumerStatefulWidget {
  const _ReminderNotePicker();

  @override
  ConsumerState<_ReminderNotePicker> createState() =>
      _ReminderNotePickerState();
}

class _ReminderNotePickerState extends ConsumerState<_ReminderNotePicker> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  late Future<List<NoteSummary>> _notes;

  @override
  void initState() {
    super.initState();
    _notes = _load();
  }

  Future<List<NoteSummary>> _load() async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    return bootstrap.notes.list(const NoteQuery(), limit: 100);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              'Choose a note',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: TextField(
              controller: _controller,
              autofocus: false,
              decoration: const InputDecoration(
                hintText: 'Search notes',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (String value) {
                setState(() => _query = value.trim().toLowerCase());
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: FutureBuilder<List<NoteSummary>>(
              future: _notes,
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<List<NoteSummary>> snapshot,
                  ) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LoadingState();
                    }
                    final List<NoteSummary> all =
                        snapshot.data ?? const <NoteSummary>[];
                    final List<NoteSummary> notes = _query.isEmpty
                        ? all
                        : all
                              .where(
                                (NoteSummary note) =>
                                    note.displayTitle.toLowerCase().contains(
                                      _query,
                                    ) ||
                                    note.plainText.toLowerCase().contains(
                                      _query,
                                    ),
                              )
                              .toList(growable: false);
                    if (notes.isEmpty) {
                      return EmptyState(
                        icon: Icons.search_off_rounded,
                        title: all.isEmpty ? 'No notes yet' : 'No matches',
                        message: all.isEmpty
                            ? 'Create a note first, then add a reminder to it.'
                            : 'Try a different word.',
                        compact: true,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                      itemCount: notes.length,
                      separatorBuilder: (BuildContext context, int index) =>
                          Divider(
                            height: 1,
                            indent: 64,
                            color: colors.outlineVariant,
                          ),
                      itemBuilder: (BuildContext context, int index) {
                        final NoteSummary note = notes[index];
                        return ListTile(
                          leading: Icon(
                            note.hasChecklist
                                ? Icons.checklist_rounded
                                : Icons.notes_rounded,
                            color: colors.primary,
                          ),
                          title: Text(
                            note.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: note.plainText.trim().isEmpty
                              ? null
                              : Text(
                                  note.plainText.replaceAll(
                                    RegExp(r'\s+'),
                                    ' ',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                          onTap: () => Navigator.of(context).pop(note),
                        );
                      },
                    );
                  },
            ),
          ),
        ],
      ),
    );
  }
}
