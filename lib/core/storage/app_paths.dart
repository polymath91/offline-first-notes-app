import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Resolves the on-device storage layout from CLONE_PLAN.md §6.5.
///
/// The database stores relative paths; callers resolve them against [root].
class AppPaths {
  const AppPaths(this.root);

  final Directory root;

  static Future<AppPaths> fromDocuments() async {
    final Directory documents = await getApplicationDocumentsDirectory();
    return AppPaths(documents);
  }

  Directory get attachments => Directory(p.join(root.path, 'attachments'));
  Directory get thumbnails => Directory(p.join(root.path, 'thumbnails'));
  Directory get drawings => Directory(p.join(root.path, 'drawings'));
  Directory get backgrounds => Directory(p.join(root.path, 'backgrounds'));
  Directory get customBackgrounds =>
      Directory(p.join(backgrounds.path, 'custom'));
  Directory get backups => Directory(p.join(root.path, 'backups'));
  Directory get exports => Directory(p.join(root.path, 'exports'));
  Directory get ringtones => Directory(p.join(root.path, 'ringtones'));
  Directory get temp => Directory(p.join(root.path, 'temp'));
  Directory get logs => Directory(p.join(root.path, 'logs'));

  File get databaseFile => File(p.join(root.path, 'mynotes.db'));
  File get logFile => File(p.join(logs.path, 'app.log'));

  Future<void> ensureLayout() async {
    for (final Directory directory in <Directory>[
      attachments,
      thumbnails,
      drawings,
      backgrounds,
      customBackgrounds,
      backups,
      exports,
      ringtones,
      temp,
      logs,
    ]) {
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
    }
  }

  String relativePath(String absolutePath) {
    return p.relative(absolutePath, from: root.path);
  }

  String resolve(String relativePath) {
    return p.join(root.path, relativePath);
  }
}
