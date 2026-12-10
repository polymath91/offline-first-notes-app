import 'package:flutter/foundation.dart';

/// What a lock protects (CLONE_PLAN.md §6.4, F-075..F-077).
enum LockScope {
  app('app'),
  note('note'),
  category('category');

  const LockScope(this.storage);

  final String storage;

  static LockScope fromStorage(String? value) {
    for (final LockScope scope in LockScope.values) {
      if (scope.storage == value) {
        return scope;
      }
    }
    return LockScope.app;
  }
}

/// Secret style used to verify a lock. Biometrics are an additional gate on
/// top of the primary secret and are stored as a preference, not a hash.
enum LockMethod {
  pin('pin', 'PIN'),
  pattern('pattern', 'Pattern'),
  password('password', 'Password'),
  biometric('biometric', 'Biometrics');

  const LockMethod(this.storage, this.label);

  final String storage;
  final String label;

  static LockMethod fromStorage(String? value) {
    for (final LockMethod method in LockMethod.values) {
      if (method.storage == value) {
        return method;
      }
    }
    return LockMethod.pin;
  }

  bool get isSecret => this != LockMethod.biometric;
}

/// A persisted lock row. Secret and recovery answers are stored as salted
/// PBKDF2 hashes; the plaintext never reaches the database.
@immutable
class LockRecord {
  const LockRecord({
    required this.id,
    required this.uuid,
    required this.scope,
    required this.method,
    required this.createdAt,
    required this.updatedAt,
    this.targetId,
    this.secretHash,
    this.salt,
    this.iterations = 0,
    this.recoveryEmail,
    this.securityQuestion,
    this.securityAnswerHash,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  factory LockRecord.fromRow(Map<String, Object?> row) {
    final int created = (row['created_at'] as num?)?.toInt() ?? 0;
    final int updated = (row['updated_at'] as num?)?.toInt() ?? created;
    return LockRecord(
      id: row['id'] as int,
      uuid: row['uuid'] as String? ?? '',
      scope: LockScope.fromStorage(row['scope'] as String?),
      targetId: (row['target_id'] as num?)?.toInt(),
      method: LockMethod.fromStorage(row['method'] as String?),
      secretHash: row['secret_hash'] as String?,
      salt: row['salt'] as String?,
      iterations: (row['iterations'] as num?)?.toInt() ?? 0,
      recoveryEmail: row['recovery_email'] as String?,
      securityQuestion: row['security_question'] as String?,
      securityAnswerHash: row['security_answer_hash'] as String?,
      failedAttempts: (row['failed_attempts'] as num?)?.toInt() ?? 0,
      lockedUntil: (row['locked_until'] as num?)?.toInt(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(created, isUtc: true),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updated, isUtc: true),
    );
  }

  final int id;
  final String uuid;
  final LockScope scope;
  final int? targetId;
  final LockMethod method;
  final String? secretHash;
  final String? salt;
  final int iterations;
  final String? recoveryEmail;
  final String? securityQuestion;
  final String? securityAnswerHash;
  final int failedAttempts;
  final int? lockedUntil;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasRecoveryQuestion =>
      securityQuestion != null && securityQuestion!.trim().isNotEmpty;

  bool get hasRecoveryEmail =>
      recoveryEmail != null && recoveryEmail!.trim().isNotEmpty;

  bool get isLockedOut {
    final int? until = lockedUntil;
    return until != null && until > DateTime.now().millisecondsSinceEpoch;
  }

  Duration get remainingLockout {
    final int? until = lockedUntil;
    if (until == null) {
      return Duration.zero;
    }
    final int remaining = until - DateTime.now().millisecondsSinceEpoch;
    return remaining <= 0 ? Duration.zero : Duration(milliseconds: remaining);
  }
}

enum LockVerifyOutcome { success, failure, lockedOut, missing }

@immutable
class LockVerification {
  const LockVerification({
    required this.outcome,
    this.remainingAttempts = 0,
    this.retryAfter = Duration.zero,
  });

  const LockVerification.success() : this(outcome: LockVerifyOutcome.success);
  const LockVerification.missing() : this(outcome: LockVerifyOutcome.missing);
  const LockVerification.lockedOut(Duration retryAfter)
    : this(outcome: LockVerifyOutcome.lockedOut, retryAfter: retryAfter);

  final LockVerifyOutcome outcome;
  final int remainingAttempts;
  final Duration retryAfter;

  bool get isSuccess => outcome == LockVerifyOutcome.success;
  bool get isLockedOut => outcome == LockVerifyOutcome.lockedOut;
  bool get isMissing => outcome == LockVerifyOutcome.missing;

  String get message {
    return switch (outcome) {
      LockVerifyOutcome.success => 'Unlocked',
      LockVerifyOutcome.missing => 'No lock is configured yet.',
      LockVerifyOutcome.lockedOut =>
        'Too many attempts. Try again in ${_seconds(retryAfter)}s.',
      LockVerifyOutcome.failure =>
        remainingAttempts <= 1
            ? 'Incorrect. One attempt left before a delay.'
            : 'Incorrect. $remainingAttempts attempts left.',
    };
  }

  static int _seconds(Duration value) {
    final int seconds = value.inSeconds;
    return seconds < 1 ? 1 : seconds;
  }
}

/// Recovery methods offered by S-45.
enum RecoveryMethod { securityQuestion, email, removeLock }

/// Immutable state consumed by the app-lock gate.
@immutable
class AppLockState {
  const AppLockState({
    this.ready = false,
    this.enabled = false,
    this.locked = false,
    this.method,
    this.biometricEnabled = false,
    this.biometricAvailable = false,
    this.timeoutMinutes = 1,
    this.screenshotProtection = false,
    this.hasRecoveryQuestion = false,
    this.hasRecoveryEmail = false,
    this.recoveryEmail,
    this.securityQuestion,
  });

  final bool ready;
  final bool enabled;
  final bool locked;
  final LockMethod? method;
  final bool biometricEnabled;
  final bool biometricAvailable;
  final int timeoutMinutes;
  final bool screenshotProtection;
  final bool hasRecoveryQuestion;
  final bool hasRecoveryEmail;
  final String? recoveryEmail;
  final String? securityQuestion;

  AppLockState copyWith({
    bool? ready,
    bool? enabled,
    bool? locked,
    LockMethod? method,
    bool clearMethod = false,
    bool? biometricEnabled,
    bool? biometricAvailable,
    int? timeoutMinutes,
    bool? screenshotProtection,
    bool? hasRecoveryQuestion,
    bool? hasRecoveryEmail,
    String? recoveryEmail,
    String? securityQuestion,
  }) {
    return AppLockState(
      ready: ready ?? this.ready,
      enabled: enabled ?? this.enabled,
      locked: locked ?? this.locked,
      method: clearMethod ? null : (method ?? this.method),
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      timeoutMinutes: timeoutMinutes ?? this.timeoutMinutes,
      screenshotProtection: screenshotProtection ?? this.screenshotProtection,
      hasRecoveryQuestion: hasRecoveryQuestion ?? this.hasRecoveryQuestion,
      hasRecoveryEmail: hasRecoveryEmail ?? this.hasRecoveryEmail,
      recoveryEmail: recoveryEmail ?? this.recoveryEmail,
      securityQuestion: securityQuestion ?? this.securityQuestion,
    );
  }
}
