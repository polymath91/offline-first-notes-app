import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/drive_sync_runtime.dart';
import 'app/intake_service.dart';
import 'app/reminder_runtime.dart';
import 'core/storage/error_log.dart';
import 'features/widgets/widget_runtime.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Local photos and thumbnails are the main memory pressure on long note
  // lists; cap the decoded image cache at the plan's 256 MB budget.
  PaintingBinding.instance.imageCache
    ..maximumSizeBytes = 256 * 1024 * 1024
    ..maximumSize = 512;

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    ErrorLog.instance.record(details.exception, details.stack, details.library);
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    ErrorLog.instance.record(error, stack, 'platform');
    return true;
  };

  final ProviderContainer container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const WidgetRuntime(
        child: ReminderRuntime(child: DriveSyncRuntime(child: EasyNotesApp())),
      ),
    ),
  );
  unawaited(startIntake(container));
}
