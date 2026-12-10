import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/error_log.dart';
import '../features/sync/sync_providers.dart';

/// Runs the opt-in Drive auto-sync after launch and on resume. It never shows a
/// sign-in prompt; only an already-connected account is used.
class DriveSyncRuntime extends ConsumerStatefulWidget {
  const DriveSyncRuntime({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DriveSyncRuntime> createState() => _DriveSyncRuntimeState();
}

class _DriveSyncRuntimeState extends ConsumerState<DriveSyncRuntime>
    with WidgetsBindingObserver {
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_run());
    }
  }

  Future<void> _run() async {
    if (_running) {
      return;
    }
    _running = true;
    try {
      final service = await ref.read(driveSyncServiceProvider.future);
      await service.runAutoSync();
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'drive_sync_runtime');
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
