import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/database/models.dart';
import '../../core/security/lock_controller.dart';
import '../../core/security/lock_models.dart';
import '../../core/security/screen_protection.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/loading_state.dart';
import '../notes/note_refresh.dart';
import 'lock_flows.dart';
import 'lock_setup.dart';
import 'lock_widgets.dart';

final _lockOverviewProvider = FutureProvider.autoDispose<Map<String, int>>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  final Set<int> notes = await bootstrap.locks.lockedNoteIds();
  final Set<int> categories = await bootstrap.locks.lockedCategoryIds();
  return <String, int>{'notes': notes.length, 'categories': categories.length};
});

final _lockedNotesProvider = FutureProvider.autoDispose<List<NoteSummary>>((
  Ref ref,
) async {
  final bootstrap = await ref.watch(appBootstrapProvider.future);
  return bootstrap.notes.search(
    const SearchRequest(locked: true, scope: SearchScope.all, limit: 100),
  );
});

/// S-43 Lock management: app lock, change secret, biometrics, auto-lock,
/// recovery details, screenshot protection, and locked-note shortcuts.
class LocksScreen extends ConsumerWidget {
  const LocksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppColors colors = context.colors;
    final AppLockState state = ref.watch(appLockControllerProvider);
    final AsyncValue<Map<String, int>> overview = ref.watch(
      _lockOverviewProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('App lock & privacy')),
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
              _LockHero(state: state),
              const SizedBox(height: AppSpacing.lg),
              if (!state.ready)
                const SizedBox(height: 160, child: LoadingState())
              else ...<Widget>[
                Card(
                  child: Column(
                    children: <Widget>[
                      SwitchListTile(
                        secondary: Icon(
                          state.enabled
                              ? Icons.lock_rounded
                              : Icons.lock_open_rounded,
                          color: state.enabled ? colors.primary : null,
                        ),
                        title: const Text('App lock'),
                        subtitle: Text(
                          state.enabled
                              ? 'Ask for your ${state.method?.label.toLowerCase() ?? 'secret'} when MyNotes opens.'
                              : 'Protect the whole app with a PIN, pattern, or password.',
                        ),
                        value: state.enabled,
                        onChanged: (bool value) async {
                          if (value) {
                            await _createLock(context, ref);
                          } else {
                            await _disableAppLock(context, ref);
                          }
                        },
                      ),
                      if (state.method != null) ...<Widget>[
                        Divider(height: 1, color: colors.outlineVariant),
                        ListTile(
                          leading: const Icon(Icons.pin_outlined),
                          title: const Text('Change secret'),
                          subtitle: Text(
                            'Currently using ${state.method?.label ?? 'PIN'}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _changeSecret(context, ref),
                        ),
                        Divider(height: 1, color: colors.outlineVariant),
                        ListTile(
                          leading: const Icon(Icons.timer_outlined),
                          title: const Text('Auto-lock after'),
                          subtitle: Text(_timeoutLabel(state.timeoutMinutes)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _pickTimeout(context, ref, state),
                        ),
                        Divider(height: 1, color: colors.outlineVariant),
                        SwitchListTile(
                          secondary: const Icon(Icons.fingerprint_rounded),
                          title: const Text('Fingerprint or face'),
                          subtitle: Text(
                            state.biometricAvailable
                                ? 'Unlock quickly with biometrics, with your secret as fallback.'
                                : 'No enrolled biometrics found on this device.',
                          ),
                          value:
                              state.biometricEnabled &&
                              state.biometricAvailable,
                          onChanged: state.biometricAvailable
                              ? (bool value) =>
                                    _toggleBiometric(context, ref, state, value)
                              : null,
                        ),
                        Divider(height: 1, color: colors.outlineVariant),
                        SwitchListTile(
                          secondary: const Icon(Icons.screenshot_monitor),
                          title: const Text('Block screenshots'),
                          subtitle: const Text(
                            'Hides the app preview in the recents switcher on Android.',
                          ),
                          value: state.screenshotProtection,
                          onChanged: (bool value) =>
                              _toggleScreenshots(context, ref, value),
                        ),
                        Divider(height: 1, color: colors.outlineVariant),
                        ListTile(
                          leading: const Icon(Icons.help_outline_rounded),
                          title: const Text('Recovery details'),
                          subtitle: Text(_recoveryLabel(state)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _editRecovery(context, ref, state),
                        ),
                        Divider(height: 1, color: colors.outlineVariant),
                        if (state.enabled)
                          ListTile(
                            leading: Icon(
                              Icons.lock_clock_rounded,
                              color: colors.primary,
                            ),
                            title: const Text('Lock now'),
                            onTap: () {
                              ref
                                  .read(appLockControllerProvider.notifier)
                                  .lockNow();
                              if (context.mounted) {
                                Navigator.of(context).maybePop();
                              }
                            },
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading: const Icon(Icons.sticky_note_2_outlined),
                        title: const Text('Locked notes'),
                        subtitle: Text(
                          overview.maybeWhen(
                            data: (Map<String, int> value) =>
                                '${value['notes'] ?? 0} notes require your secret',
                            orElse: () => 'Counting locked notes…',
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _showLockedNotes(context, ref),
                      ),
                      Divider(height: 1, color: colors.outlineVariant),
                      ListTile(
                        leading: const Icon(Icons.folder_outlined),
                        title: const Text('Locked categories'),
                        subtitle: Text(
                          overview.maybeWhen(
                            data: (Map<String, int> value) =>
                                '${value['categories'] ?? 0} categories hidden until unlocked',
                            orElse: () => 'Counting locked categories…',
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/categories'),
                      ),
                    ],
                  ),
                ),
                if (state.method != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  IconTile(
                    icon: Icons.delete_forever_outlined,
                    title: 'Remove lock secret',
                    subtitle: 'Unlock every protected note and category',
                    onTap: () => _removeLock(context, ref),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Secrets and recovery answers are stored only as salted hashes. '
                  'Nothing is sent to a server. After five wrong attempts, entry is delayed.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textTertiary,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _timeoutLabel(int minutes) {
    if (minutes <= 0) {
      return 'Immediately when you leave the app';
    }
    if (minutes == 1) {
      return 'After 1 minute in the background';
    }
    if (minutes < 60) {
      return 'After $minutes minutes in the background';
    }
    return 'After 1 hour in the background';
  }

  String _recoveryLabel(AppLockState state) {
    if (state.hasRecoveryQuestion && state.hasRecoveryEmail) {
      return 'Security question and recovery email set';
    }
    if (state.hasRecoveryQuestion) {
      return 'Security question set';
    }
    if (state.hasRecoveryEmail) {
      return 'Recovery email set · add a security question';
    }
    return 'Not set · add a safety net for a forgotten secret';
  }

  Future<void> _createLock(BuildContext context, WidgetRef ref) async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    final LockRecord? existing = await bootstrap.locks.appLock();
    if (existing != null) {
      await ref
          .read(appLockControllerProvider.notifier)
          .markEnabled(existing.method);
      if (context.mounted) {
        _snack(context, 'App lock is on');
      }
      return;
    }
    if (!context.mounted) {
      return;
    }
    final LockSecret? secret = await showLockSetupDialog(
      context,
      title: 'Create app lock',
    );
    if (secret == null || !context.mounted) {
      return;
    }
    await bootstrap.locks.createAppLock(
      method: secret.method,
      secret: secret.secret,
    );
    await ref
        .read(appLockControllerProvider.notifier)
        .markEnabled(secret.method);
    ref.invalidate(_lockOverviewProvider);
    if (context.mounted) {
      _snack(context, 'App lock is on');
    }
  }

  Future<void> _disableAppLock(BuildContext context, WidgetRef ref) async {
    await ref.read(appLockControllerProvider.notifier).disableAppLock();
    if (context.mounted) {
      _snack(context, 'App lock is off');
    }
  }

  Future<void> _removeLock(BuildContext context, WidgetRef ref) async {
    final bool verified = await verifyAppSecretDialog(
      context,
      ref,
      title: 'Remove app lock',
      subtitle: 'Confirm your secret before removing protection.',
    );
    if (!verified || !context.mounted) {
      return;
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: 'Remove protection?',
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
            'Every locked note and category will open normally. Your notes are not deleted.',
          ),
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.locks.removeAppLock();
    await ref.read(appLockControllerProvider.notifier).markDisabled();
    ref.invalidate(_lockOverviewProvider);
    ref.invalidate(_lockedNotesProvider);
    if (context.mounted) {
      _snack(context, 'App lock removed');
    }
  }

  Future<void> _changeSecret(BuildContext context, WidgetRef ref) async {
    final bool wasEnabled = ref.read(appLockControllerProvider).enabled;
    final bool verified = await verifyAppSecretDialog(
      context,
      ref,
      title: 'Change secret',
      subtitle: 'Confirm your current secret first.',
    );
    if (!verified || !context.mounted) {
      return;
    }
    final LockSecret? secret = await showLockSetupDialog(
      context,
      title: 'New secret',
    );
    if (secret == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.locks.updateSecret(secret.method, secret.secret);
    if (wasEnabled) {
      await ref
          .read(appLockControllerProvider.notifier)
          .markEnabled(secret.method);
    } else {
      await ref
          .read(appLockControllerProvider.notifier)
          .refresh(keepUnlocked: true);
    }
    if (!context.mounted) {
      return;
    }
    _snack(context, 'Secret updated');
  }

  Future<void> _pickTimeout(
    BuildContext context,
    WidgetRef ref,
    AppLockState state,
  ) async {
    final int? minutes = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: 'Auto-lock after',
          icon: Icons.timer_outlined,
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
              for (final int value in <int>[0, 1, 5, 15, 30, 60])
                ListTile(
                  leading: Icon(
                    value == state.timeoutMinutes
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: value == state.timeoutMinutes
                        ? dialogContext.colors.primary
                        : dialogContext.colors.textTertiary,
                  ),
                  title: Text(_timeoutLabel(value)),
                  onTap: () => Navigator.of(dialogContext).pop(value),
                ),
            ],
          ),
        );
      },
    );
    if (minutes == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setAutoLockTimeoutMinutes(minutes);
    await ref.read(appLockControllerProvider.notifier).refresh();
  }

  Future<void> _toggleBiometric(
    BuildContext context,
    WidgetRef ref,
    AppLockState state,
    bool value,
  ) async {
    if (value) {
      final bool ok = await ref
          .read(biometricServiceProvider)
          .authenticate(reason: 'Confirm biometric unlock for MyNotes');
      if (!ok || !context.mounted) {
        return;
      }
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setBiometricEnabled(value);
    await ref.read(appLockControllerProvider.notifier).refresh();
  }

  Future<void> _toggleScreenshots(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setScreenshotProtection(value);
    await ScreenProtectionService().setEnabled(value);
    await ref.read(appLockControllerProvider.notifier).refresh();
  }

  Future<void> _editRecovery(
    BuildContext context,
    WidgetRef ref,
    AppLockState state,
  ) async {
    if (state.hasRecoveryQuestion || state.hasRecoveryEmail) {
      final bool verified = await verifyAppSecretDialog(
        context,
        ref,
        title: 'Edit recovery details',
        subtitle: 'Confirm your secret before changing recovery information.',
      );
      if (!verified || !context.mounted) {
        return;
      }
    }
    final RecoveryDraft? draft = await showRecoverySetupDialog(
      context,
      email: state.recoveryEmail,
      question: state.securityQuestion,
    );
    if (draft == null || !context.mounted) {
      return;
    }
    final bootstrap = await ref.read(appBootstrapProvider.future);
    await bootstrap.locks.updateRecovery(
      email: draft.email,
      question: draft.question,
      answer: draft.answer,
    );
    await ref.read(appLockControllerProvider.notifier).refresh();
    if (!context.mounted) {
      return;
    }
    _snack(context, 'Recovery details saved');
  }

  void _showLockedNotes(BuildContext context, WidgetRef ref) {
    showAppSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return Consumer(
          builder: (BuildContext context, WidgetRef sheetRef, Widget? child) {
            final AsyncValue<List<NoteSummary>> notes = sheetRef.watch(
              _lockedNotesProvider,
            );
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      'Locked notes',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  notes.when(
                    loading: () =>
                        const SizedBox(height: 160, child: LoadingState()),
                    error: (Object error, StackTrace stack) => const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Text('Locked notes could not be loaded.'),
                    ),
                    data: (List<NoteSummary> list) {
                      if (list.isEmpty) {
                        return const EmptyState(
                          icon: Icons.lock_open_rounded,
                          title: 'Nothing is locked',
                          message:
                              'Use a note’s options menu to lock it behind your secret.',
                          compact: true,
                        );
                      }
                      return ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 420),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: list.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: context.colors.outlineVariant,
                          ),
                          itemBuilder: (BuildContext context, int index) {
                            final NoteSummary note = list[index];
                            return ListTile(
                              leading: const Icon(Icons.lock_outline_rounded),
                              title: Text(note.displayTitle),
                              subtitle: Text(
                                note.categoryName ?? 'No category',
                              ),
                              trailing: TextButton(
                                onPressed: () async {
                                  final bool? nowLocked = await toggleNoteLock(
                                    context,
                                    sheetRef,
                                    noteId: note.id,
                                    currentlyLocked: true,
                                  );
                                  if (nowLocked == false) {
                                    refreshNoteSurfaces(
                                      sheetRef,
                                      noteId: note.id,
                                    );
                                    sheetRef.invalidate(_lockedNotesProvider);
                                    sheetRef.invalidate(_lockOverviewProvider);
                                  }
                                },
                                child: const Text('Unlock'),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _LockHero extends StatelessWidget {
  const _LockHero({required this.state});

  final AppLockState state;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: colors.accentTint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.primary.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: <Widget>[
          LockEmblem(size: 58, locked: state.enabled),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  state.enabled
                      ? 'Your library is protected'
                      : 'Private by choice',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  state.enabled
                      ? '${state.method?.label ?? 'Secret'} · auto-lock ${_shortTimeout(state.timeoutMinutes)}'
                      : 'Add a PIN, pattern, or password. You can lock individual notes and categories with the same secret.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _shortTimeout(int minutes) {
    if (minutes <= 0) {
      return 'immediately';
    }
    if (minutes < 60) {
      return 'after $minutes min';
    }
    return 'after 1 hr';
  }
}
