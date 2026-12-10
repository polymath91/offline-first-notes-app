import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/database/daos/categories_dao.dart';
import '../core/database/daos/notes_dao.dart';
import '../core/database/daos/recent_items_dao.dart';
import '../core/database/daos/reminders_dao.dart';
import '../core/database/daos/settings_dao.dart';
import '../core/database/daos/tags_dao.dart';
import '../core/database/daos/widgets_dao.dart';
import '../core/settings/editor_draft_repository.dart';
import '../core/settings/search_history_repository.dart';
import '../core/settings/settings_repository.dart';
import '../core/security/lock_repository.dart';
import '../core/storage/app_paths.dart';
import '../core/storage/error_log.dart';
import '../features/backup/backup_service.dart';
import '../features/reminders/reminder_notification_service.dart';
import '../features/reminders/reminder_repository.dart';
import '../features/sync/sync_repository.dart';
import '../features/widgets/widget_refresh_service.dart';
import '../features/widgets/widget_repository.dart';

/// Everything the app needs before the first screen can render.
class AppBootstrap {
  AppBootstrap({
    required this.database,
    required this.paths,
    required this.settings,
    required this.notes,
    required this.categories,
    required this.tags,
    required this.recentItems,
    required this.reminders,
    required this.widgets,
    required this.searchHistory,
    required this.drafts,
    required this.locks,
    required this.backups,
    required this.sync,
    required this.onboardingComplete,
  });

  final AppDatabase database;
  final AppPaths paths;
  final SettingsRepository settings;
  final NotesDao notes;
  final CategoriesDao categories;
  final TagsDao tags;
  final RecentItemsDao recentItems;
  final RemindersDao reminders;
  final WidgetRepository widgets;
  final SearchHistoryRepository searchHistory;
  final EditorDraftRepository drafts;
  final LockRepository locks;
  final BackupService backups;
  final SyncRepository sync;
  final bool onboardingComplete;

  Future<void> dispose() => database.close();
}

/// Opens storage, the database, and the local error log.
Future<AppBootstrap> createBootstrap() async {
  AppDatabase.configurePlatformFactory();
  final AppPaths paths = await AppPaths.fromDocuments();
  await paths.ensureLayout();
  ErrorLog.instance.configure(paths.logs);

  final AppDatabase database = await AppDatabase.open(
    path: paths.databaseFile.path,
  );
  final SettingsRepository settings = SettingsRepository(
    SettingsDao(database.db),
  );
  final NotesDao notes = NotesDao(
    database.db,
    fts5Enabled: database.fts5Enabled,
  );
  await notes.purgeExpiredTrash();

  final CategoriesDao categories = CategoriesDao(database.db);
  final WidgetRepository widgets = WidgetRepository(
    WidgetsDao(database.db),
    notes,
    categories,
    paths,
  );
  await widgets.seedStyles();
  WidgetRefreshService.instance.configure(widgets);

  final RemindersDao reminders = RemindersDao(database.db);
  // Restore alarms after a reboot, app update, or timezone change. The plugin
  // persists its own schedule, but the database is the source of truth after
  // edits made on another device or while notifications were disabled.
  final ReminderNotificationService notifications =
      ReminderNotificationService.instance;
  notifications.masterEnabled = await settings.notificationsEnabled();
  await notifications.initialize();
  await ReminderRepository(reminders, notifications).syncAll();

  return AppBootstrap(
    database: database,
    paths: paths,
    settings: settings,
    notes: notes,
    categories: categories,
    tags: TagsDao(database.db),
    recentItems: RecentItemsDao(database.db),
    reminders: reminders,
    widgets: widgets,
    searchHistory: SearchHistoryRepository(SettingsDao(database.db)),
    drafts: EditorDraftRepository(SettingsDao(database.db)),
    locks: LockRepository(database.db),
    backups: BackupService(database.db, paths),
    sync: SyncRepository(database.db),
    onboardingComplete: await settings.onboardingComplete(),
  );
}

final FutureProvider<AppBootstrap> appBootstrapProvider =
    FutureProvider<AppBootstrap>((ref) async {
      final AppBootstrap bootstrap = await createBootstrap();
      ref.onDispose(() {
        unawaited(bootstrap.dispose());
      });
      return bootstrap;
    });

/// Convenience accessors used by screens. Widget tests override
/// [appBootstrapProvider] or the individual feature providers.
final FutureProvider<AppDatabase> databaseProvider =
    FutureProvider<AppDatabase>((ref) async {
      return (await ref.watch(appBootstrapProvider.future)).database;
    });

final FutureProvider<SettingsRepository> settingsRepositoryProvider =
    FutureProvider<SettingsRepository>((ref) async {
      return (await ref.watch(appBootstrapProvider.future)).settings;
    });

final FutureProvider<SettingsDao> settingsDaoProvider =
    FutureProvider<SettingsDao>((ref) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return SettingsDao(bootstrap.database.db);
    });

final FutureProvider<NotesDao> notesDaoProvider = FutureProvider<NotesDao>((
  ref,
) async {
  return (await ref.watch(appBootstrapProvider.future)).notes;
});

final FutureProvider<CategoriesDao> categoriesDaoProvider =
    FutureProvider<CategoriesDao>((ref) async {
      return (await ref.watch(appBootstrapProvider.future)).categories;
    });

final FutureProvider<TagsDao> tagsDaoProvider = FutureProvider<TagsDao>((
  ref,
) async {
  return (await ref.watch(appBootstrapProvider.future)).tags;
});

final FutureProvider<SearchHistoryRepository> searchHistoryRepositoryProvider =
    FutureProvider<SearchHistoryRepository>((ref) async {
      return (await ref.watch(appBootstrapProvider.future)).searchHistory;
    });

final FutureProvider<EditorDraftRepository> editorDraftRepositoryProvider =
    FutureProvider<EditorDraftRepository>((ref) async {
      return (await ref.watch(appBootstrapProvider.future)).drafts;
    });
