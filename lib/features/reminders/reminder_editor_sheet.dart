import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/loading_state.dart';
import '../notes/note_providers.dart';
import 'reminder_repository.dart';
import 'reminder_ringtone.dart';
import 'reminder_ringtone_picker.dart';
import 'reminder_schedule.dart';
import 'reminders_providers.dart';

/// S-36 Reminder editor. Returns true when a reminder was saved or removed.
Future<bool?> showReminderEditor({
  required BuildContext context,
  required int noteId,
  int? reminderId,
}) {
  return showAppSheet<bool>(
    context: context,
    builder: (BuildContext sheetContext) {
      return _ReminderEditorSheet(noteId: noteId, reminderId: reminderId);
    },
  );
}

class _ReminderEditorSheet extends ConsumerWidget {
  const _ReminderEditorSheet({required this.noteId, this.reminderId});

  final int noteId;
  final int? reminderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String noteTitle =
        ref.watch(noteByIdProvider(noteId)).valueOrNull?.displayTitle ??
        'This note';
    final int? id = reminderId;
    if (id == null) {
      return _ReminderForm(noteId: noteId, noteTitle: noteTitle);
    }
    final AsyncValue<Reminder?> reminderAsync = ref.watch(
      reminderByIdProvider(id),
    );
    return reminderAsync.when(
      loading: () => const SizedBox(height: 220, child: LoadingState()),
      error: (Object error, StackTrace stackTrace) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Text(
          'This reminder could not be loaded.',
          style: TextStyle(color: context.colors.error),
        ),
      ),
      data: (Reminder? reminder) {
        if (reminder == null) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.xxl),
            child: Text('This reminder no longer exists.'),
          );
        }
        return _ReminderForm(
          noteId: noteId,
          noteTitle: reminder.displayNoteTitle,
          existing: reminder,
        );
      },
    );
  }
}

class _ReminderForm extends ConsumerStatefulWidget {
  const _ReminderForm({
    required this.noteId,
    required this.noteTitle,
    this.existing,
  });

  final int noteId;
  final String noteTitle;
  final Reminder? existing;

  @override
  ConsumerState<_ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends ConsumerState<_ReminderForm> {
  late DateTime _date;
  late TimeOfDay _time;
  late ReminderRepeat _repeat;
  late int _snoozeMinutes;
  String? _ringtoneUri;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final Reminder? existing = widget.existing;
    final DateTime base =
        existing?.localTriggerAt ??
        DateTime.now().add(const Duration(hours: 1));
    _date = DateTime(base.year, base.month, base.day);
    _time = TimeOfDay(hour: base.hour, minute: base.minute);
    _repeat = existing?.repeat ?? ReminderRepeat.none;
    _snoozeMinutes = existing?.snoozeMinutes ?? 10;
    _ringtoneUri = existing?.ringtoneUri;
    _loadDefaults();
  }

  Future<void> _loadDefaults() async {
    if (widget.existing != null) {
      return;
    }
    final settings = await ref.read(settingsRepositoryProvider.future);
    final int snooze = await settings.reminderSnoozeMinutes();
    final String? ringtone = await settings.reminderRingtone();
    if (!mounted) {
      return;
    }
    setState(() {
      _snoozeMinutes = snooze <= 0 ? 10 : snooze;
      _ringtoneUri = ringtone;
    });
  }

  DateTime get _triggerAt {
    return DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10, 12, 31),
      helpText: 'Reminder date',
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Reminder time',
    );
    if (picked != null && mounted) {
      setState(() => _time = picked);
    }
  }

  Future<void> _pickRingtone() async {
    final ReminderRingtoneChoice? choice = await showReminderRingtonePicker(
      context: context,
      selected: _ringtoneUri,
    );
    if (choice != null && mounted) {
      setState(() => _ringtoneUri = choice.uri);
    }
  }

  Future<void> _save() async {
    final DateTime trigger = _triggerAt;
    if (!ReminderSchedule.isValid(trigger, _repeat, DateTime.now())) {
      setState(() {
        _error = 'Choose a time in the future, or make the reminder repeat.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    try {
      final ReminderRepository repository = await ref.read(
        reminderRepositoryProvider.future,
      );
      await repository.save(
        id: widget.existing?.id,
        noteId: widget.noteId,
        triggerAt: trigger,
        repeat: _repeat,
        snoozeMinutes: _snoozeMinutes,
        ringtoneUri: _ringtoneUri,
      );
      if (!mounted) {
        return;
      }
      navigator.pop(true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.existing == null ? 'Reminder saved' : 'Reminder updated',
            ),
          ),
        );
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$error';
        });
      }
    }
  }

  Future<void> _delete() async {
    final Reminder? existing = widget.existing;
    if (existing == null) {
      return;
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: 'Delete this reminder?',
          icon: Icons.alarm_off_rounded,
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
          child: const Text(
            'The note stays in your library; only this reminder is removed.',
          ),
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final ReminderRepository repository = await ref.read(
      reminderRepositoryProvider.future,
    );
    await repository.delete(existing);
    if (!mounted) {
      return;
    }
    navigator.pop(true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Reminder deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final List<DateTime> upcoming = ReminderSchedule.upcoming(
      _triggerAt,
      _repeat,
      DateTime.now(),
      count: 5,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  widget.existing == null ? 'New reminder' : 'Edit reminder',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.noteTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: _FieldButton(
                  icon: Icons.calendar_today_rounded,
                  label: DateFormat.yMMMMd().format(_date),
                  caption: 'Date',
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _FieldButton(
                  icon: Icons.schedule_rounded,
                  label: _time.format(context),
                  caption: 'Time',
                  onTap: _pickTime,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Repeat',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: colors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ReminderRepeat>(
              showSelectedIcon: false,
              segments: const <ButtonSegment<ReminderRepeat>>[
                ButtonSegment<ReminderRepeat>(
                  value: ReminderRepeat.none,
                  label: Text('Once'),
                ),
                ButtonSegment<ReminderRepeat>(
                  value: ReminderRepeat.daily,
                  label: Text('Daily'),
                ),
                ButtonSegment<ReminderRepeat>(
                  value: ReminderRepeat.weekly,
                  label: Text('Weekly'),
                ),
              ],
              selected: <ReminderRepeat>{_repeat},
              onSelectionChanged: (Set<ReminderRepeat> value) {
                setState(() {
                  _repeat = value.first;
                  _error = null;
                });
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SettingRow(
            icon: Icons.notifications_active_outlined,
            title: 'Ringtone',
            subtitle: reminderRingtoneLabel(_ringtoneUri),
            onTap: _pickRingtone,
          ),
          _SettingRow(
            icon: Icons.snooze_rounded,
            title: 'Snooze',
            subtitle: 'Used by the notification action and snooze menu',
            trailing: DropdownButton<int>(
              value: _snoozeMinutes,
              underline: const SizedBox.shrink(),
              items: const <DropdownMenuItem<int>>[
                DropdownMenuItem<int>(value: 10, child: Text('10 min')),
                DropdownMenuItem<int>(value: 30, child: Text('30 min')),
                DropdownMenuItem<int>(value: 60, child: Text('60 min')),
              ],
              onChanged: (int? value) {
                if (value != null) {
                  setState(() => _snoozeMinutes = value);
                }
              },
            ),
          ),
          if (upcoming.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            Text(
              _repeat == ReminderRepeat.none
                  ? 'This reminder'
                  : 'Next 5 reminders',
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: colors.textTertiary),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final DateTime occurrence in upcoming)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  DateFormat.yMMMEd().add_jm().format(occurrence.toLocal()),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                ),
              ),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              _error!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.error),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          Row(
            children: <Widget>[
              if (widget.existing != null)
                TextButton.icon(
                  onPressed: _saving ? null : _delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(foregroundColor: colors.danger),
                ),
              const Spacer(),
              TextButton(
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.alarm_add_rounded, size: 18),
                label: Text(widget.existing == null ? 'Set reminder' : 'Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldButton extends StatelessWidget {
  const _FieldButton({
    required this.icon,
    required this.label,
    required this.caption,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Material(
      color: colors.surfaceLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: colors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      caption.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.textTertiary,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return ListTile(
      leading: Icon(icon, color: colors.primary),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : Icon(Icons.chevron_right_rounded, color: colors.textHint)),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
