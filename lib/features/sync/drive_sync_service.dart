import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:path/path.dart' as p;

import '../../core/settings/settings_repository.dart';
import '../../core/storage/app_paths.dart';
import '../backup/backup_models.dart';
import '../backup/backup_service.dart';
import 'google_drive_service.dart';
import 'sync_repository.dart';

class DriveSyncStatus {
  const DriveSyncStatus({
    required this.account,
    required this.lastSyncAt,
    required this.pendingChanges,
    required this.remoteCount,
    required this.autoSync,
    required this.wifiOnly,
    required this.syncLockedNotes,
  });

  final GoogleDriveAccount? account;
  final DateTime? lastSyncAt;
  final int pendingChanges;
  final int remoteCount;
  final bool autoSync;
  final bool wifiOnly;
  final bool syncLockedNotes;

  bool get signedIn => account != null;
}

/// Wires the Drive client to the local backup format, the sync metadata tables,
/// and the user's sync preferences. The newest five snapshots are retained in
/// the hidden app-data folder; restores always make a local pre-restore copy.
class DriveSyncService {
  DriveSyncService({
    required this.backups,
    required this.sync,
    required this.settings,
    required this.paths,
    GoogleDriveService? drive,
  }) : drive = drive ?? GoogleDriveService();

  final BackupService backups;
  final SyncRepository sync;
  final SettingsRepository settings;
  final AppPaths paths;
  final GoogleDriveService drive;

  Future<DriveSyncStatus> loadStatus({bool listRemote = true}) async {
    final GoogleDriveAccount? account = await drive.currentAccount();
    if (account != null) {
      final SyncAccount? existing = await sync.account();
      if (existing == null || existing.email != account.email) {
        await sync.saveAccount(
          email: account.email,
          displayName: account.displayName,
        );
      }
    }
    final SyncAccount? stored = await sync.account();
    int remoteCount = 0;
    if (listRemote && account != null) {
      try {
        remoteCount = (await drive.listBackups()).length;
      } on Object {
        remoteCount = 0;
      }
    }
    return DriveSyncStatus(
      account: account,
      lastSyncAt: stored?.lastSyncAt,
      pendingChanges: await sync.pendingChangeCount(),
      remoteCount: remoteCount,
      autoSync: await settings.autoSyncEnabled(),
      wifiOnly: await settings.wifiOnlySync(),
      syncLockedNotes: await settings.syncLockedNotes(),
    );
  }

  Future<GoogleDriveAccount> connect() async {
    final GoogleDriveAccount? account = await drive.signIn();
    if (account == null) {
      throw StateError('Google sign-in was cancelled.');
    }
    await sync.saveAccount(
      email: account.email,
      displayName: account.displayName,
    );
    return account;
  }

  Future<void> disconnect() async {
    await drive.signOut();
    await sync.clear();
  }

  Future<List<DriveBackup>> remoteBackups() => drive.listBackups();

  Future<DriveBackup> uploadNow({
    BackupKind kind = BackupKind.auto,
    void Function(double progress, String label)? onProgress,
  }) async {
    final GoogleDriveAccount? account = await drive.currentAccount();
    if (account == null) {
      throw StateError('Connect Google Drive before syncing.');
    }
    await sync.saveAccount(
      email: account.email,
      displayName: account.displayName,
    );
    onProgress?.call(0.02, 'Packing local library');
    final BackupRecord local = await backups.createBackup(
      kind: kind,
      includeLockedNoteContent: await settings.syncLockedNotes(),
      onProgress: (double value, String label) =>
          onProgress?.call(0.05 + value * 0.55, label),
    );
    onProgress?.call(0.65, 'Uploading to Google Drive');
    final DriveBackup remote = await drive.uploadBackup(backups.fileFor(local));
    await sync.updateLastSync();
    await sync.clearQueue();
    onProgress?.call(1, 'Sync complete');
    return remote;
  }

  Future<BackupPreview> previewRemote(DriveBackup backup) async {
    final File file = await _download(backup);
    try {
      return await backups.inspect(file.path);
    } finally {
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<RestoreResult> restoreRemote(
    DriveBackup backup, {
    void Function(double progress, String label)? onProgress,
  }) async {
    onProgress?.call(0.02, 'Downloading backup');
    final File file = await _download(backup);
    try {
      return await backups.restore(
        file.path,
        onProgress: (double value, String label) =>
            onProgress?.call(0.15 + value * 0.85, label),
      );
    } finally {
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<void> deleteRemote(DriveBackup backup) => drive.deleteBackup(backup);

  /// Best-effort background upload used on launch/resume. It never prompts and
  /// silently returns when the user is offline or auto-sync is disabled.
  Future<bool> runAutoSync() async {
    try {
      if (!await settings.autoSyncEnabled()) {
        return false;
      }
      if (await settings.wifiOnlySync()) {
        final List<ConnectivityResult> results = await Connectivity()
            .checkConnectivity();
        if (!results.contains(ConnectivityResult.wifi) &&
            !results.contains(ConnectivityResult.ethernet)) {
          return false;
        }
      }
      final GoogleDriveAccount? account = await drive.currentAccount();
      if (account == null) {
        return false;
      }
      final SyncAccount? stored = await sync.account();
      final int pending = await sync.pendingChangeCount();
      final DateTime? last = stored?.lastSyncAt;
      if (pending == 0 &&
          last != null &&
          DateTime.now().toUtc().difference(last) < const Duration(hours: 12)) {
        return false;
      }
      await uploadNow();
      return true;
    } on Object {
      return false;
    }
  }

  Future<File> _download(DriveBackup backup) {
    final String safe = backup.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final String path = p.join(
      paths.temp.path,
      'drive_${safe.isEmpty ? DateTime.now().millisecondsSinceEpoch : safe}.mynotes',
    );
    return drive.downloadBackup(backup, path);
  }
}
