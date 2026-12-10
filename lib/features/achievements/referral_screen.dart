import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_info.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/storage/error_log.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import 'achievement_models.dart';
import 'achievement_providers.dart';

/// S-55 Share rewards without VIP: a local invite count and a cosmetic badge.
class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<AchievementOverview> async = ref.watch(
      achievementOverviewProvider,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.referralTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: async.when(
            loading: () => const LoadingState(),
            error: (Object error, StackTrace stackTrace) => ErrorState(
              message: 'Invites could not be loaded.',
              onRetry: () => ref.invalidate(achievementOverviewProvider),
            ),
            data: (AchievementOverview overview) => ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: <Color>[
                        context.colors.accentTint,
                        context.colors.primaryContainer.withValues(alpha: 0.55),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: context.colors.primary.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Column(
                    children: <Widget>[
                      const BrandMark(size: 64),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.referralSubtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: context.colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.referralIntro,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.colors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.card,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(
                            color: context.colors.outlineVariant,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.group_add_outlined,
                              size: 18,
                              color: context.colors.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              '${overview.stats.invites} '
                              '${l10n.referralCount}',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: context.colors.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.emoji_events_outlined,
                              color: context.colors.gold,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              l10n.referralBadgeTitle,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.referralBadgeBody,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.colors.textTertiary,
                                height: 1.5,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  onPressed: () => _share(context, ref, overview),
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: Text(l10n.referralShare),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => _copy(context, l10n),
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: Text(l10n.referralCopyLink),
                ),
              ],
            ),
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
    try {
      final repository = await ref.read(achievementRepositoryProvider.future);
      final String? installId = await repository.installId();
      final String link = installId == null
          ? AppInfo.shareLink
          : '${AppInfo.shareLink}?ref=$installId';
      final String body =
          '${l10n.appTitle} — ${l10n.referralSubtitle}\n\n'
          '${l10n.referralIntro}\n\n$link';
      await SharePlus.instance.share(
        ShareParams(text: body, subject: l10n.referralTitle),
      );
      await repository.recordShare(invite: true);
      ref.invalidate(achievementOverviewProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.referralShared)));
      }
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'referral_share');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _copy(BuildContext context, AppLocalizations l10n) async {
    await Clipboard.setData(const ClipboardData(text: AppInfo.shareLink));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.referralCopied)));
  }
}
