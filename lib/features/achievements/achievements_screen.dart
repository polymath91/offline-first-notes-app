import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_info.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/storage/error_log.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import 'achievement_models.dart';
import 'achievement_providers.dart';

/// S-54 Achievements: four local medals, progress, stats, and sharing.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<AchievementOverview> async = ref.watch(
      achievementOverviewProvider,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.achievementsTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.achievementsShare,
            onPressed: async.valueOrNull == null
                ? null
                : () => _share(context, ref, async.valueOrNull!),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: async.when(
            loading: () => const LoadingState(message: 'Counting your notes…'),
            error: (Object error, StackTrace stackTrace) => ErrorState(
              message: 'Achievements could not be loaded.',
              onRetry: () => ref.invalidate(achievementOverviewProvider),
            ),
            data: (AchievementOverview overview) =>
                _AchievementsBody(overview: overview),
          ),
        ),
      ),
    );
  }

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    AchievementOverview overview,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AchievementStats stats = overview.stats;
    final String body = <String>[
      '${l10n.achievementsTitle} · ${l10n.appTitle}',
      '',
      '${l10n.achievementsStatNotes}: ${stats.notes}',
      '${l10n.achievementsStatWords}: ${stats.words}',
      '${l10n.achievementsStatDays}: ${stats.activeDays}',
      '${l10n.achievementsStatDrawings}: ${stats.drawings}',
      '',
      AppInfo.shareLink,
    ].join('\n');
    try {
      await SharePlus.instance.share(
        ShareParams(text: body, subject: l10n.achievementsShareSubject),
      );
      final repository = await ref.read(achievementRepositoryProvider.future);
      await repository.recordShare(invite: false);
      ref.invalidate(achievementOverviewProvider);
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'achievement_share');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }
}

class _AchievementsBody extends StatelessWidget {
  const _AchievementsBody({required this.overview});

  final AchievementOverview overview;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final AchievementStats stats = overview.stats;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 700;
        final double padding = wide ? AppSpacing.xxxl : AppSpacing.lg;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            padding,
            AppSpacing.lg,
            padding,
            AppSpacing.huge,
          ),
          children: <Widget>[
            _HeroCard(stats: stats),
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.achievementsStatsTitle,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints inner) {
                final int columns = wide ? 4 : 2;
                const double gap = AppSpacing.md;
                final double tileWidth =
                    (inner.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: <Widget>[
                    SizedBox(
                      width: tileWidth,
                      child: _StatTile(
                        icon: Icons.description_outlined,
                        value: '${stats.notes}',
                        label: l10n.achievementsStatNotes,
                        color: colors.primary,
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _StatTile(
                        icon: Icons.text_fields_rounded,
                        value: '${stats.words}',
                        label: l10n.achievementsStatWords,
                        color: colors.success,
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _StatTile(
                        icon: Icons.calendar_month_rounded,
                        value: '${stats.activeDays}',
                        label: l10n.achievementsStatDays,
                        color: colors.gold,
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _StatTile(
                        icon: Icons.brush_rounded,
                        value: '${stats.drawings}',
                        label: l10n.achievementsStatDrawings,
                        color: colors.warning,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.achievementsProgress,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: colors.textPrimary),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentTint,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 14,
                        color: colors.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${stats.currentStreak} ${l10n.achievementsStreak.toLowerCase()}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.warning,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final AchievementMedal medal in overview.medals) ...<Widget>[
              _MedalCard(medal: medal),
              const SizedBox(height: AppSpacing.md),
            ],
            const SizedBox(height: AppSpacing.sm),
            FilledButton.icon(
              onPressed: () => context.push('/settings/achievements/share'),
              icon: const Icon(Icons.group_add_outlined, size: 18),
              label: Text(l10n.achievementsInvite),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${l10n.achievementsStatShares}: ${stats.invites}',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.textHint),
            ),
          ],
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.stats});

  final AchievementStats stats;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            colors.gold.withValues(alpha: 0.17),
            colors.primary.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.gold.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[colors.gold, colors.warning],
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: colors.gold.withValues(alpha: 0.30),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.achievementsSubtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.achievementsIntro,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${l10n.achievementsStreak}: ${stats.currentStreak} · '
                  '${l10n.achievementsStatShares}: ${stats.invites}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.warning,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: colors.textPrimary),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MedalCard extends StatelessWidget {
  const _MedalCard({required this.medal});

  final AchievementMedal medal;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final ({IconData icon, Color color, String title, String body}) meta =
        switch (medal.key) {
          'thousand_words' => (
            icon: Icons.text_fields_rounded,
            color: colors.success,
            title: l10n.medalWordsTitle,
            body: l10n.medalWordsBody,
          ),
          'hundred_days' => (
            icon: Icons.calendar_month_rounded,
            color: colors.gold,
            title: l10n.medalDaysTitle,
            body: l10n.medalDaysBody,
          ),
          'drawing_artist' => (
            icon: Icons.brush_rounded,
            color: colors.warning,
            title: l10n.medalDrawingsTitle,
            body: l10n.medalDrawingsBody,
          ),
          _ => (
            icon: Icons.menu_book_rounded,
            color: colors.primary,
            title: l10n.medalNotesTitle,
            body: l10n.medalNotesBody,
          ),
        };
    final int shown = medal.progress.clamp(0, medal.goal);
    final String status = medal.unlocked
        ? l10n.achievementsUnlocked
        : l10n.achievementsInProgress;

    return Semantics(
      container: true,
      label:
          '${meta.title}. ${meta.body}. $shown ${l10n.achievementsProgress.toLowerCase()} '
          '${medal.goal}. $status',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: medal.unlocked
                ? meta.color.withValues(alpha: 0.45)
                : colors.outlineVariant,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: medal.unlocked
                      ? <Color>[meta.color, meta.color.withValues(alpha: 0.65)]
                      : <Color>[colors.surfaceContainer, colors.surfaceHigh],
                ),
              ),
              child: Icon(
                meta.icon,
                color: medal.unlocked ? Colors.white : colors.textHint,
                size: 28,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          meta.title,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(color: colors.textPrimary),
                        ),
                      ),
                      Icon(
                        medal.unlocked
                            ? Icons.check_circle_rounded
                            : Icons.lock_outline_rounded,
                        size: 18,
                        color: medal.unlocked ? meta.color : colors.textHint,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta.body,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.textTertiary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: medal.fraction,
                      minHeight: 8,
                      backgroundColor: colors.surfaceContainer,
                      color: meta.color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Text(
                        '$shown / ${medal.goal}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.textSecondary,
                          letterSpacing: 0,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        medal.unlockedAt == null
                            ? status
                            : DateFormat.yMMMd().format(
                                medal.unlockedAt!.toLocal(),
                              ),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: medal.unlocked ? meta.color : colors.textHint,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
