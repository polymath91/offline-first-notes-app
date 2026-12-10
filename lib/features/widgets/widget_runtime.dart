import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/storage/error_log.dart';
import 'widget_refresh_service.dart';

/// Publishes widget content at startup and whenever the app resumes. The
/// service is configured during bootstrap, so the first frame can continue
/// while the platform receivers refresh in the background.
class WidgetRuntime extends ConsumerStatefulWidget {
  const WidgetRuntime({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<WidgetRuntime> createState() => _WidgetRuntimeState();
}

class _WidgetRuntimeState extends ConsumerState<WidgetRuntime>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_refresh());
    });
  }

  Future<void> _refresh() async {
    try {
      await ref.read(appBootstrapProvider.future);
      await WidgetRefreshService.instance.refreshNow();
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'widget_runtime');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
