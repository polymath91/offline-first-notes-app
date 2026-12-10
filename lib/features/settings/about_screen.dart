import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_info.dart';
import '../../app/providers.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/storage/error_log.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/icon_tile.dart';
import '../help/rate_app.dart';
import '../help/whats_new_sheet.dart';

/// S-66 About, legal, licenses, diagnostics, and the all-features-free panel.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xxl,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              const Center(child: BrandLockup(vertical: true, markSize: 64)),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Text(
                  AppInfo.versionLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Text(
                    l10n.aboutIntro,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.textTertiary,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.verified_rounded,
                      color: colors.primary,
                      size: 24,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.aboutAllFeaturesTitle,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: colors.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.aboutAllFeaturesBody,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colors.textSecondary,
                                  height: 1.5,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Card(
                child: Column(
                  children: <Widget>[
                    IconTile(
                      icon: Icons.privacy_tip_outlined,
                      title: l10n.aboutPrivacy,
                      onTap: () => _showLegal(
                        context,
                        title: l10n.privacyTitle,
                        body: l10n.privacyBody,
                        icon: Icons.privacy_tip_outlined,
                      ),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.description_outlined,
                      title: l10n.aboutTerms,
                      onTap: () => _showLegal(
                        context,
                        title: l10n.termsTitle,
                        body: l10n.termsBody,
                        icon: Icons.description_outlined,
                      ),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.balance_rounded,
                      title: l10n.aboutLicenses,
                      subtitle: l10n.aboutOpenSource,
                      onTap: () {
                        showLicensePage(
                          context: context,
                          applicationName: AppInfo.name,
                          applicationVersion: AppInfo.versionLabel,
                          applicationIcon: const Padding(
                            padding: EdgeInsets.all(AppSpacing.sm),
                            child: BrandMark(size: 48),
                          ),
                          applicationLegalese: AppInfo.copyright,
                        );
                      },
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.system_update_alt_rounded,
                      title: l10n.settingsCheckUpdates,
                      subtitle: AppInfo.versionLabel,
                      onTap: () => _showUpdateCheck(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Column(
                  children: <Widget>[
                    IconTile(
                      icon: Icons.help_outline_rounded,
                      title: l10n.helpTitle,
                      subtitle: l10n.helpSubtitle,
                      onTap: () => context.push('/settings/help'),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.quiz_outlined,
                      title: l10n.settingsFaq,
                      subtitle: l10n.faqSubtitle,
                      onTap: () => context.push('/settings/help/faq'),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.workspace_premium_outlined,
                      title: l10n.achievementsTitle,
                      subtitle: l10n.achievementsSubtitle,
                      onTap: () => context.push('/settings/achievements'),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.bug_report_outlined,
                      title: l10n.settingsReportIssue,
                      subtitle: l10n.reportSubtitle,
                      onTap: () => context.push('/settings/help/report'),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.auto_awesome_rounded,
                      title: l10n.settingsWhatsNew,
                      subtitle: l10n.whatsNewSubtitle,
                      onTap: () => showWhatsNewSheet(context, ref),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.public_rounded,
                      title: l10n.followTitle,
                      subtitle: l10n.followSubtitle,
                      onTap: () => context.push('/settings/help/follow'),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.translate_rounded,
                      title: l10n.translateTitle,
                      subtitle: l10n.translateSubtitle,
                      onTap: () => context.push('/settings/help/translate'),
                    ),
                    Divider(
                      height: 1,
                      indent: 64,
                      color: colors.outlineVariant,
                    ),
                    IconTile(
                      icon: Icons.star_outline_rounded,
                      title: l10n.rateTitle,
                      subtitle: l10n.rateSubtitle,
                      onTap: () => showRateSheet(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: IconTile(
                  icon: Icons.bug_report_outlined,
                  title: l10n.aboutDiagnostics,
                  subtitle:
                      'Local error log and device details. Nothing is uploaded.',
                  onTap: () => _exportDiagnostics(context, ref),
                ),
              ),
              const SizedBox(height: AppSpacing.xxxl),
              Center(
                child: GestureDetector(
                  onLongPress: () => context.push('/settings/gallery'),
                  child: Text(
                    l10n.aboutCopyright,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.textHint,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLegal(
    BuildContext context, {
    required String title,
    required String body,
    required IconData icon,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return showAppDialog<void>(
      context: context,
      title: title,
      icon: icon,
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
      ],
      child: Text(
        body,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.colors.textSecondary,
          height: 1.6,
        ),
      ),
    );
  }

  Future<void> _showUpdateCheck(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return showAppDialog<void>(
      context: context,
      title: l10n.updateCheckTitle,
      icon: Icons.system_update_alt_rounded,
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonClose),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.updateUpToDate)));
          },
          child: Text(l10n.updateCheckAction),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            AppInfo.versionLabel,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: context.colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.updateCheckBody,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.colors.textSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportDiagnostics(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final bootstrap = await ref.read(appBootstrapProvider.future);
      final int schemaVersion = await bootstrap.database.schemaVersion();
      final String diagnostics = await ErrorLog.instance.export(
        appVersion: AppInfo.version,
        schemaVersion: schemaVersion,
      );
      await Clipboard.setData(ClipboardData(text: diagnostics));
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.aboutDiagnosticsCopied)));
    } catch (error, stackTrace) {
      ErrorLog.instance.record(error, stackTrace, 'export_diagnostics');
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.permissionRequestFailed)));
    }
  }
}
