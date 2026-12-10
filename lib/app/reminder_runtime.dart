import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/error_log.dart';
import '../features/reminders/reminder_notification_service.dart';
import '../features/reminders/reminders_providers.dart';
import 'providers.dart';
import 'router.dart';

/// Owns notification taps and keeps alarms reconciled with the database.
///
/// [createBootstrap] performs the first restore so reminders survive a reboot
/// even before any screen asks for data. This widget repeats the reconciliation
/// on resume, which covers timezone changes and exact-alarm permission changes.
class ReminderRuntime extends ConsumerStatefulWidget {
  const ReminderRuntime({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderRuntime> createState() => _ReminderRuntimeState();
}

class _ReminderRuntimeState extends ConsumerState<ReminderRuntime>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ReminderNotificationService.instance.onOpenNote = (int noteId) {
      if (noteId > 0) {
        unawaited(appRouter.push('/note/$noteId'));
      }
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    try {
      await ref.read(appBootstrapProvider.future);
      await ReminderNotificationService.instance.openPendingNote();
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'reminder_runtime_start');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    unawaited(_sync());
  }

  Future<void> _sync() async {
    try {
      ref.invalidate(reminderMaintenanceProvider);
      await ref.read(reminderMaintenanceProvider.future);
      await ReminderNotificationService.instance.openPendingNote();
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'reminder_runtime_sync');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ReminderNotificationService.instance.onOpenNote = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
