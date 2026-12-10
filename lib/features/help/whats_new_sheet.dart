import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_info.dart';
import '../../app/providers.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_sheet.dart';
import 'rate_app.dart';

/// S-62 Changelog sheet, gated by the stored app version.
Future<void> showWhatsNewSheet(BuildContext context, WidgetRef ref) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final List<String> items = <String>[
    l10n.whatsNewItem1,
    l10n.whatsNewItem2,
    l10n.whatsNewItem3,
    l10n.whatsNewItem4,
    l10n.whatsNewItem5,
  ];

  await showAppSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      final AppColors colors = sheetContext.colors;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.lg,
          AppSpacing.xxl,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.accentTint,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: colors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.whatsNewTitle,
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                      Text(
                        '${l10n.whatsNewSubtitle} · ${AppInfo.version}',
                        style: Theme.of(sheetContext).textTheme.bodySmall
                            ?.copyWith(color: colors.textTertiary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.whatsNewIntro,
              style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final String item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: colors.success,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        item,
                        style: Theme.of(sheetContext).textTheme.bodySmall
                            ?.copyWith(color: colors.textPrimary, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(l10n.whatsNewGotIt),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      showRateSheet(context);
                    }
                  });
                },
                child: Text(l10n.rateTitle),
              ),
            ),
          ],
        ),
      );
    },
  );

  try {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setWhatsNewSeenVersion(AppInfo.version);
  } catch (_) {
    // A settings write failure should never block the changelog.
  }
}
