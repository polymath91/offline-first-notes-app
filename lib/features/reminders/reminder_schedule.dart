import '../../core/database/models.dart';

/// Pure recurrence helpers shared by the editor, list, and scheduler.
///
/// Reminder anchors are stored in UTC but recurrence is evaluated in the
/// device's local wall clock so "every day at 09:00" stays at 09:00 across
/// daylight-saving changes.
abstract final class ReminderSchedule {
  /// Next occurrence strictly after [now], or null for a past one-shot.
  static DateTime? nextAfter(
    DateTime triggerAt,
    ReminderRepeat repeat,
    DateTime now,
  ) {
    final DateTime localAnchor = triggerAt.toLocal();
    final DateTime localNow = now.toLocal();

    if (repeat == ReminderRepeat.none) {
      return localAnchor.isAfter(localNow) ? triggerAt : null;
    }

    DateTime candidate = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
      localAnchor.hour,
      localAnchor.minute,
      localAnchor.second,
      localAnchor.millisecond,
    );

    switch (repeat) {
      case ReminderRepeat.daily:
        if (!candidate.isAfter(localNow)) {
          candidate = candidate.add(const Duration(days: 1));
        }
      case ReminderRepeat.weekly:
        final int diff = (localAnchor.weekday - candidate.weekday + 7) % 7;
        candidate = candidate.add(Duration(days: diff));
        if (!candidate.isAfter(localNow)) {
          candidate = candidate.add(const Duration(days: 7));
        }
      case ReminderRepeat.none:
        return null;
    }
    return candidate.toUtc();
  }

  /// The next [count] occurrences, used by the reminder editor preview.
  static List<DateTime> upcoming(
    DateTime triggerAt,
    ReminderRepeat repeat,
    DateTime now, {
    int count = 5,
  }) {
    final List<DateTime> result = <DateTime>[];
    DateTime? cursor = nextAfter(triggerAt, repeat, now);
    while (cursor != null && result.length < count) {
      result.add(cursor);
      if (repeat == ReminderRepeat.none) {
        break;
      }
      cursor = nextAfter(
        cursor,
        repeat,
        cursor.toLocal().add(const Duration(seconds: 1)),
      );
    }
    return result;
  }

  /// True when a non-repeating reminder can be saved without immediately
  /// becoming overdue.
  static bool isValid(DateTime triggerAt, ReminderRepeat repeat, DateTime now) {
    if (repeat.isRepeating) {
      return true;
    }
    return triggerAt.isAfter(now);
  }
}
