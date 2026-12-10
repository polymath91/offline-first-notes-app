import 'package:path/path.dart' as p;

/// Sentinel stored in `reminders.ringtone_uri` for a silent reminder.
const String kSilentReminderRingtone = 'silent';

/// Built-in Android sound URIs that the system can always resolve.
const String kSystemNotificationRingtone = 'system:notification';
const String kSystemAlarmRingtone = 'system:alarm';
const String kSystemRingtone = 'system:ringtone';

/// Null / empty means "use the system default notification sound".
bool isSilentReminderRingtone(String? uri) => uri == kSilentReminderRingtone;

bool isCustomReminderRingtone(String? uri) {
  return uri != null &&
      uri.isNotEmpty &&
      uri != kSilentReminderRingtone &&
      !uri.startsWith('system:');
}

/// Resolves a built-in choice to an Android content URI.
String? androidSystemRingtoneUri(String? uri) {
  return switch (uri) {
    kSystemNotificationRingtone =>
      'content://settings/system/notification_sound',
    kSystemAlarmRingtone => 'content://settings/system/alarm_alert',
    kSystemRingtone => 'content://settings/system/ringtone',
    _ => null,
  };
}

String reminderRingtoneLabel(String? uri) {
  if (uri == null || uri.isEmpty) {
    return 'System default';
  }
  if (isSilentReminderRingtone(uri)) {
    return 'Silent';
  }
  return switch (uri) {
    kSystemNotificationRingtone => 'System notification',
    kSystemAlarmRingtone => 'System alarm',
    kSystemRingtone => 'System ringtone',
    _ => p.basename(uri),
  };
}
