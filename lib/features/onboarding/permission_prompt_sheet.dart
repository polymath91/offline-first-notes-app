import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/permissions/permission_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/icon_tile.dart';

/// S-65 Permission rationale sheet: notification, microphone, photos.
///
/// Prompts are optional and can be skipped; denied states point at system
/// settings instead of nagging.
class PermissionPromptSheet extends StatefulWidget {
  const PermissionPromptSheet({super.key});

  @override
  State<PermissionPromptSheet> createState() => _PermissionPromptSheetState();
}

class _PermissionPromptSheetState extends State<PermissionPromptSheet> {
  final PermissionService _service = const PermissionService();
  final Map<AppPermission, PermissionOutcome> _statuses =
      <AppPermission, PermissionOutcome>{};
  final Set<AppPermission> _busy = <AppPermission>{};

  @override
  void initState() {
    super.initState();
    for (final AppPermission permission in AppPermission.values) {
      _refresh(permission);
    }
  }

  Future<void> _refresh(AppPermission permission) async {
    final PermissionOutcome outcome = await _service.status(permission);
    if (!mounted) {
      return;
    }
    setState(() {
      _statuses[permission] = outcome;
    });
  }

  Future<void> _request(AppPermission permission) async {
    setState(() {
      _busy.add(permission);
    });
    final PermissionOutcome outcome = await _service.request(permission);
    if (!mounted) {
      return;
    }
    setState(() {
      _busy.remove(permission);
      _statuses[permission] = outcome;
    });
    if (outcome == PermissionOutcome.permanentlyDenied && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).permissionEnableInSettings,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final AppLocalizations l10n = AppLocalizations.of(context);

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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.shield_moon_rounded,
                  color: colors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.permissionTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.permissionIntro,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.textTertiary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _row(
            context,
            permission: AppPermission.notifications,
            icon: Icons.notifications_active_outlined,
            title: l10n.permissionNotificationsTitle,
            body: l10n.permissionNotificationsBody,
          ),
          const SizedBox(height: AppSpacing.sm),
          _row(
            context,
            permission: AppPermission.microphone,
            icon: Icons.mic_none_rounded,
            title: l10n.permissionMicrophoneTitle,
            body: l10n.permissionMicrophoneBody,
          ),
          const SizedBox(height: AppSpacing.sm),
          _row(
            context,
            permission: AppPermission.photos,
            icon: Icons.photo_library_outlined,
            title: l10n.permissionPhotosTitle,
            body: l10n.permissionPhotosBody,
          ),
          const SizedBox(height: AppSpacing.xxl),
          Row(
            children: <Widget>[
              TextButton(
                onPressed: () async {
                  final bool opened = await _service.openSettings();
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.permissionRequestFailed)),
                    );
                  }
                },
                child: Text(l10n.permissionOpenSettings),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.commonDone),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required AppPermission permission,
    required IconData icon,
    required String title,
    required String body,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AppColors colors = context.colors;
    final PermissionOutcome? status = _statuses[permission];
    final bool busy = _busy.contains(permission);

    Widget trailing;
    if (busy) {
      trailing = const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (status == PermissionOutcome.granted) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.check_circle_rounded, size: 18, color: colors.success),
          const SizedBox(width: 4),
          Text(
            l10n.permissionGranted,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.success,
              letterSpacing: 0,
            ),
          ),
        ],
      );
    } else if (status == PermissionOutcome.unavailable ||
        status == PermissionOutcome.restricted) {
      trailing = Text(
        l10n.permissionNotAvailable,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.textHint,
          letterSpacing: 0,
        ),
      );
    } else if (status == PermissionOutcome.permanentlyDenied) {
      trailing = Text(
        l10n.permissionEnableInSettings,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.warning,
          letterSpacing: 0,
        ),
      );
    } else {
      trailing = OutlinedButton(
        onPressed: () => _request(permission),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(72, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          visualDensity: VisualDensity.compact,
        ),
        child: Text(l10n.permissionAllow),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: IconTile(
        icon: icon,
        title: title,
        subtitle: body,
        trailing: trailing,
        onTap: status == PermissionOutcome.granted
            ? null
            : () => _request(permission),
        showChevron: false,
      ),
    );
  }
}

Future<void> showPermissionPrompts(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) => const PermissionPromptSheet(),
  );
}
