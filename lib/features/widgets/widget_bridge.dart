import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/storage/error_log.dart';
import 'widget_models.dart';

/// Thin, failure-tolerant wrapper around `home_widget`.
///
/// Values are written under `widget_<family>` and the matching native provider
/// is asked to redraw. Updates are intentionally best-effort: a missing
/// platform widget, an unsupported desktop target, or a launcher that disallows
/// pinning must never interrupt note-taking.
class WidgetBridge {
  WidgetBridge._();

  static final WidgetBridge instance = WidgetBridge._();

  static const String _appGroupId = 'group.com.mynotes.easynotes_clone';

  DateTime? _lastScheduledAt;

  bool get isSupported {
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
  }

  bool get isAndroid {
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  Future<void> initialize() async {
    if (!isSupported) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        await HomeWidget.setAppGroupId(_appGroupId);
      } on Object catch (error, stackTrace) {
        ErrorLog.instance.record(error, stackTrace, 'widget_app_group');
      }
    }
  }

  Future<void> publishAll(
    Map<WidgetFamily, Map<String, dynamic>> payloads,
  ) async {
    if (!isSupported) {
      return;
    }
    await initialize();

    for (final MapEntry<WidgetFamily, Map<String, dynamic>> entry
        in payloads.entries) {
      try {
        await HomeWidget.saveWidgetData<String>(
          'widget_${entry.key.storage}',
          jsonEncode(entry.value),
        );
      } on Object catch (error, stackTrace) {
        ErrorLog.instance.record(
          error,
          stackTrace,
          'widget_save_${entry.key.storage}',
        );
      }
    }

    try {
      await HomeWidget.saveWidgetData<String>(
        'widget_index',
        jsonEncode(
          payloads.keys
              .map((WidgetFamily family) => family.storage)
              .toList(growable: false),
        ),
      );
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'widget_save_index');
    }

    for (final WidgetFamily family in payloads.keys) {
      await _updateProvider(family);
    }
    await _scheduleMidnightRefresh();
  }

  Future<bool> requestPin(WidgetFamily family) async {
    if (!isAndroid) {
      return false;
    }
    try {
      final bool? supported = await HomeWidget.isRequestPinWidgetSupported();
      if (supported != true) {
        return false;
      }
      await HomeWidget.requestPinWidget(
        qualifiedAndroidName: family.androidProviderClass,
      );
      return true;
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'widget_request_pin');
      return false;
    }
  }

  Future<void> _updateProvider(WidgetFamily family) async {
    try {
      await HomeWidget.updateWidget(
        qualifiedAndroidName: family.androidProviderClass,
        iOSName: family.iOSWidgetName,
      );
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'widget_update_${family.storage}',
      );
    }
  }

  /// Android schedules widget refreshes with AlarmManager. The next fourteen
  /// midnights keep calendars current when the app stays closed; app resume and
  /// every note save republish immediately (F-070).
  Future<void> _scheduleMidnightRefresh() async {
    if (!isAndroid) {
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime? last = _lastScheduledAt;
    if (last != null && now.difference(last) < const Duration(hours: 1)) {
      return;
    }
    final List<DateTime> times = <DateTime>[
      for (int day = 1; day <= 14; day++)
        DateTime(now.year, now.month, now.day + day, 0, 5),
    ];
    for (final WidgetFamily family in WidgetFamily.values) {
      try {
        await HomeWidget.scheduleWidgetUpdates(
          times,
          qualifiedAndroidName: family.androidProviderClass,
        );
      } on Object catch (error, stackTrace) {
        ErrorLog.instance.record(
          error,
          stackTrace,
          'widget_schedule_${family.storage}',
        );
      }
    }
    _lastScheduledAt = now;
  }
}
