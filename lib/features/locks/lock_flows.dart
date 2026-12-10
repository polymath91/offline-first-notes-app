import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/security/lock_controller.dart';
import '../../core/security/lock_models.dart';
import '../../core/security/lock_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import 'lock_setup.dart';
import 'lock_verify_panel.dart';

/// Verifies the app secret in a dialog. Returns true when the user proves the
/// secret, false when they cancel.
Future<bool> verifyAppSecretDialog(
  BuildContext context,
  WidgetRef ref, {
  String title = 'Confirm your secret',
  String subtitle = 'Enter your PIN, pattern, or password to continue.',
  bool allowBiometric = true,
}) async {
  final bootstrap = await ref.read(appBootstrapProvider.future);
  final LockRecord? record = await bootstrap.locks.appLock();
  if (record == null) {
    return true;
  }
  if (!context.mounted) {
    return false;
  }
  final AppLockState state = ref.read(appLockControllerProvider);
  final bool? ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      return AppDialog(
        title: title,
        icon: Icons.lock_outline_rounded,
        scrollable: false,
        child: LockVerifyPanel(
          compact: true,
          method: record.method,
          title: title,
          subtitle: subtitle,
          biometricEnabled: allowBiometric && state.biometricEnabled,
          onBiometric: allowBiometric && state.biometricEnabled
              ? () => ref
                    .read(biometricServiceProvider)
                    .authenticate(reason: 'Confirm your identity in MyNotes')
              : null,
          onCancel: () => Navigator.of(dialogContext).pop(false),
          onForgot: () => showLockRecoveryFlow(
            dialogContext,
            ref,
            onRecovered: () {
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop(true);
              }
            },
          ),
          onSubmit: (String secret) => bootstrap.locks.verifyApp(secret),
          onSuccess: () {
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop(true);
            }
          },
        ),
      );
    },
  );
  return ok ?? false;
}

/// Makes sure an app secret exists before a note or category is locked.
Future<bool> ensureAppLock(BuildContext context, WidgetRef ref) async {
  final bootstrap = await ref.read(appBootstrapProvider.future);
  if (await bootstrap.locks.hasAppLock()) {
    return true;
  }
  if (!context.mounted) {
    return false;
  }
  final bool? create = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AppDialog(
        title: 'Create a lock first',
        icon: Icons.shield_outlined,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Set up lock'),
          ),
        ],
        child: Text(
          'Notes and categories are protected by the same PIN, pattern, or password. '
          'Set one up now and it will also protect the app when you choose to enable app lock.',
          style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
            color: dialogContext.colors.textSecondary,
            height: 1.5,
          ),
        ),
      );
    },
  );
  if (create != true || !context.mounted) {
    return false;
  }
  final LockSecret? secret = await showLockSetupDialog(
    context,
    title: 'Create app lock',
  );
  if (secret == null || !context.mounted) {
    return false;
  }
  await bootstrap.locks.createAppLock(
    method: secret.method,
    secret: secret.secret,
  );
  await ref
      .read(appLockControllerProvider.notifier)
      .refresh(keepUnlocked: true);
  return true;
}

/// Locks or unlocks a note. Locking requires an app secret; unlocking verifies
/// it first. Returns the new locked state, or null when the user cancels.
Future<bool?> toggleNoteLock(
  BuildContext context,
  WidgetRef ref, {
  required int noteId,
  required bool currentlyLocked,
}) async {
  if (currentlyLocked) {
    final bool verified = await verifyAppSecretDialog(
      context,
      ref,
      title: 'Unlock this note',
    );
    if (!verified) {
      return null;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.locks.setNoteLocked(noteId, false);
    ref
        .read(unlockedNoteIdsProvider.notifier)
        .update((Set<int> ids) => <int>{...ids}..remove(noteId));
    return false;
  }
  final bool ready = await ensureAppLock(context, ref);
  if (!ready || !context.mounted) {
    return null;
  }
  final bootstrap = await ref.read(appBootstrapProvider.future);
  await bootstrap.locks.setNoteLocked(noteId, true);
  ref
      .read(unlockedNoteIdsProvider.notifier)
      .update((Set<int> ids) => <int>{...ids}..remove(noteId));
  return true;
}

/// Prompts for the app secret, then marks a note unlocked for this session.
Future<bool> unlockNoteForSession(
  BuildContext context,
  WidgetRef ref,
  int noteId,
) async {
  final bool verified = await verifyAppSecretDialog(
    context,
    ref,
    title: 'Unlock note',
    subtitle: 'This note stays unlocked until MyNotes locks again.',
  );
  if (!verified) {
    return false;
  }
  ref
      .read(unlockedNoteIdsProvider.notifier)
      .update((Set<int> ids) => <int>{...ids, noteId});
  return true;
}

/// Locks or unlocks a category. Locking uses the app secret; unlocking verifies
/// it and leaves the category visible for this session.
Future<bool?> toggleCategoryLock(
  BuildContext context,
  WidgetRef ref, {
  required int categoryId,
  required bool currentlyLocked,
}) async {
  if (currentlyLocked) {
    final bool verified = await verifyAppSecretDialog(
      context,
      ref,
      title: 'Unlock category',
      subtitle: 'Confirm your secret to remove category protection.',
    );
    if (!verified) {
      return null;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.locks.setCategoryLocked(categoryId, false);
    ref
        .read(unlockedCategoryIdsProvider.notifier)
        .update((Set<int> ids) => <int>{...ids}..remove(categoryId));
    return false;
  }
  final bool ready = await ensureAppLock(context, ref);
  if (!ready || !context.mounted) {
    return null;
  }
  final bootstrap = await ref.read(appBootstrapProvider.future);
  await bootstrap.locks.setCategoryLocked(categoryId, true);
  ref
      .read(unlockedCategoryIdsProvider.notifier)
      .update((Set<int> ids) => <int>{...ids}..remove(categoryId));
  return true;
}

/// Prompts for the app secret, then marks a category unlocked for this session.
Future<bool> unlockCategoryForSession(
  BuildContext context,
  WidgetRef ref,
  int categoryId,
) async {
  final bool verified = await verifyAppSecretDialog(
    context,
    ref,
    title: 'Unlock category',
    subtitle: 'Its notes stay visible until MyNotes locks again.',
  );
  if (!verified) {
    return false;
  }
  ref
      .read(unlockedCategoryIdsProvider.notifier)
      .update((Set<int> ids) => <int>{...ids, categoryId});
  return true;
}

enum _RecoveryAction { securityQuestion, email, removeLock }

/// S-45 recovery flow. Verification resets the secret after the security
/// question is answered. Email uses a documented local fallback because this
/// clean-room build ships without a recovery server.
Future<void> showLockRecoveryFlow(
  BuildContext context,
  WidgetRef ref, {
  required VoidCallback onRecovered,
}) async {
  final bootstrap = await ref.read(appBootstrapProvider.future);
  final LockRecord? record = await bootstrap.locks.appLock();
  if (record == null) {
    onRecovered();
    return;
  }
  final bool wasEnabled = ref.read(appLockControllerProvider).enabled;
  if (!context.mounted) {
    return;
  }
  final _RecoveryAction? action = await showDialog<_RecoveryAction>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AppDialog(
        title: 'Recover access',
        icon: Icons.help_center_outlined,
        scrollable: false,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              enabled: record.hasRecoveryQuestion,
              leading: const Icon(Icons.quiz_outlined),
              title: const Text('Security question'),
              subtitle: Text(
                record.hasRecoveryQuestion
                    ? record.securityQuestion!
                    : 'No security question has been set.',
              ),
              onTap: record.hasRecoveryQuestion
                  ? () => Navigator.of(
                      dialogContext,
                    ).pop(_RecoveryAction.securityQuestion)
                  : null,
            ),
            ListTile(
              enabled: record.hasRecoveryEmail,
              leading: const Icon(Icons.alternate_email_rounded),
              title: const Text('Recovery email'),
              subtitle: Text(
                record.hasRecoveryEmail
                    ? '${record.recoveryEmail}\nLocal fallback · no code is sent'
                    : 'No recovery email has been set.',
              ),
              isThreeLine: record.hasRecoveryEmail,
              onTap: record.hasRecoveryEmail
                  ? () => Navigator.of(dialogContext).pop(_RecoveryAction.email)
                  : null,
            ),
            ListTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: dialogContext.colors.danger,
              ),
              title: Text(
                'Remove app lock',
                style: TextStyle(color: dialogContext.colors.danger),
              ),
              subtitle: const Text(
                'Unlocks every locked note and category. Your notes are kept.',
              ),
              onTap: () =>
                  Navigator.of(dialogContext).pop(_RecoveryAction.removeLock),
            ),
          ],
        ),
      );
    },
  );
  if (action == null || !context.mounted) {
    return;
  }

  if (action == _RecoveryAction.email) {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: 'Email recovery',
          icon: Icons.mark_email_unread_outlined,
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
          child: Text(
            'This build keeps recovery entirely on your device, so it does not send email. '
            'Use your security question instead, or remove the app lock and set a new one.',
            style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
              color: dialogContext.colors.textSecondary,
              height: 1.5,
            ),
          ),
        );
      },
    );
    return;
  }

  if (action == _RecoveryAction.removeLock) {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: 'Remove app lock?',
          icon: Icons.warning_amber_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dialogContext.colors.danger,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Remove lock'),
            ),
          ],
          child: const Text(
            'Every locked note and category will open normally. You can set a new lock afterwards.',
          ),
        );
      },
    );
    if (confirmed == true) {
      await bootstrap.locks.removeAppLock();
      await ref.read(appLockControllerProvider.notifier).markDisabled();
      onRecovered();
    }
    return;
  }

  final String? answer = await _askSecurityAnswer(context, record);
  if (answer == null || !context.mounted) {
    return;
  }
  final LockVerification result = await bootstrap.locks.verifySecurityAnswer(
    record,
    answer,
  );
  if (!context.mounted) {
    return;
  }
  if (!result.isSuccess) {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AppDialog(
        title: 'Could not verify',
        icon: Icons.error_outline_rounded,
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
        child: Text(result.message),
      ),
    );
    return;
  }

  final LockSecret? secret = await showLockSetupDialog(
    context,
    title: 'Set a new secret',
  );
  if (secret == null || !context.mounted) {
    return;
  }
  final LockRepository repository = bootstrap.locks;
  await repository.updateSecret(secret.method, secret.secret);
  final LockRecord? updated = await repository.appLock();
  if (updated != null) {
    await repository.clearFailures(updated);
  }
  if (wasEnabled) {
    await ref
        .read(appLockControllerProvider.notifier)
        .markEnabled(secret.method);
  } else {
    await ref
        .read(appLockControllerProvider.notifier)
        .refresh(keepUnlocked: true);
  }
  onRecovered();
}

Future<String?> _askSecurityAnswer(BuildContext context, LockRecord record) {
  final TextEditingController controller = TextEditingController();
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      return AppDialog(
        title: 'Security question',
        icon: Icons.quiz_outlined,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Verify'),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              record.securityQuestion ?? '',
              style: Theme.of(dialogContext).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Your answer',
                prefixIcon: Icon(Icons.key_outlined),
              ),
              onSubmitted: (String value) =>
                  Navigator.of(dialogContext).pop(value.trim()),
            ),
          ],
        ),
      );
    },
  ).whenComplete(controller.dispose);
}
