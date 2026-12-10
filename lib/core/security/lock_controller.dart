import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../settings/settings_repository.dart';
import 'biometric_service.dart';
import 'lock_models.dart';
import 'screen_protection.dart';

/// Notes unlocked for the current session (F-076). The app-lock gate clears
/// this set whenever the app locks again.
final StateProvider<Set<int>> unlockedNoteIdsProvider = StateProvider<Set<int>>(
  (Ref ref) => <int>{},
);

/// Categories unlocked for the current session (F-077).
final StateProvider<Set<int>> unlockedCategoryIdsProvider =
    StateProvider<Set<int>>((Ref ref) => <int>{});

/// Cached ids of categories that require a passcode.
final FutureProvider<Set<int>> lockedCategoryIdsProvider =
    FutureProvider<Set<int>>((Ref ref) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return bootstrap.locks.lockedCategoryIds();
    });

final Provider<BiometricService> biometricServiceProvider =
    Provider<BiometricService>((Ref ref) => BiometricService());

/// Owns the app-lock lifecycle and the current session unlock state.
class AppLockController extends StateNotifier<AppLockState> {
  AppLockController(this._ref) : super(const AppLockState()) {
    unawaited(_initialize());
  }

  final Ref _ref;
  DateTime? _pausedAt;

  Future<void> _initialize() async {
    try {
      final bootstrap = await _ref.read(appBootstrapProvider.future);
      final LockRecord? record = await bootstrap.locks.appLock();
      final SettingsRepository settings = bootstrap.settings;
      final bool biometricAvailable = await _ref
          .read(biometricServiceProvider)
          .isAvailable();
      final bool biometricEnabled =
          record != null && await settings.biometricEnabled();
      final int timeout = await settings.autoLockTimeoutMinutes();
      final bool screenshots = await settings.screenshotProtection();
      final bool appLockEnabled =
          record != null && await settings.appLockEnabled();
      await ScreenProtectionService().setEnabled(screenshots);
      state = AppLockState(
        ready: true,
        enabled: appLockEnabled,
        locked: appLockEnabled,
        method: record?.method,
        biometricEnabled: biometricEnabled,
        biometricAvailable: biometricAvailable,
        timeoutMinutes: timeout,
        screenshotProtection: screenshots,
        hasRecoveryQuestion: record?.hasRecoveryQuestion ?? false,
        hasRecoveryEmail: record?.hasRecoveryEmail ?? false,
        recoveryEmail: record?.recoveryEmail,
        securityQuestion: record?.securityQuestion,
      );
    } on Object {
      state = const AppLockState(ready: true);
    }
  }

  /// Re-reads the persisted lock after the management screen changes it.
  Future<void> refresh({bool keepUnlocked = true}) async {
    final bool wasUnlocked = state.ready && state.enabled && !state.locked;
    final bool previousEnabled = state.enabled;
    await _initialize();
    if (keepUnlocked && wasUnlocked && state.enabled && previousEnabled) {
      state = state.copyWith(locked: false);
    }
    if (!state.enabled) {
      _clearSessionUnlocks();
    }
  }

  void lockNow() {
    if (!state.enabled) {
      return;
    }
    _clearSessionUnlocks();
    state = state.copyWith(locked: true);
  }

  void onPaused() {
    _pausedAt = DateTime.now();
  }

  void onResumed() {
    final DateTime? pausedAt = _pausedAt;
    _pausedAt = null;
    if (!state.enabled || state.locked || pausedAt == null) {
      return;
    }
    final int timeout = state.timeoutMinutes;
    if (timeout <= 0) {
      lockNow();
      return;
    }
    if (DateTime.now().difference(pausedAt) >= Duration(minutes: timeout)) {
      lockNow();
    }
  }

  /// Verifies the primary secret and unlocks the whole app on success.
  Future<LockVerification> unlockWithSecret(String secret) async {
    final bootstrap = await _ref.read(appBootstrapProvider.future);
    final LockVerification result = await bootstrap.locks.verifyApp(secret);
    if (result.isSuccess) {
      state = state.copyWith(locked: false);
    }
    return result;
  }

  Future<bool> unlockWithBiometric() async {
    if (!state.biometricEnabled) {
      return false;
    }
    final bool ok = await _ref.read(biometricServiceProvider).authenticate();
    if (!ok) {
      return false;
    }
    final bootstrap = await _ref.read(appBootstrapProvider.future);
    final LockRecord? record = await bootstrap.locks.appLock();
    if (record != null) {
      await bootstrap.locks.clearFailures(record);
    }
    state = state.copyWith(locked: false);
    return true;
  }

  /// Recovery verification has already succeeded; unlock the session.
  void unlockAfterRecovery() {
    state = state.copyWith(locked: false);
  }

  /// Used after creating or changing a lock from the management screen.
  Future<void> markEnabled(LockMethod method) async {
    final bootstrap = await _ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setAppLockEnabled(true);
    state = state.copyWith(
      enabled: true,
      locked: false,
      method: method,
      clearMethod: false,
    );
    await refresh(keepUnlocked: true);
  }

  /// Turns app lock on while keeping the existing secret (used by note locks).
  Future<void> enableAppLock() async {
    final bootstrap = await _ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setAppLockEnabled(true);
    await refresh(keepUnlocked: true);
  }

  /// Turns app lock off but keeps the secret so note/category locks still work.
  Future<void> disableAppLock() async {
    final bootstrap = await _ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setAppLockEnabled(false);
    await refresh(keepUnlocked: false);
  }

  Future<void> markDisabled() async {
    final bootstrap = await _ref.read(appBootstrapProvider.future);
    await bootstrap.settings.setAppLockEnabled(false);
    _clearSessionUnlocks();
    state = const AppLockState(ready: true);
    await refresh(keepUnlocked: false);
  }

  void _clearSessionUnlocks() {
    try {
      _ref.read(unlockedNoteIdsProvider.notifier).state = <int>{};
      _ref.read(unlockedCategoryIdsProvider.notifier).state = <int>{};
    } on Object {
      // The providers are always mounted in the running app; this guard keeps
      // controller tests and headless bootstrap safe.
    }
  }
}

final StateNotifierProvider<AppLockController, AppLockState>
appLockControllerProvider =
    StateNotifierProvider<AppLockController, AppLockState>((Ref ref) {
      return AppLockController(ref);
    });
