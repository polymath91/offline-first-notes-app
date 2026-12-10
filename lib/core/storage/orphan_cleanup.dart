import 'dart:io';

import 'package:path/path.dart' as p;

import '../database/app_database.dart';
import 'app_paths.dart';

class OrphanCleanupReport {
  const OrphanCleanupReport({
    required this.filesKept,
    required this.filesRemoved,
    required this.missingFiles,
  });

  final int filesKept;
  final int filesRemoved;
  final int missingFiles;
}

/// Deletes attachment files no longer referenced by the database.
///
/// Runs after restore/import and on the weekly maintenance pass. Only the
/// `attachments/` tree is touched; thumbnails are managed by the LRU cache and
/// drawings/backups are single-source records.
class OrphanCleanupService {
  OrphanCleanupService({required this.database, required this.paths});

  final AppDatabase database;
  final AppPaths paths;

  Future<OrphanCleanupReport> run() async {
    final List<Map<String, Object?>> rows = await database.db.query(
      'attachments',
      columns: <String>['local_path'],
      where: 'local_path IS NOT NULL',
    );
    final Set<String> referenced = rows
        .map((Map<String, Object?> row) => row['local_path'] as String? ?? '')
        .where((String path) => path.isNotEmpty)
        .map((String path) => p.normalize(path))
        .toSet();

    int kept = 0;
    int removed = 0;
    int missing = 0;
    final Set<String> seen = <String>{};

    if (await paths.attachments.exists()) {
      await for (final FileSystemEntity entity in paths.attachments.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) {
          continue;
        }
        final String relative = p.normalize(paths.relativePath(entity.path));
        seen.add(relative);
        if (referenced.contains(relative)) {
          kept++;
        } else {
          try {
            await entity.delete();
            removed++;
          } on FileSystemException {
            // A locked or already-removed file is safe to skip.
          }
        }
      }
    }

    for (final String path in referenced) {
      if (!seen.contains(path) && !File(paths.resolve(path)).existsSync()) {
        missing++;
      }
    }

    return OrphanCleanupReport(
      filesKept: kept,
      filesRemoved: removed,
      missingFiles: missing,
    );
  }
}
