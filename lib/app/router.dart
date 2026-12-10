import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/database/models.dart';
import '../features/achievements/achievements_screen.dart';
import '../features/achievements/referral_screen.dart';
import '../features/backup/backup_screens.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/categories/categories_screen.dart';
import '../features/help/browser_screen.dart';
import '../features/help/help_screens.dart';
import '../features/help/report_issue_screen.dart';
import '../features/home/home_screen.dart';
import '../features/import/import_screen.dart';
import '../features/locks/app_lock_screen.dart';
import '../features/locks/locks_screen.dart';
import '../features/notes/note_editor_screen.dart';
import '../features/notes/note_link_screen.dart';
import '../features/notes/note_reader_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/welcome_guide_screen.dart';
import '../features/reminders/notification_settings_screen.dart';
import '../features/reminders/reminders_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/about_screen.dart';
import '../features/settings/language_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/theme_gallery_screen.dart';
import '../features/sync/drive_sync_screen.dart';
import '../features/tags/tags_screen.dart';
import '../features/widgets/widget_picker_screen.dart';

/// Route table for Phases 1–5.
///
/// Every route is wrapped in [AppLockGate], which keeps the app lock above the
/// current page while preserving the router's Navigator and Overlay.
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    ShellRoute(
      builder: (BuildContext context, GoRouterState state, Widget child) {
        return AppLockGate(child: child);
      },
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          name: 'splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/welcome',
          name: 'welcome',
          builder: (context, state) => const WelcomeGuideScreen(),
        ),
        GoRoute(
          path: '/home',
          name: 'home',
          builder: (context, state) =>
              HomeScreen(initialCapture: state.uri.queryParameters['capture']),
        ),
        GoRoute(
          path: '/search',
          name: 'search',
          builder: (context, state) =>
              SearchScreen(initialQuery: state.uri.queryParameters['q'] ?? ''),
        ),
        GoRoute(
          path: '/categories',
          name: 'categories',
          builder: (context, state) => const CategoriesScreen(),
        ),
        GoRoute(
          path: '/tags',
          name: 'tags',
          builder: (context, state) => const TagsScreen(),
        ),
        GoRoute(
          path: '/reminders',
          name: 'reminders',
          builder: (context, state) => const RemindersScreen(),
        ),
        GoRoute(
          path: '/calendar',
          name: 'calendar',
          builder: (context, state) => CalendarScreen(
            initialDate: DateTime.tryParse(
              state.uri.queryParameters['date'] ?? '',
            ),
          ),
        ),
        GoRoute(
          path: '/editor/new',
          name: 'newNote',
          builder: (context, state) {
            final String? type = state.uri.queryParameters['type'];
            final bool useDraft = state.uri.queryParameters['draft'] == '1';
            final int? createdAtMillis = int.tryParse(
              state.uri.queryParameters['createdAt'] ?? '',
            );
            return NoteEditorScreen(
              initialType: NoteType.fromStorage(type),
              useDraft: useDraft,
              initialCreatedAt: createdAtMillis == null
                  ? null
                  : DateTime.fromMillisecondsSinceEpoch(createdAtMillis),
            );
          },
        ),
        GoRoute(
          path: '/note/:id/edit',
          name: 'editNote',
          builder: (context, state) {
            final int? id = int.tryParse(state.pathParameters['id'] ?? '');
            if (id == null) {
              return const HomeScreen();
            }
            return NoteEditorScreen(noteId: id);
          },
        ),
        GoRoute(
          path: '/note/:id',
          name: 'note',
          builder: (context, state) {
            final int? id = int.tryParse(state.pathParameters['id'] ?? '');
            if (id == null) {
              return const HomeScreen();
            }
            return NoteReaderScreen(noteId: id);
          },
        ),
        GoRoute(
          path: '/by-uuid/:uuid',
          name: 'noteByUuid',
          builder: (context, state) {
            return NoteLinkScreen(uuid: state.pathParameters['uuid'] ?? '');
          },
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsScreen(),
          routes: <RouteBase>[
            GoRoute(
              path: 'about',
              name: 'about',
              builder: (context, state) => const AboutScreen(),
            ),
            GoRoute(
              path: 'language',
              name: 'language',
              builder: (context, state) => const LanguageScreen(),
            ),
            GoRoute(
              path: 'achievements',
              name: 'achievements',
              builder: (context, state) => const AchievementsScreen(),
              routes: <RouteBase>[
                GoRoute(
                  path: 'share',
                  name: 'referral',
                  builder: (context, state) => const ReferralScreen(),
                ),
              ],
            ),
            GoRoute(
              path: 'help',
              name: 'help',
              builder: (context, state) => const HelpCenterScreen(),
              routes: <RouteBase>[
                GoRoute(
                  path: 'faq',
                  name: 'faq',
                  builder: (context, state) => FaqScreen(
                    initialQuestionId: state.uri.queryParameters['focus'],
                  ),
                ),
                GoRoute(
                  path: 'report',
                  name: 'reportIssue',
                  builder: (context, state) => ReportIssueScreen(
                    initialCategory: state.uri.queryParameters['category'],
                  ),
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'notes',
                      name: 'reportNotes',
                      builder: (context, state) {
                        final Object? extra = state.extra;
                        final List<NoteSummary> selected =
                            extra is List<NoteSummary>
                            ? extra
                            : const <NoteSummary>[];
                        return ReportNotePickerScreen(
                          initialSelection: selected,
                        );
                      },
                    ),
                  ],
                ),
                GoRoute(
                  path: 'follow',
                  name: 'followUs',
                  builder: (context, state) => const FollowUsScreen(),
                ),
                GoRoute(
                  path: 'translate',
                  name: 'translate',
                  builder: (context, state) => const TranslateScreen(),
                ),
                GoRoute(
                  path: 'browser',
                  name: 'browser',
                  builder: (context, state) => BrowserScreen(
                    initialUrl: state.uri.queryParameters['url'] ?? '',
                  ),
                ),
              ],
            ),
            GoRoute(
              path: 'gallery',
              name: 'themeGallery',
              builder: (context, state) => const ThemeGalleryScreen(),
            ),
            GoRoute(
              path: 'notifications',
              name: 'notificationSettings',
              builder: (context, state) => const NotificationSettingsScreen(),
            ),
            GoRoute(
              path: 'widgets',
              name: 'widgets',
              builder: (context, state) => const WidgetPickerScreen(),
            ),
            GoRoute(
              path: 'locks',
              name: 'locks',
              builder: (context, state) => const LocksScreen(),
            ),
            GoRoute(
              path: 'backup',
              name: 'backup',
              builder: (context, state) => const BackupAndRestoreScreen(),
              routes: <RouteBase>[
                GoRoute(
                  path: 'list',
                  name: 'backupList',
                  builder: (context, state) => const BackupListScreen(),
                ),
                GoRoute(
                  path: 'detail/:id',
                  name: 'backupDetail',
                  builder: (context, state) {
                    final int id =
                        int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                    return BackupDetailScreen(backupId: id);
                  },
                ),
              ],
            ),
            GoRoute(
              path: 'import',
              name: 'import',
              builder: (context, state) => const ImportScreen(),
            ),
            GoRoute(
              path: 'sync',
              name: 'driveSync',
              builder: (context, state) => const DriveSyncScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
