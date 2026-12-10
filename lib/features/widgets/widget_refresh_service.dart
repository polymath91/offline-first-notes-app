import 'dart:async';

import '../../core/storage/error_log.dart';
import 'widget_bridge.dart';
import 'widget_models.dart';
import 'widget_repository.dart';

/// Debounces widget refreshes after note edits and reconciles every configured
/// provider with the database.
class WidgetRefreshService {
  WidgetRefreshService._();

  static final WidgetRefreshService instance = WidgetRefreshService._();

  WidgetRepository? _repository;
  Timer? _debounce;
  bool _running = false;
  bool _dirty = false;

  void configure(WidgetRepository repository) {
    _repository = repository;
  }

  /// Called after a note, category, or widget configuration changes. Multiple
  /// edits inside the debounce window collapse into one platform update.
  void requestRefresh({Duration delay = const Duration(milliseconds: 550)}) {
    if (_repository == null) {
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(delay, () {
      unawaited(refreshNow());
    });
  }

  Future<void> refreshNow() async {
    final WidgetRepository? repository = _repository;
    if (repository == null || !WidgetBridge.instance.isSupported) {
      return;
    }
    if (_running) {
      _dirty = true;
      return;
    }
    _running = true;
    try {
      final Map<WidgetFamily, Map<String, dynamic>> payloads = await repository
          .buildPlatformPayloads();
      await WidgetBridge.instance.publishAll(payloads);
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'widget_refresh');
    } finally {
      _running = false;
      if (_dirty) {
        _dirty = false;
        unawaited(refreshNow());
      }
    }
  }

  void dispose() {
    _debounce?.cancel();
    _debounce = null;
  }
}
