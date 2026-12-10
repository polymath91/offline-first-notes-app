import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_info.dart';
import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/category_dot.dart';
import '../../core/widgets/count_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/search_field.dart';
import '../../features/home/home_providers.dart';
import '../capture/screens/background_screens.dart';
import '../capture/screens/editing_preferences_screen.dart';
import '../capture/screens/file_manager_screen.dart';
import '../capture/screens/template_screens.dart';
import '../help/rate_app.dart';
import '../help/whats_new_sheet.dart';
import 'theme_mode_controller.dart';

/// S-68 Settings hub: theme, organization, security, data, and support.
/// Sections are searchable so any setting can be reached without browsing.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_SettingsEntry> _entries(BuildContext context, AppLocalizations l10n) {
    return <_SettingsEntry>[
      _SettingsEntry(
        icon: Icons.palette_outlined,
        group: l10n.settingsAppearance,
        title: l10n.settingsTheme,
        subtitle: l10n.settingsThemeSubtitle,
        onTap: () => _showThemePicker(context),
      ),
      _SettingsEntry(
        icon: Icons.translate_rounded,
        group: l10n.settingsAppearance,
        title: l10n.settingsLanguage,
        subtitle: l10n.languageSubtitle,
        onTap: () => context.push('/settings/language'),
      ),
      _SettingsEntry(
        icon: Icons.tune_rounded,
        group: l10n.settingsContent,
        title: l10n.settingsEditing,
        subtitle: l10n.settingsEditingSubtitle,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const EditingPreferencesScreen(),
          ),
        ),
      ),
      _SettingsEntry(
        icon: Icons.article_outlined,
        group: l10n.settingsContent,
        title: 'Templates',
        subtitle: '33 built-in layouts plus your own',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const TemplateGalleryScreen(),
          ),
        ),
      ),
      _SettingsEntry(
        icon: Icons.palette_outlined,
        group: l10n.settingsContent,
        title: 'Note backgrounds',
        subtitle: '582 paper slots and personal photo papers',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const BackgroundGalleryScreen(),
          ),
        ),
      ),
      _SettingsEntry(
        icon: Icons.attach_file_rounded,
        group: l10n.settingsContent,
        title: 'Attachments',
        subtitle: 'Photos, audio, drawings, and files',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const FileManagerScreen()),
        ),
      ),
      _SettingsEntry(
        icon: Icons.alarm_rounded,
        group: l10n.settingsContent,
        title: 'Reminders',
        subtitle: 'Upcoming and past note alerts',
        onTap: () => context.push('/reminders'),
      ),
      _SettingsEntry(
        icon: Icons.calendar_month_rounded,
        group: l10n.settingsContent,
        title: 'Calendar',
        subtitle: 'Browse notes by the day they were created',
        onTap: () => context.push('/calendar'),
      ),
      _SettingsEntry(
        icon: Icons.folder_outlined,
        group: l10n.settingsContent,
        title: l10n.settingsCategories,
        onTap: () => _showCollections(context, tags: false),
      ),
      _SettingsEntry(
        icon: Icons.sell_outlined,
        group: l10n.settingsContent,
        title: l10n.settingsTags,
        onTap: () => _showCollections(context, tags: true),
      ),
      _SettingsEntry(
        icon: Icons.shield_outlined,
        group: l10n.settingsSecurity,
        title: l10n.settingsAppLock,
        subtitle: l10n.settingsAppLockSubtitle,
        onTap: () => context.push('/settings/locks'),
      ),
      _SettingsEntry(
        icon: Icons.notifications_active_outlined,
        group: l10n.settingsSecurity,
        title: l10n.settingsNotifications,
        subtitle: 'Reminder alerts, snooze, and ringtone',
        onTap: () => context.push('/settings/notifications'),
      ),
      _SettingsEntry(
        icon: Icons.cloud_upload_outlined,
        group: l10n.settingsData,
        title: l10n.settingsBackup,
        subtitle: l10n.settingsBackupSubtitle,
        onTap: () => context.push('/settings/backup'),
      ),
      _SettingsEntry(
        icon: Icons.upload_file_rounded,
        group: l10n.settingsData,
        title: 'Import notes',
        subtitle: 'DOCX, Markdown, and plain text',
        onTap: () => context.push('/settings/import'),
      ),
      _SettingsEntry(
        icon: Icons.cloud_outlined,
        group: l10n.settingsData,
        title: 'Google Drive sync',
        subtitle: 'Backup snapshots and restore on another device',
        onTap: () => context.push('/settings/sync'),
      ),
      _SettingsEntry(
        icon: Icons.widgets_outlined,
        group: l10n.settingsData,
        title: l10n.settingsWidgets,
        subtitle: l10n.settingsWidgetsSubtitle,
        onTap: () => context.push('/settings/widgets'),
      ),
      _SettingsEntry(
        icon: Icons.help_outline_rounded,
        group: l10n.settingsSupport,
        title: l10n.settingsHelp,
        subtitle: l10n.helpSubtitle,
        onTap: () => context.push('/settings/help'),
      ),
      _SettingsEntry(
        icon: Icons.quiz_outlined,
        group: l10n.settingsSupport,
        title: l10n.settingsFaq,
        subtitle: l10n.faqSubtitle,
        onTap: () => context.push('/settings/help/faq'),
      ),
      _SettingsEntry(
        icon: Icons.workspace_premium_outlined,
        group: l10n.settingsSupport,
        title: l10n.settingsAchievements,
        subtitle: l10n.achievementsSubtitle,
        onTap: () => context.push('/settings/achievements'),
      ),
      _SettingsEntry(
        icon: Icons.bug_report_outlined,
        group: l10n.settingsSupport,
        title: l10n.settingsReportIssue,
        subtitle: l10n.reportSubtitle,
        onTap: () => context.push('/settings/help/report'),
      ),
      _SettingsEntry(
        icon: Icons.public_rounded,
        group: l10n.settingsSupport,
        title: l10n.settingsFollow,
        subtitle: l10n.followSubtitle,
        onTap: () => context.push('/settings/help/follow'),
      ),
      _SettingsEntry(
        icon: Icons.translate_rounded,
        group: l10n.settingsSupport,
        title: l10n.settingsTranslate,
        subtitle: l10n.translateSubtitle,
        onTap: () => context.push('/settings/help/translate'),
      ),
      _SettingsEntry(
        icon: Icons.star_outline_rounded,
        group: l10n.settingsSupport,
        title: l10n.settingsRate,
        subtitle: l10n.rateSubtitle,
        onTap: () => showRateSheet(context),
      ),
      _SettingsEntry(
        icon: Icons.auto_awesome_rounded,
        group: l10n.settingsSupport,
        title: l10n.settingsWhatsNew,
        subtitle: l10n.whatsNewSubtitle,
        onTap: () => showWhatsNewSheet(context, ref),
      ),
      _SettingsEntry(
        icon: Icons.info_outline_rounded,
        group: l10n.settingsSupport,
        title: l10n.settingsAbout,
        onTap: () => context.push('/settings/about'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<_SettingsEntry> entries = _entries(context, l10n);
    final String query = _query.trim().toLowerCase();
    final List<_SettingsEntry> matches = query.isEmpty
        ? const <_SettingsEntry>[]
        : entries
              .where((_SettingsEntry entry) => entry.matches(query))
              .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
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
              _AboutBanner(onTap: () => context.push('/settings/about')),
              const SizedBox(height: AppSpacing.lg),
              SearchField(
                controller: _searchController,
                hintText: l10n.settingsSearchHint,
                onChanged: (String value) {
                  setState(() {
                    _query = value;
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),
              if (query.isNotEmpty)
                _SearchResults(entries: matches)
              else ...<Widget>[
                _SettingsGroup(
                  title: l10n.settingsAppearance,
                  children: <Widget>[
                    _ThemeCard(onEdit: () => _showThemePicker(context)),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: context.colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.translate_rounded,
                      title: l10n.settingsLanguage,
                      subtitle: l10n.languageSubtitle,
                      onTap: () => context.push('/settings/language'),
                    ),
                  ],
                ),
                _SettingsGroup(
                  title: l10n.settingsContent,
                  children: <Widget>[
                    for (final _SettingsEntry entry in entries.where(
                      (_SettingsEntry entry) =>
                          entry.group == l10n.settingsContent,
                    ))
                      IconTile(
                        icon: entry.icon,
                        title: entry.title,
                        subtitle: entry.subtitle,
                        onTap: entry.onTap,
                      ),
                  ],
                ),
                _SettingsGroup(
                  title: l10n.settingsSecurity,
                  children: <Widget>[
                    for (final _SettingsEntry entry in entries.where(
                      (_SettingsEntry entry) =>
                          entry.group == l10n.settingsSecurity,
                    ))
                      IconTile(
                        icon: entry.icon,
                        title: entry.title,
                        subtitle: entry.subtitle,
                        onTap: entry.onTap,
                      ),
                  ],
                ),
                _SettingsGroup(
                  title: l10n.settingsData,
                  children: <Widget>[
                    for (final _SettingsEntry entry in entries.where(
                      (_SettingsEntry entry) =>
                          entry.group == l10n.settingsData,
                    ))
                      IconTile(
                        icon: entry.icon,
                        title: entry.title,
                        subtitle: entry.subtitle,
                        onTap: entry.onTap,
                      ),
                  ],
                ),
                _SettingsGroup(
                  title: l10n.settingsSupport,
                  children: <Widget>[
                    for (final _SettingsEntry entry in entries.where(
                      (_SettingsEntry entry) =>
                          entry.group == l10n.settingsSupport,
                    ))
                      IconTile(
                        icon: entry.icon,
                        title: entry.title,
                        subtitle: entry.subtitle,
                        onTap: entry.onTap,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              Center(
                child: GestureDetector(
                  onLongPress: () => context.push('/settings/gallery'),
                  child: Text(
                    '${l10n.settingsVersion} ${AppInfo.version} (${AppInfo.buildNumber})',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.textHint,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showThemePicker(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    return showAppDialog<void>(
      context: context,
      title: l10n.settingsTheme,
      icon: Icons.palette_outlined,
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonDone),
        ),
      ],
      child: Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? child) {
          final ThemeMode mode =
              ref.watch(themeModeControllerProvider).valueOrNull ??
              ThemeMode.system;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'System follows your device setting. MyNotes never uses wallpaper colors.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  segments: <ButtonSegment<ThemeMode>>[
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      label: Text(l10n.settingsThemeSystem),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      label: Text(l10n.settingsThemeLight),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      label: Text(l10n.settingsThemeDark),
                    ),
                  ],
                  selected: <ThemeMode>{mode},
                  onSelectionChanged: (Set<ThemeMode> value) {
                    ref
                        .read(themeModeControllerProvider.notifier)
                        .setMode(value.first);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showCollections(
    BuildContext context, {
    required bool tags,
  }) async {
    await showAppSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return _CollectionSheet(tags: tags);
      },
    );
  }
}

class _SettingsEntry {
  const _SettingsEntry({
    required this.icon,
    required this.group,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String group;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  bool matches(String query) {
    return title.toLowerCase().contains(query) ||
        group.toLowerCase().contains(query) ||
        (subtitle?.toLowerCase().contains(query) ?? false);
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.entries});

  final List<_SettingsEntry> entries;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    if (entries.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: l10n.settingsNoResultsTitle,
        message: l10n.settingsNoResultsBody,
        compact: true,
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          children: <Widget>[
            for (int i = 0; i < entries.length; i++) ...<Widget>[
              IconTile(
                icon: entries[i].icon,
                title: entries[i].title,
                subtitle: entries[i].subtitle ?? entries[i].group,
                onTap: entries[i].onTap,
              ),
              if (i != entries.length - 1)
                Divider(height: 1, indent: 64, color: colors.outlineVariant),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThemeCard extends ConsumerWidget {
  const _ThemeCard({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final ThemeMode mode =
        ref.watch(themeModeControllerProvider).valueOrNull ?? ThemeMode.system;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.accentTint,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Icon(
                    Icons.palette_outlined,
                    color: colors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.settingsTheme,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.settingsThemeSubtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textTertiary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.settingsTheme,
                  onPressed: onEdit,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                expandedInsets: EdgeInsets.zero,
                showSelectedIcon: false,
                segments: <ButtonSegment<ThemeMode>>[
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    label: Text(l10n.settingsThemeSystem),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    label: Text(l10n.settingsThemeLight),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    label: Text(l10n.settingsThemeDark),
                  ),
                ],
                selected: <ThemeMode>{mode},
                onSelectionChanged: (Set<ThemeMode> value) {
                  ref
                      .read(themeModeControllerProvider.notifier)
                      .setMode(value.first);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutBanner extends StatelessWidget {
  const _AboutBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Material(
      color: colors.accentTint,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: <Widget>[
              const BrandMark(size: 44),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.settingsAllFeaturesTitle,
                      style: Theme.of(
                        context,
                      ).textTheme.titleSmall?.copyWith(color: colors.primary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.settingsAllFeaturesBody,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.primary.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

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
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < children.length; i++) ...<Widget>[
                    children[i],
                    if (i != children.length - 1)
                      Divider(
                        height: 1,
                        indent: 64,
                        color: colors.outlineVariant,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectionSheet extends ConsumerWidget {
  const _CollectionSheet({required this.tags});

  final bool tags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;

    if (tags) {
      final AsyncValue<List<Tag>> async = ref.watch(homeTagsProvider);
      return _sheetBody(
        context: context,
        title: l10n.settingsTags,
        child: async.when(
          loading: () => const SizedBox(height: 160, child: LoadingState()),
          error: (Object error, StackTrace stackTrace) => SizedBox(
            height: 220,
            child: ErrorState(
              message: 'Tags could not be loaded.',
              onRetry: () => ref.invalidate(homeTagsProvider),
            ),
          ),
          data: (List<Tag> tags) {
            if (tags.isEmpty) {
              return const EmptyState(
                icon: Icons.sell_outlined,
                title: 'No tags yet',
                message:
                    'Tags you create will appear here with their note counts.',
                compact: true,
              );
            }
            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: tags.length,
                separatorBuilder: (BuildContext context, int index) =>
                    Divider(height: 1, color: colors.outlineVariant),
                itemBuilder: (BuildContext context, int index) {
                  final Tag tag = tags[index];
                  return ListTile(
                    leading: CategoryDot(color: tag.color, size: 12),
                    title: Text('#${tag.name}'),
                    trailing: CountBadge(
                      count: tag.noteCount,
                      color: tag.color,
                    ),
                  );
                },
              ),
            );
          },
        ),
      );
    }

    final AsyncValue<List<Category>> async = ref.watch(homeCategoriesProvider);
    return _sheetBody(
      context: context,
      title: l10n.settingsCategories,
      child: async.when(
        loading: () => const SizedBox(height: 160, child: LoadingState()),
        error: (Object error, StackTrace stackTrace) => SizedBox(
          height: 220,
          child: ErrorState(
            message: 'Categories could not be loaded.',
            onRetry: () => ref.invalidate(homeCategoriesProvider),
          ),
        ),
        data: (List<Category> categories) {
          if (categories.isEmpty) {
            return const EmptyState(
              icon: Icons.folder_open_rounded,
              title: 'No categories yet',
              message: 'Categories you create will appear here.',
              compact: true,
            );
          }
          return ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: categories.length,
              separatorBuilder: (BuildContext context, int index) =>
                  Divider(height: 1, color: colors.outlineVariant),
              itemBuilder: (BuildContext context, int index) {
                final Category category = categories[index];
                return ListTile(
                  leading: CategoryDot(color: category.color, size: 12),
                  title: Text(category.name),
                  subtitle: category.description == null
                      ? null
                      : Text(
                          category.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: CountBadge(
                    count: category.noteCount,
                    color: category.color,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _sheetBody({
    required BuildContext context,
    required String title,
    required Widget child,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.lg,
        AppSpacing.xxl,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: context.colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
