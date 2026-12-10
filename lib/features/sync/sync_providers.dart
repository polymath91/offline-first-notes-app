import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../backup/backup_providers.dart';
import 'drive_sync_service.dart';
import 'google_drive_service.dart';
import 'sync_repository.dart';

final Provider<GoogleDriveService> googleDriveServiceProvider =
    Provider<GoogleDriveService>((Ref ref) => GoogleDriveService());

final FutureProvider<SyncRepository> syncRepositoryProvider =
    FutureProvider<SyncRepository>((Ref ref) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return bootstrap.sync;
    });

final FutureProvider<DriveSyncService> driveSyncServiceProvider =
    FutureProvider<DriveSyncService>((Ref ref) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      final backups = await ref.watch(backupServiceProvider.future);
      final sync = await ref.watch(syncRepositoryProvider.future);
      return DriveSyncService(
        backups: backups,
        sync: sync,
        settings: bootstrap.settings,
        paths: bootstrap.paths,
        drive: ref.watch(googleDriveServiceProvider),
      );
    });

final driveStatusProvider = FutureProvider.autoDispose<DriveSyncStatus>((
  Ref ref,
) async {
  final service = await ref.watch(driveSyncServiceProvider.future);
  return service.loadStatus();
});

final remoteBackupsProvider = FutureProvider.autoDispose<List<DriveBackup>>((
  Ref ref,
) async {
  final service = await ref.watch(driveSyncServiceProvider.future);
  return service.remoteBackups();
});
