import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/database/models.dart';
import '../../core/storage/error_log.dart';
import 'reminder_ringtone.dart';
import 'reminder_schedule.dart';

/// iOS notification category that exposes the same Snooze action as Android.
final DarwinNotificationCategory _reminderCategory = DarwinNotificationCategory(
  'note_reminder',
  actions: <DarwinNotificationAction>[
    DarwinNotificationAction.plain('snooze', 'Snooze'),
  ],
);

/// Serialized notification payload. Kept small so it can be parsed from the
/// background isolate when a snooze action is tapped.
@immutable
class ReminderNotificationPayload {
  const ReminderNotificationPayload({
    required this.reminderId,
    required this.noteId,
    required this.snoozeMinutes,
    this.title,
    this.ringtoneUri,
  });

  static ReminderNotificationPayload fromReminder(Reminder reminder) {
    return ReminderNotificationPayload(
      reminderId: reminder.id,
      noteId: reminder.noteId,
      title: reminder.displayNoteTitle,
      ringtoneUri: reminder.ringtoneUri,
      snoozeMinutes: reminder.snoozeMinutes,
    );
  }

  final int reminderId;
  final int noteId;
  final String? title;
  final String? ringtoneUri;
  final int snoozeMinutes;

  String encode() => jsonEncode(<String, Object?>{
    'reminderId': reminderId,
    'noteId': noteId,
    'title': title,
    'ringtoneUri': ringtoneUri,
    'snoozeMinutes': snoozeMinutes,
  });

  static ReminderNotificationPayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return ReminderNotificationPayload(
        reminderId: (decoded['reminderId'] as num?)?.toInt() ?? 0,
        noteId: (decoded['noteId'] as num?)?.toInt() ?? 0,
        title: decoded['title'] as String?,
        ringtoneUri: decoded['ringtoneUri'] as String?,
        snoozeMinutes: (decoded['snoozeMinutes'] as num?)?.toInt() ?? 10,
      );
    } on FormatException {
      return null;
    }
  }
}

/// Local notifications for note reminders (F-058..F-061).
///
/// All plugin calls are failure-tolerant: desktop QA builds and platforms
/// without a notification backend simply report the feature as unavailable.
class ReminderNotificationService {
  ReminderNotificationService._();

  static final ReminderNotificationService instance =
      ReminderNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _available = false;
  bool _timeZoneResolved = false;
  bool masterEnabled = true;
  int? _pendingNoteId;
  String _timeZoneName = 'UTC';

  /// Set by the app runtime after the router is attached.
  ValueChanged<int>? onOpenNote;

  bool get isSupported {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  bool get isAvailable => _available;
  String get timeZoneName => _timeZoneName;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    if (!isSupported) {
      return;
    }
    try {
      tzdata.initializeTimeZones();
      try {
        final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
        _timeZoneName = info.identifier;
        _timeZoneResolved = true;
      } on Object {
        // The tz database stays on UTC. Absolute one-shot times remain correct;
        // recurring wall-clock reminders fall back to the UTC offset.
      }

      const AndroidInitializationSettings android =
          AndroidInitializationSettings('ic_stat_note');
      final DarwinInitializationSettings darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestSoundPermission: false,
        requestBadgePermission: false,
        defaultPresentAlert: true,
        defaultPresentSound: true,
        defaultPresentBadge: false,
        notificationCategories: <DarwinNotificationCategory>[_reminderCategory],
      );
      await _plugin.initialize(
        settings: InitializationSettings(android: android, iOS: darwin),
        onDidReceiveNotificationResponse: _handleForegroundResponse,
        onDidReceiveBackgroundNotificationResponse:
            reminderNotificationBackgroundResponse,
      );
      _available = true;

      final NotificationAppLaunchDetails? launch = await _plugin
          .getNotificationAppLaunchDetails();
      final ReminderNotificationPayload? payload =
          ReminderNotificationPayload.decode(
            launch?.notificationResponse?.payload,
          );
      if (launch?.didNotificationLaunchApp ?? false) {
        if (payload != null && payload.noteId > 0) {
          _pendingNoteId = payload.noteId;
        }
      }
    } on Object catch (error, stackTrace) {
      _available = false;
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_initialize',
      );
    }
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (!_available) {
      return false;
    }
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.requestNotificationsPermission() ?? false;
      }
      final IOSFlutterLocalNotificationsPlugin? ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            sound: true,
            badge: false,
          ) ??
          false;
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_permission',
      );
      return false;
    }
  }

  Future<bool> areNotificationsEnabled() async {
    await initialize();
    if (!_available) {
      return false;
    }
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.areNotificationsEnabled() ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final IOSFlutterLocalNotificationsPlugin? ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final NotificationsEnabledOptions? options = await ios
            ?.checkPermissions();
        return options?.isEnabled ?? false;
      }
      return false;
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_status',
      );
      return false;
    }
  }

  Future<bool> canScheduleExact() async {
    await initialize();
    if (!_available || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.canScheduleExactNotifications() ?? false;
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_exact_status',
      );
      return false;
    }
  }

  Future<bool> requestExactPermission() async {
    await initialize();
    if (!_available || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestExactAlarmsPermission() ?? false;
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_exact_request',
      );
      return false;
    }
  }

  Future<bool> openSystemSettings() async {
    await initialize();
    if (!_available) {
      return false;
    }
    try {
      return await _plugin.openAppNotificationSettings() ?? false;
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_open_settings',
      );
      return false;
    }
  }

  Future<void> schedule(Reminder reminder) async {
    await initialize();
    if (!_available || !masterEnabled || !reminder.enabled) {
      return;
    }
    final DateTime? next = ReminderSchedule.nextAfter(
      reminder.triggerAt,
      reminder.repeat,
      DateTime.now(),
    );
    if (next == null) {
      return;
    }
    try {
      await _scheduleAt(
        id: reminder.notificationId,
        when: next,
        title: reminder.displayNoteTitle,
        body: _bodyFor(reminder.repeat),
        payload: ReminderNotificationPayload.fromReminder(reminder),
        repeat: reminder.repeat,
        ringtoneUri: reminder.ringtoneUri,
        snoozed: false,
      );
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_schedule',
      );
    }
  }

  Future<void> snooze(Reminder reminder, int minutes) async {
    await initialize();
    if (!_available) {
      return;
    }
    final DateTime when = DateTime.now().add(Duration(minutes: minutes));
    try {
      await _scheduleAt(
        id: reminder.snoozeNotificationId,
        when: when,
        title: reminder.displayNoteTitle,
        body: 'Snoozed for $minutes minutes',
        payload: ReminderNotificationPayload.fromReminder(reminder),
        repeat: ReminderRepeat.none,
        ringtoneUri: reminder.ringtoneUri,
        snoozed: true,
      );
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_snooze',
      );
    }
  }

  Future<void> cancel(Reminder reminder) async {
    await initialize();
    if (!_available) {
      return;
    }
    try {
      await _plugin.cancel(id: reminder.notificationId);
      await _plugin.cancel(id: reminder.snoozeNotificationId);
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_cancel',
      );
    }
  }

  /// Cancels every pending reminder and schedules [reminders]. Called on app
  /// start and resume so reboots, timezone changes, and edits self-heal.
  Future<void> syncAll(Iterable<Reminder> reminders) async {
    await initialize();
    if (!_available) {
      return;
    }
    try {
      // Cancel only the regular reminder range. Pending snoozes (>= 20000)
      // should survive an app resume.
      final List<PendingNotificationRequest> pending = await _plugin
          .pendingNotificationRequests();
      for (final PendingNotificationRequest request in pending) {
        if (request.id >= 10000 && request.id < 20000) {
          await _plugin.cancel(id: request.id);
        }
      }
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_clear',
      );
    }
    if (!masterEnabled) {
      return;
    }
    for (final Reminder reminder in reminders) {
      await schedule(reminder);
    }
  }

  Future<void> cancelAll() async {
    await initialize();
    if (!_available) {
      return;
    }
    try {
      await _plugin.cancelAllPendingNotifications();
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_cancel_all',
      );
    }
  }

  Future<void> showTestNotification() async {
    await initialize();
    if (!_available) {
      return;
    }
    final DateTime when = DateTime.now().add(const Duration(seconds: 5));
    try {
      await _scheduleAt(
        id: 99001,
        when: when,
        title: 'Reminders are ready',
        body: 'This is how a note reminder will look.',
        payload: const ReminderNotificationPayload(
          reminderId: 0,
          noteId: 0,
          snoozeMinutes: 10,
        ),
        repeat: ReminderRepeat.none,
        ringtoneUri: null,
        snoozed: false,
      );
    } on Object catch (error, stackTrace) {
      ErrorLog.instance.record(
        error,
        stackTrace,
        'reminder_notifications_test',
      );
    }
  }

  Future<void> openPendingNote() async {
    final int? noteId = _pendingNoteId;
    if (noteId == null) {
      return;
    }
    _pendingNoteId = null;
    onOpenNote?.call(noteId);
  }

  Future<void> _scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required ReminderNotificationPayload payload,
    required ReminderRepeat repeat,
    required String? ringtoneUri,
    required bool snoozed,
  }) async {
    final tz.TZDateTime scheduled = tz.TZDateTime.from(
      _timeZoneResolved ? when.toLocal() : when.toUtc(),
      tz.local,
    );
    final DateTimeComponents? components = switch (repeat) {
      ReminderRepeat.daily => DateTimeComponents.time,
      ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
      ReminderRepeat.none => null,
    };
    final NotificationDetails details = reminderNotificationDetails(
      ringtoneUri: ringtoneUri,
      snoozed: snoozed,
    );
    AndroidScheduleMode mode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (defaultTargetPlatform == TargetPlatform.android) {
      if (await canScheduleExact()) {
        mode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    }
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: mode,
        title: title,
        body: body,
        payload: payload.encode(),
        matchDateTimeComponents: components,
      );
    } on Object {
      if (mode != AndroidScheduleMode.exactAllowWhileIdle) {
        rethrow;
      }
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload.encode(),
        matchDateTimeComponents: components,
      );
    }
  }

  String _bodyFor(ReminderRepeat repeat) {
    return switch (repeat) {
      ReminderRepeat.none => 'Tap to open this note.',
      ReminderRepeat.daily => 'Repeats every day',
      ReminderRepeat.weekly => 'Repeats every week',
    };
  }

  void _handleForegroundResponse(NotificationResponse response) {
    final ReminderNotificationPayload? payload =
        ReminderNotificationPayload.decode(response.payload);
    if (response.actionId == 'snooze') {
      unawaited(_snoozeFromPayload(payload));
      return;
    }
    final int noteId = payload?.noteId ?? 0;
    if (noteId <= 0) {
      return;
    }
    if (onOpenNote != null) {
      onOpenNote!.call(noteId);
    } else {
      _pendingNoteId = noteId;
    }
  }
}

/// Shared notification styling for scheduled and snoozed reminders.
NotificationDetails reminderNotificationDetails({
  required String? ringtoneUri,
  bool snoozed = false,
}) {
  final bool silent = isSilentReminderRingtone(ringtoneUri);
  final String? systemUri = androidSystemRingtoneUri(ringtoneUri);
  final String? customPath = isCustomReminderRingtone(ringtoneUri)
      ? ringtoneUri
      : null;
  final bool customExists = customPath != null && File(customPath).existsSync();
  final String channelKey = silent
      ? 'silent'
      : systemUri != null
      ? systemUri.hashCode.toRadixString(16)
      : customExists
      ? customPath.hashCode.toRadixString(16)
      : 'default';
  final String channelId =
      '${snoozed ? 'reminders_snoozed' : 'reminders'}_$channelKey';
  final AndroidNotificationDetails android = AndroidNotificationDetails(
    channelId,
    snoozed ? 'Snoozed note reminders' : 'Note reminders',
    channelDescription:
        'Reminders you set on notes. Only you receive these alerts.',
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.private,
    playSound: !silent,
    enableVibration: !silent,
    sound: silent
        ? null
        : systemUri != null
        ? UriAndroidNotificationSound(systemUri)
        : customExists
        ? UriAndroidNotificationSound(Uri.file(customPath).toString())
        : null,
    actions: const <AndroidNotificationAction>[
      AndroidNotificationAction(
        'snooze',
        'Snooze',
        showsUserInterface: false,
        cancelNotification: true,
      ),
      AndroidNotificationAction(
        'open',
        'Open',
        showsUserInterface: true,
        cancelNotification: true,
      ),
    ],
  );
  final DarwinNotificationDetails darwin = DarwinNotificationDetails(
    presentAlert: true,
    presentSound: !silent,
    presentBadge: false,
    categoryIdentifier: 'note_reminder',
  );
  return NotificationDetails(android: android, iOS: darwin);
}

/// Background isolate entry point for notification actions.
@pragma('vm:entry-point')
void reminderNotificationBackgroundResponse(NotificationResponse response) {
  if (response.actionId != 'snooze') {
    return;
  }
  unawaited(
    _snoozeFromPayload(ReminderNotificationPayload.decode(response.payload)),
  );
}

Future<void> _snoozeFromPayload(ReminderNotificationPayload? payload) async {
  if (payload == null) {
    return;
  }
  final int minutes = payload.snoozeMinutes <= 0 ? 10 : payload.snoozeMinutes;
  try {
    tzdata.initializeTimeZones();
    final FlutterLocalNotificationsPlugin plugin =
        FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_stat_note'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
          notificationCategories: <DarwinNotificationCategory>[
            _reminderCategory,
          ],
        ),
      ),
    );
    await plugin.zonedSchedule(
      id: 20000 + payload.reminderId,
      scheduledDate: tz.TZDateTime.from(
        DateTime.now().add(Duration(minutes: minutes)).toUtc(),
        tz.local,
      ),
      notificationDetails: reminderNotificationDetails(
        ringtoneUri: payload.ringtoneUri,
        snoozed: true,
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: payload.title ?? 'Note reminder',
      body: 'Snoozed for $minutes minutes',
      payload: payload.encode(),
    );
  } on Object catch (error, stackTrace) {
    ErrorLog.instance.record(
      error,
      stackTrace,
      'reminder_notifications_background_snooze',
    );
  }
}
