import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/settings_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/icon_tile.dart';
import 'reminder_notification_service.dart';
import 'reminder_ringtone.dart';
import 'reminder_ringtone_picker.dart';
import 'reminders_providers.dart';

/// S-38 Notification settings.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _loading = true;
  bool _busy = false;
  bool _master = true;
  bool _permissionGranted = false;
  bool _exactAllowed = false;
  int _snooze = 10;
  String? _ringtone;

  ReminderNotificationService get _service =>
      ref.read(reminderNotificationsProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final SettingsRepository settings = await ref.read(
      settingsRepositoryProvider.future,
    );
    final ReminderNotificationService service = _service;
    await service.initialize();
    final bool master = await settings.notificationsEnabled();
    final bool permission = await service.areNotificationsEnabled();
    final bool exact = await service.canScheduleExact();
    final int snooze = await settings.reminderSnoozeMinutes();
    final String? ringtone = await settings.reminderRingtone();
    if (!mounted) {
      return;
    }
    setState(() {
      _master = service.isSupported ? master : false;
      _permissionGranted = permission;
      _exactAllowed = exact;
      _snooze = snooze <= 0 ? 10 : snooze;
      _ringtone = ringtone;
      _loading = false;
    });
  }

  Future<void> _toggleMaster(bool value) async {
    setState(() => _busy = true);
    final SettingsRepository settings = await ref.read(
      settingsRepositoryProvider.future,
    );
    final ReminderNotificationService service = _service;
    if (value) {
      final bool granted = await service.requestPermission();
      if (!granted) {
        if (mounted) {
          setState(() => _busy = false);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Notifications are blocked by the system. Enable them in '
                  'settings first.',
                ),
              ),
            );
        }
        await _load();
        return;
      }
      await settings.setNotificationsEnabled(true);
      service.masterEnabled = true;
      ref.invalidate(reminderMaintenanceProvider);
      try {
        await ref.read(reminderMaintenanceProvider.future);
      } on Object {
        // The settings screen still reflects the switch; the reminder list
        // exposes a retry path if scheduling failed.
      }
    } else {
      await settings.setNotificationsEnabled(false);
      service.masterEnabled = false;
      await service.cancelAll();
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _master = value;
      _busy = false;
    });
    await _load();
  }

  Future<void> _requestPermission() async {
    setState(() => _busy = true);
    final bool granted = await _service.requestPermission();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    if (!granted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Notification permission was not granted.'),
          ),
        );
    }
    await _load();
  }

  Future<void> _requestExact() async {
    setState(() => _busy = true);
    await _service.requestExactPermission();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    await _load();
  }

  Future<void> _openSystemSettings() async {
    final bool opened = await _service.openSystemSettings();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Open Android settings and allow notifications.'),
          ),
        );
    }
  }

  Future<void> _setSnooze(int minutes) async {
    final SettingsRepository settings = await ref.read(
      settingsRepositoryProvider.future,
    );
    await settings.setReminderSnoozeMinutes(minutes);
    if (mounted) {
      setState(() => _snooze = minutes);
    }
  }

  Future<void> _pickRingtone() async {
    final ReminderRingtoneChoice? choice = await showReminderRingtonePicker(
      context: context,
      selected: _ringtone,
    );
    if (choice == null || !mounted) {
      return;
    }
    final SettingsRepository settings = await ref.read(
      settingsRepositoryProvider.future,
    );
    await settings.setReminderRingtone(choice.uri);
    if (mounted) {
      setState(() => _ringtone = choice.uri);
    }
  }

  Future<void> _restoreNow() async {
    setState(() => _busy = true);
    ref.invalidate(reminderMaintenanceProvider);
    try {
      await ref.read(reminderMaintenanceProvider.future);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Reminder alarms are up to date.')),
          );
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Could not restore reminders.')),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final bool supported = _service.isSupported;
    final bool android = defaultTargetPlatform == TargetPlatform.android;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.huge,
              ),
              children: <Widget>[
                if (!supported)
                  Card(
                    color: colors.surfaceLow,
                    child: const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.info_outline_rounded),
                          SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Reminder notifications run on Android and iOS. '
                              'Reminders are still saved and shown in the app '
                              'on this platform.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                _Section(
                  title: 'Reminders',
                  children: <Widget>[
                    SwitchListTile(
                      value: _master,
                      onChanged: _busy || !supported ? null : _toggleMaster,
                      secondary: Icon(
                        Icons.notifications_active_rounded,
                        color: colors.primary,
                      ),
                      title: const Text('Allow reminder notifications'),
                      subtitle: const Text(
                        'Local alerts only. No marketing or push messages.',
                      ),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: _permissionGranted
                          ? Icons.check_circle_outline_rounded
                          : Icons.error_outline_rounded,
                      title: 'System permission',
                      subtitle: _permissionGranted
                          ? 'Notifications are allowed for MyNotes'
                          : 'Blocked or not requested yet',
                      color: _permissionGranted
                          ? colors.success
                          : colors.warning,
                      onTap: null,
                      trailing: _permissionGranted
                          ? Text(
                              'Allowed',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: colors.success),
                            )
                          : TextButton(
                              onPressed: _busy || !supported
                                  ? null
                                  : _requestPermission,
                              child: const Text('Allow'),
                            ),
                    ),
                    IconTile(
                      icon: Icons.open_in_new_rounded,
                      title: 'System notification settings',
                      subtitle: 'Sounds, channels, and do not disturb',
                      onTap: supported ? _openSystemSettings : null,
                    ),
                  ],
                ),
                if (supported)
                  _Section(
                    title: 'Timing',
                    children: <Widget>[
                      if (android)
                        IconTile(
                          icon: Icons.alarm_rounded,
                          title: 'Exact alarms',
                          subtitle: _exactAllowed
                              ? 'Reminders can fire at the exact minute'
                              : 'Android may delay reminders by a few minutes',
                          color: _exactAllowed
                              ? colors.success
                              : colors.warning,
                          onTap: _exactAllowed ? null : _requestExact,
                          trailing: _exactAllowed
                              ? Text(
                                  'Allowed',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: colors.success),
                                )
                              : TextButton(
                                  onPressed: _busy ? null : _requestExact,
                                  child: const Text('Allow'),
                                ),
                        ),
                      IconTile(
                        icon: Icons.restore_rounded,
                        title: 'Restore reminders now',
                        subtitle:
                            'Reschedule alarms after a reboot or timezone change',
                        onTap: _busy ? null : _restoreNow,
                      ),
                    ],
                  ),
                _Section(
                  title: 'Defaults',
                  children: <Widget>[
                    ListTile(
                      leading: Icon(
                        Icons.snooze_rounded,
                        color: colors.primary,
                      ),
                      title: const Text('Default snooze'),
                      subtitle: const Text(
                        'Used by the notification Snooze action',
                      ),
                      trailing: DropdownButton<int>(
                        value: _snooze,
                        underline: const SizedBox.shrink(),
                        items: const <DropdownMenuItem<int>>[
                          DropdownMenuItem<int>(
                            value: 10,
                            child: Text('10 min'),
                          ),
                          DropdownMenuItem<int>(
                            value: 30,
                            child: Text('30 min'),
                          ),
                          DropdownMenuItem<int>(
                            value: 60,
                            child: Text('60 min'),
                          ),
                        ],
                        onChanged: (int? value) {
                          if (value != null) {
                            _setSnooze(value);
                          }
                        },
                      ),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.music_note_rounded,
                      title: 'Default ringtone',
                      subtitle: reminderRingtoneLabel(_ringtone),
                      onTap: _pickRingtone,
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.notification_add_outlined,
                      title: 'Send a test notification',
                      subtitle: 'Arrives in about 5 seconds',
                      onTap: supported && _permissionGranted
                          ? () async {
                              final ScaffoldMessengerState messenger =
                                  ScaffoldMessenger.of(context);
                              await _service.showTestNotification();
                              if (mounted) {
                                messenger
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Test notification scheduled.',
                                      ),
                                    ),
                                  );
                              }
                            }
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Reminders are stored on this device. Notification actions '
                  'open the note or snooze it without sending any data '
                  'anywhere.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textTertiary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Text(
              title.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.textTertiary,
                letterSpacing: 1,
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(children: children),
            ),
          ),
        ],
      ),
    );
  }
}
