import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// Dialog shell enforcing the shared 16 dp radius, 560 dp max width, and
/// scrollable body required by CLONE_PLAN.md §4.5.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.child,
    this.actions = const <Widget>[],
    this.icon,
    this.scrollable = true,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final IconData? icon;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    final TextTheme text = Theme.of(context).textTheme;
    final Widget body = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: scrollable ? SingleChildScrollView(child: child) : child,
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.dialogMargin,
        vertical: AppSpacing.xxl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.dialogMaxWidth),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.accentTint,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(icon, color: colors.primary, size: 22),
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: icon == null ? 0 : 6),
                      child: Text(
                        title,
                        style: text.titleLarge?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Flexible(child: body),
              if (actions.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.xxl),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.end,
                    children: actions,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows an [AppDialog] with the standard shell.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  IconData? icon,
  bool scrollable = true,
  List<Widget> actions = const <Widget>[],
}) {
  return showDialog<T>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AppDialog(
        title: title,
        icon: icon,
        scrollable: scrollable,
        actions: actions,
        child: child,
      );
    },
  );
}
