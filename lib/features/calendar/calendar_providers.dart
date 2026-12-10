import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/storage/error_log.dart';

DateTime calendarMonthKey(DateTime value) => DateTime(value.year, value.month);

DateTime calendarWeekStart(DateTime value) {
  final DateTime day = DateTime(value.year, value.month, value.day);
  return day.subtract(Duration(days: day.weekday - 1));
}

Future<T> _guard<T>(String context, Future<T> Function() action) async {
  try {
    return await action();
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, context);
    rethrow;
  }
}

/// Counts for the full 6-week month grid, keyed by local midnight.
final calendarCountsProvider = FutureProvider.autoDispose
    .family<Map<DateTime, int>, DateTime>((Ref ref, DateTime month) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      final DateTime first = DateTime(month.year, month.month, 1);
      final DateTime start = calendarWeekStart(first);
      return _guard(
        'calendar_counts',
        () => bootstrap.notes.calendarCounts(
          start,
          start.add(const Duration(days: 42)),
        ),
      );
    });

/// Notes created on one local day.
final calendarDayNotesProvider = FutureProvider.autoDispose
    .family<List<NoteSummary>, DateTime>((Ref ref, DateTime day) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return _guard(
        'calendar_day_notes',
        () => bootstrap.notes.notesForDay(day),
      );
    });
