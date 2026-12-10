import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/daos/reminders_dao.dart';
import '../../core/database/models.dart';
import '../../core/storage/error_log.dart';
import 'reminder_notification_service.dart';
import 'reminder_repository.dart';

Future<T> _guard<T>(String context, Future<T> Function() action) async {
  try {
    return await action();
  } catch (error, stackTrace) {
    ErrorLog.instance.record(error, stackTrace, context);
    rethrow;
  }
}

final remindersDaoProvider = FutureProvider<RemindersDao>((Ref ref) async {
  return (await ref.watch(appBootstrapProvider.future)).reminders;
});

final reminderNotificationsProvider = Provider<ReminderNotificationService>((
  Ref ref,
) {
  return ReminderNotificationService.instance;
});

final reminderRepositoryProvider = FutureProvider<ReminderRepository>((
  Ref ref,
) async {
  final RemindersDao dao = await ref.watch(remindersDaoProvider.future);
  final ReminderNotificationService notifications = ref.watch(
    reminderNotificationsProvider,
  );
  return ReminderRepository(dao, notifications);
});

final remindersProvider = FutureProvider.autoDispose<List<Reminder>>((
  Ref ref,
) async {
  final ReminderRepository repository = await ref.watch(
    reminderRepositoryProvider.future,
  );
  return _guard('reminders_list', repository.list);
});

final noteRemindersProvider = FutureProvider.autoDispose
    .family<List<Reminder>, int>((Ref ref, int noteId) async {
      final ReminderRepository repository = await ref.watch(
        reminderRepositoryProvider.future,
      );
      return _guard('note_reminders', () => repository.forNote(noteId));
    });

final reminderByIdProvider = FutureProvider.autoDispose.family<Reminder?, int>((
  Ref ref,
  int id,
) async {
  final ReminderRepository repository = await ref.watch(
    reminderRepositoryProvider.future,
  );
  return _guard('reminder_by_id', () => repository.byId(id));
});

/// Runs at app startup (through [createBootstrap]) and whenever the app
/// resumes, so reboot/timezone changes self-heal without user action.
final reminderMaintenanceProvider = FutureProvider<void>((Ref ref) async {
  final ReminderRepository repository = await ref.watch(
    reminderRepositoryProvider.future,
  );
  await _guard('reminders_sync', repository.syncAll);
});

/// Marks reminder surfaces stale after a write.
void refreshReminderSurfaces(WidgetRef ref, {int? noteId}) {
  ref.invalidate(remindersProvider);
  if (noteId != null) {
    ref.invalidate(noteRemindersProvider(noteId));
  }
  ref.invalidate(reminderMaintenanceProvider);
}
