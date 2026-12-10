import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_sheet.dart';
import 'reminder_ringtone.dart';

/// Result of the ringtone sheet. A null [uri] means the system default.
@immutable
class ReminderRingtoneChoice {
  const ReminderRingtoneChoice(this.uri);

  const ReminderRingtoneChoice.defaultSound() : uri = null;
  const ReminderRingtoneChoice.silent() : uri = kSilentReminderRingtone;

  final String? uri;
}

Future<ReminderRingtoneChoice?> showReminderRingtonePicker({
  required BuildContext context,
  String? selected,
}) {
  return showAppSheet<ReminderRingtoneChoice>(
    context: context,
    builder: (BuildContext sheetContext) {
      return _RingtoneSheet(selected: selected);
    },
  );
}

class _RingtoneSheet extends ConsumerStatefulWidget {
  const _RingtoneSheet({this.selected});

  final String? selected;

  @override
  ConsumerState<_RingtoneSheet> createState() => _RingtoneSheetState();
}

class _RingtoneSheetState extends ConsumerState<_RingtoneSheet> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  String? _customPath;
  String? _previewing;
  bool _copying = false;

  @override
  void initState() {
    super.initState();
    if (isCustomReminderRingtone(widget.selected)) {
      _customPath = widget.selected;
    }
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() => _previewing = null);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_completeSub?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _preview(String path) async {
    try {
      if (_previewing == path) {
        await _player.stop();
        if (mounted) {
          setState(() => _previewing = null);
        }
        return;
      }
      await _player.stop();
      await _player.play(DeviceFileSource(path));
      if (mounted) {
        setState(() => _previewing = path);
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This audio file could not be played.')),
        );
      }
    }
  }

  Future<void> _chooseFile() async {
    setState(() => _copying = true);
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        type: FileType.audio,
      );
      final String? sourcePath = picked?.path;
      if (sourcePath == null || !mounted) {
        return;
      }
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final Directory directory = bootstrap.paths.ringtones;
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      final String extension = p.extension(sourcePath);
      final String fileName =
          'ringtone_${const Uuid().v4()}${extension.isEmpty ? '.mp3' : extension}';
      final File destination = File(p.join(directory.path, fileName));
      await File(sourcePath).copy(destination.path);
      if (!mounted) {
        return;
      }
      setState(() => _customPath = destination.path);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add this ringtone: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _copying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final String? custom = _customPath;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              'Reminder sound',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _RingtoneRow(
            icon: Icons.notifications_none_rounded,
            title: 'System default',
            subtitle: 'Use your device notification sound',
            selected: widget.selected == null || widget.selected!.isEmpty,
            onTap: () => Navigator.of(
              context,
            ).pop(const ReminderRingtoneChoice.defaultSound()),
          ),
          _RingtoneRow(
            icon: Icons.notifications_active_outlined,
            title: 'System notification',
            subtitle: 'Use the device notification sound',
            selected: widget.selected == kSystemNotificationRingtone,
            onTap: () => Navigator.of(
              context,
            ).pop(const ReminderRingtoneChoice(kSystemNotificationRingtone)),
          ),
          _RingtoneRow(
            icon: Icons.alarm_rounded,
            title: 'System alarm',
            subtitle: 'Use the device alarm sound',
            selected: widget.selected == kSystemAlarmRingtone,
            onTap: () => Navigator.of(
              context,
            ).pop(const ReminderRingtoneChoice(kSystemAlarmRingtone)),
          ),
          _RingtoneRow(
            icon: Icons.phone_in_talk_outlined,
            title: 'System ringtone',
            subtitle: 'Use the device ringtone',
            selected: widget.selected == kSystemRingtone,
            onTap: () => Navigator.of(
              context,
            ).pop(const ReminderRingtoneChoice(kSystemRingtone)),
          ),
          _RingtoneRow(
            icon: Icons.volume_off_rounded,
            title: 'Silent',
            subtitle: 'No sound or vibration',
            selected: isSilentReminderRingtone(widget.selected),
            onTap: () => Navigator.of(
              context,
            ).pop(const ReminderRingtoneChoice.silent()),
          ),
          if (custom != null)
            _RingtoneRow(
              icon: Icons.music_note_rounded,
              title: reminderRingtoneLabel(custom),
              subtitle: 'Custom audio file',
              selected: widget.selected == custom,
              trailing: IconButton(
                tooltip: _previewing == custom ? 'Stop preview' : 'Preview',
                onPressed: () => _preview(custom),
                icon: Icon(
                  _previewing == custom
                      ? Icons.stop_circle_rounded
                      : Icons.play_circle_outline_rounded,
                  color: colors.primary,
                ),
              ),
              onTap: () =>
                  Navigator.of(context).pop(ReminderRingtoneChoice(custom)),
            ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: colors.outlineVariant),
          ListTile(
            leading: _copying
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.library_music_outlined),
            title: const Text('Choose an audio file'),
            subtitle: const Text('MP3, M4A, WAV, or OGG from this device'),
            enabled: !_copying,
            onTap: _chooseFile,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingtoneRow extends StatelessWidget {
  const _RingtoneRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return ListTile(
      leading: Icon(icon, color: selected ? colors.primary : null),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing:
          trailing ??
          (selected
              ? Icon(Icons.check_circle_rounded, color: colors.primary)
              : null),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
