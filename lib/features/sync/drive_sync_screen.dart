import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/loading_state.dart';
import '../backup/backup_models.dart';
import '../backup/backup_screens.dart';
import '../backup/backup_service.dart';
import 'drive_sync_service.dart';
import 'google_drive_service.dart';
import 'sync_providers.dart';

/// S-49 Google Drive backup and sync.
class DriveSyncScreen extends ConsumerStatefulWidget {
  const DriveSyncScreen({super.key});

  @override
  ConsumerState<DriveSyncScreen> createState() => _DriveSyncScreenState();
}

class _DriveSyncScreenState extends ConsumerState<DriveSyncScreen> {
  bool _busy = false;
  double _progress = 0;
  String _label = '';
  String? _error;

  Future<void> _connect() async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _progress = 0;
      _label = 'Opening Google sign-in';
    });
    try {
      final DriveSyncService service = await ref.read(
        driveSyncServiceProvider.future,
      );
      await service.connect();
      ref.invalidate(driveStatusProvider);
      ref.invalidate(remoteBackupsProvider);
    } catch (error) {
      if (mounted) {
        setState(() => _error = '$error');
        await _showSetupHelp(error);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _showSetupHelp(Object error) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AppDialog(
        title: 'Google Drive could not connect',
        icon: Icons.cloud_off_outlined,
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
        child: Text(
          '$error\n\n'
          'This build uses Google Sign-In with the drive.appdata scope. Add your '
          'OAuth client IDs with --dart-define=GOOGLE_SERVER_CLIENT_ID=… '
          '(Android) or GOOGLE_SIGN_IN_CLIENT_ID=… (iOS/desktop), or include '
          'google-services.json for Android. Local backups and every other '
          'feature keep working without Drive.',
          style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
            color: dialogContext.colors.textSecondary,
            height: 1.5,
          ),
        ),
      ),
    );
  }

  Future<void> _syncNow() async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _progress = 0;
      _label = 'Starting sync';
      _error = null;
    });
    try {
      final DriveSyncService service = await ref.read(
        driveSyncServiceProvider.future,
      );
      final DriveBackup backup = await service.uploadNow(
        kind: BackupKind.manual,
        onProgress: (double value, String label) {
          if (mounted) {
            setState(() {
              _progress = value;
              _label = label;
            });
          }
        },
      );
      ref.invalidate(driveStatusProvider);
      ref.invalidate(remoteBackupsProvider);
      if (mounted) {
        _snack('Uploaded ${backup.name}');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = '$error');
        _snack('Sync failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _disconnect() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AppDialog(
        title: 'Disconnect Google Drive?',
        icon: Icons.logout_rounded,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Disconnect'),
          ),
        ],
        child: const Text(
          'Remote snapshots stay in Google Drive. Local notes, backups, and locks are untouched.',
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final DriveSyncService service = await ref.read(
      driveSyncServiceProvider.future,
    );
    await service.disconnect();
    ref.invalidate(driveStatusProvider);
    ref.invalidate(remoteBackupsProvider);
  }

  Future<void> _restore(DriveBackup backup) async {
    setState(() {
      _busy = true;
      _progress = 0.02;
      _label = 'Downloading backup';
    });
    try {
      final DriveSyncService service = await ref.read(
        driveSyncServiceProvider.future,
      );
      final BackupPreview preview = await service.previewRemote(backup);
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _progress = 0;
      });
      final bool confirmed = await confirmRestore(context, preview);
      if (!confirmed || !mounted) {
        return;
      }
      setState(() {
        _busy = true;
        _progress = 0.05;
        _label = 'Restoring from Google Drive';
      });
      final RestoreResult result = await service.restoreRemote(
        backup,
        onProgress: (double value, String label) {
          if (mounted) {
            setState(() {
              _progress = value;
              _label = label;
            });
          }
        },
      );
      refreshAfterRestore(ref);
      if (!mounted) {
        return;
      }
      _snack('Restored ${result.summary}');
      context.go('/home');
    } catch (error) {
      if (mounted) {
        setState(() => _error = '$error');
        _snack('Restore failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _showRemoteBackups() {
    showAppSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return Consumer(
          builder: (BuildContext context, WidgetRef sheetRef, Widget? child) {
            final AsyncValue<List<DriveBackup>> backups = sheetRef.watch(
              remoteBackupsProvider,
            );
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      'Google Drive backups',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  backups.when(
                    loading: () =>
                        const SizedBox(height: 180, child: LoadingState()),
                    error: (Object error, StackTrace stack) => SizedBox(
                      height: 200,
                      child: ErrorState(
                        message: 'Drive backups could not be listed.',
                        onRetry: () =>
                            sheetRef.invalidate(remoteBackupsProvider),
                      ),
                    ),
                    data: (List<DriveBackup> list) {
                      if (list.isEmpty) {
                        return const EmptyState(
                          icon: Icons.cloud_off_outlined,
                          title: 'No Drive backups yet',
                          message:
                              'Tap Sync now to upload this library to the hidden app data folder.',
                          compact: true,
                        );
                      }
                      return ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 420),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: list.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: context.colors.outlineVariant,
                          ),
                          itemBuilder: (BuildContext context, int index) {
                            final DriveBackup backup = list[index];
                            return ListTile(
                              leading: const Icon(Icons.cloud_done_outlined),
                              title: Text(
                                DateFormat.yMMMd().add_jm().format(
                                  backup.modifiedAt.toLocal(),
                                ),
                              ),
                              subtitle: Text(
                                '${backup.name} · ${backup.formattedSize}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: TextButton(
                                onPressed: () {
                                  Navigator.of(sheetContext).pop();
                                  _restore(backup);
                                },
                                child: const Text('Restore'),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AsyncValue<DriveSyncStatus> statusAsync = ref.watch(
      driveStatusProvider,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Google Drive sync')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              statusAsync.when(
                loading: () => const SizedBox(
                  height: 220,
                  child: LoadingState(message: 'Checking Google Drive…'),
                ),
                error: (Object error, StackTrace stack) => ErrorState(
                  message: 'Google Drive status could not be loaded.',
                  onRetry: () => ref.invalidate(driveStatusProvider),
                ),
                data: (DriveSyncStatus status) {
                  if (!status.signedIn) {
                    return _ConnectCard(
                      busy: _busy,
                      error: _error,
                      onConnect: _connect,
                    );
                  }
                  return _ConnectedCard(
                    status: status,
                    busy: _busy,
                    progress: _progress,
                    label: _label,
                    error: _error,
                    onSync: _syncNow,
                    onBackups: _showRemoteBackups,
                    onDisconnect: _disconnect,
                    onRefresh: () => ref.invalidate(driveStatusProvider),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              if (statusAsync.valueOrNull?.signedIn ?? false) ...<Widget>[
                Card(
                  child: Column(
                    children: <Widget>[
                      SwitchListTile(
                        secondary: const Icon(Icons.sync_rounded),
                        title: const Text('Auto-sync'),
                        subtitle: const Text(
                          'Upload after changes when the app opens or resumes',
                        ),
                        value: statusAsync.valueOrNull!.autoSync,
                        onChanged: _busy
                            ? null
                            : (bool value) async {
                                final bootstrap = await ref.read(
                                  appBootstrapProvider.future,
                                );
                                await bootstrap.settings.setAutoSyncEnabled(
                                  value,
                                );
                                ref.invalidate(driveStatusProvider);
                              },
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      SwitchListTile(
                        secondary: const Icon(Icons.wifi_rounded),
                        title: const Text('Wi-Fi only'),
                        subtitle: const Text(
                          'Skip automatic uploads on mobile data',
                        ),
                        value: statusAsync.valueOrNull!.wifiOnly,
                        onChanged: _busy
                            ? null
                            : (bool value) async {
                                final bootstrap = await ref.read(
                                  appBootstrapProvider.future,
                                );
                                await bootstrap.settings.setWifiOnlySync(value);
                                ref.invalidate(driveStatusProvider);
                              },
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      SwitchListTile(
                        secondary: const Icon(Icons.lock_outline_rounded),
                        title: const Text('Include locked note content'),
                        subtitle: const Text(
                          'When off, locked notes upload title and lock metadata only',
                        ),
                        value: statusAsync.valueOrNull!.syncLockedNotes,
                        onChanged: _busy
                            ? null
                            : (bool value) async {
                                final bootstrap = await ref.read(
                                  appBootstrapProvider.future,
                                );
                                await bootstrap.settings.setSyncLockedNotes(
                                  value,
                                );
                                ref.invalidate(driveStatusProvider);
                              },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              IconTile(
                icon: Icons.folder_open_rounded,
                title: 'Local backups',
                subtitle: 'Manage archives stored on this device',
                onTap: () => context.push('/settings/backup/list'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Snapshots are stored in Drive’s hidden app data folder. '
                'Restoring always creates a local “Before restore” backup first, '
                'so a newer device copy never silently overwrites your work.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectCard extends StatelessWidget {
  const _ConnectCard({
    required this.busy,
    required this.error,
    required this.onConnect,
  });

  final bool busy;
  final String? error;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.accentTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.cloud_outlined,
                    color: colors.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Keep a copy in your Google account',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'MyNotes writes snapshots to the hidden app data folder, so your '
              'notes are not visible in the main Drive file list. Google Drive '
              'access is optional and can be disconnected at any time.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
                height: 1.5,
              ),
            ),
            if (error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                error!,
                style: TextStyle(color: colors.danger, height: 1.45),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: busy ? null : onConnect,
              icon: busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.login_rounded, size: 18),
              label: Text(busy ? 'Connecting…' : 'Connect Google Drive'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectedCard extends StatelessWidget {
  const _ConnectedCard({
    required this.status,
    required this.busy,
    required this.progress,
    required this.label,
    required this.error,
    required this.onSync,
    required this.onBackups,
    required this.onDisconnect,
    required this.onRefresh,
  });

  final DriveSyncStatus status;
  final bool busy;
  final double progress;
  final String label;
  final String? error;
  final VoidCallback onSync;
  final VoidCallback onBackups;
  final VoidCallback onDisconnect;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final GoogleDriveAccount? account = status.account;
    final DateTime? last = status.lastSyncAt?.toLocal();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 22,
                  backgroundColor: colors.accentTint,
                  child: Icon(Icons.cloud_done_outlined, color: colors.primary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        account?.displayName ?? 'Google Drive',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        account?.email ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: busy ? null : onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                _Fact(
                  icon: Icons.schedule_rounded,
                  value: last == null
                      ? 'Not synced yet'
                      : DateFormat.yMMMd().add_jm().format(last),
                  label: 'Last sync',
                ),
                _Fact(
                  icon: Icons.trending_up_rounded,
                  value: '${status.pendingChanges}',
                  label: 'Local changes',
                ),
                _Fact(
                  icon: Icons.cloud_queue_rounded,
                  value: '${status.remoteCount}',
                  label: 'Drive backups',
                ),
              ],
            ),
            if (busy) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: progress <= 0 ? null : progress),
            ],
            if (error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                error!,
                style: TextStyle(color: colors.danger, height: 1.45),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: busy ? null : onSync,
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: const Text('Sync now'),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : onBackups,
                  icon: const Icon(Icons.cloud_download_outlined, size: 18),
                  label: const Text('Restore from Drive'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : onDisconnect,
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  label: const Text('Disconnect'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: colors.primary),
          const SizedBox(width: 6),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.textTertiary,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
