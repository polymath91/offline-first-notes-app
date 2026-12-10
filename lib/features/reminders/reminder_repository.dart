import '../../core/database/daos/reminders_dao.dart';
import '../../core/database/models.dart';
import 'reminder_notification_service.dart';
import 'reminder_schedule.dart';

/// Coordinates the reminder table with the local notification scheduler.
class ReminderRepository {
  ReminderRepository(this._dao, this._notifications);

  final RemindersDao _dao;
  final ReminderNotificationService _notifications;

  Future<List<Reminder>> list() => _dao.all();

  Future<List<Reminder>> forNote(int noteId) => _dao.forNote(noteId);

  Future<Reminder?> byId(int id) => _dao.byId(id);

  Future<Reminder> save({
    int? id,
    required int noteId,
    required DateTime triggerAt,
    required ReminderRepeat repeat,
    required int snoozeMinutes,
    String? ringtoneUri,
  }) async {
    final DateTime now = DateTime.now();
    if (!ReminderSchedule.isValid(triggerAt, repeat, now)) {
      throw ArgumentError('Choose a time in the future');
    }
    final DateTime normalized =
        ReminderSchedule.nextAfter(triggerAt.toUtc(), repeat, now) ??
        triggerAt.toUtc();
    final String timezone = _notifications.timeZoneName;
    int reminderId;
    if (id == null) {
      reminderId = await _dao.create(
        noteId: noteId,
        triggerAt: normalized,
        repeat: repeat,
        snoozeMinutes: snoozeMinutes,
        timezoneName: timezone,
        ringtoneUri: ringtoneUri,
      );
    } else {
      reminderId = id;
      await _dao.update(
        reminderId,
        triggerAt: normalized,
        repeat: repeat,
        snoozeMinutes: snoozeMinutes,
        timezoneName: timezone,
        ringtoneUri: ringtoneUri,
        enabled: true,
      );
    }
    final Reminder? saved = await _dao.byId(reminderId);
    if (saved != null) {
      await _notifications.cancel(saved);
      await _notifications.schedule(saved);
      return saved;
    }
    throw StateError('Reminder $reminderId could not be loaded');
  }

  Future<void> delete(Reminder reminder) async {
    await _notifications.cancel(reminder);
    await _dao.delete(reminder.id);
  }

  Future<void> setEnabled(Reminder reminder, bool enabled) async {
    await _dao.setEnabled(reminder.id, enabled);
    final Reminder? fresh = await _dao.byId(reminder.id);
    if (fresh == null) {
      return;
    }
    if (enabled) {
      await _notifications.schedule(fresh);
    } else {
      await _notifications.cancel(fresh);
    }
  }

  Future<void> markDone(Reminder reminder) async {
    await _notifications.cancel(reminder);
    await _dao.markDone(reminder.id);
  }

  Future<void> snooze(Reminder reminder, int minutes) async {
    await _dao.setSnoozeMinutes(reminder.id, minutes);
    await _notifications.snooze(
      reminder.copyWith(snoozeMinutes: minutes),
      minutes,
    );
  }

  /// Reconciles the database with the system scheduler.
  ///
  /// Repeating reminders are advanced past "now" so overdue occurrences do not
  /// pile up. One-shot reminders in the past stay visible in the Past section
  /// until the user marks them done.
  Future<void> syncAll() async {
    final DateTime now = DateTime.now();
    final List<Reminder> all = await _dao.all();
    final List<Reminder> schedulable = <Reminder>[];
    for (final Reminder reminder in all) {
      if (!reminder.enabled) {
        continue;
      }
      if (reminder.repeat.isRepeating) {
        final DateTime? next = ReminderSchedule.nextAfter(
          reminder.triggerAt,
          reminder.repeat,
          now,
        );
        if (next == null) {
          continue;
        }
        if (next != reminder.triggerAt) {
          await _dao.setTriggerAt(reminder.id, next);
        }
        schedulable.add(reminder.copyWith(triggerAt: next));
      } else if (reminder.triggerAt.isAfter(now)) {
        schedulable.add(reminder);
      }
    }
    await _notifications.syncAll(schedulable);
  }
}
