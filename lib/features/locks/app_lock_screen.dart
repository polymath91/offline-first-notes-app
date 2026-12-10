import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/security/lock_controller.dart';
import '../../core/security/lock_models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/brand_mark.dart';
import 'lock_flows.dart';
import 'lock_verify_panel.dart';

/// S-44 full-screen app lock. Rendered above the app shell by [AppLockGate].
class AppLockScreen extends ConsumerWidget {
  const AppLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLockState state = ref.watch(appLockControllerProvider);
    final AppColors colors = context.colors;
    final LockMethod method = state.method ?? LockMethod.pin;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: colors.background,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -1.2),
                  radius: 1.5,
                  colors: <Color>[
                    colors.primary.withValues(alpha: 0.12),
                    colors.background,
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const BrandLockup(
                          vertical: true,
                          markSize: 46,
                          showTagline: false,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        LockVerifyPanel(
                          key: ValueKey<LockMethod>(method),
                          method: method,
                          title: 'MyNotes is locked',
                          subtitle: method == LockMethod.password
                              ? 'Enter your password to open your library.'
                              : 'Enter your ${method.label.toLowerCase()} to open your library.',
                          biometricEnabled: state.biometricEnabled,
                          onBiometric: state.biometricEnabled
                              ? () => ref
                                    .read(appLockControllerProvider.notifier)
                                    .unlockWithBiometric()
                              : null,
                          onSubmit: (String secret) => ref
                              .read(appLockControllerProvider.notifier)
                              .unlockWithSecret(secret),
                          onSuccess: () {},
                          onForgot: () => showLockRecoveryFlow(
                            context,
                            ref,
                            onRecovered: () => ref
                                .read(appLockControllerProvider.notifier)
                                .unlockAfterRecovery(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wraps every route so the lock screen can cover the app while keeping a
/// valid [Navigator] and [Overlay] for recovery dialogs.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final AppLockController controller = ref.read(
      appLockControllerProvider.notifier,
    );
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        controller.onPaused();
      case AppLifecycleState.resumed:
        controller.onResumed();
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLockState state = ref.watch(appLockControllerProvider);
    final bool showLock = state.ready && state.enabled && state.locked;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Offstage(
          offstage: showLock,
          child: TickerMode(enabled: !showLock, child: widget.child),
        ),
        if (showLock) const Positioned.fill(child: AppLockScreen()),
      ],
    );
  }
}
