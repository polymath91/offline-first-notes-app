import 'dart:math';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/security/lock_hasher.dart';
import '../../core/security/lock_models.dart';

/// Read/write access to the `locks` table and the per-note/per-category lock
/// flags. A single app secret protects all scopes: note and category rows store
/// the app lock id, so changing the app secret updates every gate at once.
class LockRepository {
  LockRepository(this._db);

  final Database _db;

  static const int maxAttempts = 5;
  static const Duration _baseDelay = Duration(seconds: 30);
  static const Duration _maxDelay = Duration(minutes: 30);

  Future<LockRecord?> appLock() {
    return _query(LockScope.app, null);
  }

  Future<bool> hasAppLock() async => await appLock() != null;

  Future<LockRecord?> _query(LockScope scope, int? targetId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'locks',
      where:
          'scope = ? AND ${targetId == null ? 'target_id IS NULL' : 'target_id = ?'}',
      whereArgs: <Object?>[scope.storage, ?targetId],
      limit: 1,
    );
    return rows.isEmpty ? null : LockRecord.fromRow(rows.first);
  }

  Future<LockRecord> createAppLock({
    required LockMethod method,
    required String secret,
    String? recoveryEmail,
    String? securityQuestion,
    String? securityAnswer,
  }) async {
    if (!method.isSecret) {
      throw ArgumentError.value(
        method,
        'method',
        'Choose a PIN, pattern, or password',
      );
    }
    final String salt = LockHasher.newSalt();
    final String hash = LockHasher.hashSecret(secret, salt: salt);
    final String? answerHash =
        securityQuestion != null &&
            securityQuestion.trim().isNotEmpty &&
            securityAnswer != null &&
            securityAnswer.trim().isNotEmpty
        ? LockHasher.hashAnswer(securityAnswer, salt: salt)
        : null;
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final Map<String, Object?> values = <String, Object?>{
      'uuid': const Uuid().v4(),
      'scope': LockScope.app.storage,
      'target_id': null,
      'method': method.storage,
      'secret_hash': hash,
      'salt': salt,
      'iterations': LockHasher.defaultIterations,
      'recovery_email': _clean(recoveryEmail),
      'security_question': _clean(securityQuestion),
      'security_answer_hash': answerHash,
      'failed_attempts': 0,
      'locked_until': null,
      'created_at': now,
      'updated_at': now,
    };
    final LockRecord? existing = await appLock();
    if (existing != null) {
      values.remove('uuid');
      values['created_at'] = existing.createdAt.millisecondsSinceEpoch;
      await _db.update(
        'locks',
        values,
        where: 'id = ?',
        whereArgs: <Object?>[existing.id],
      );
      return (await appLock())!;
    }
    final int id = await _db.insert('locks', values);
    return (await _db.query(
      'locks',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    )).map(LockRecord.fromRow).first;
  }

  Future<void> updateSecret(
    LockMethod method,
    String secret, {
    LockRecord? record,
  }) async {
    final LockRecord? target = record ?? await appLock();
    if (target == null) {
      throw StateError('No app lock is configured.');
    }
    final String salt = target.salt ?? LockHasher.newSalt();
    await _db.update(
      'locks',
      <String, Object?>{
        'method': method.storage,
        'secret_hash': LockHasher.hashSecret(secret, salt: salt),
        'salt': salt,
        'iterations': LockHasher.defaultIterations,
        'failed_attempts': 0,
        'locked_until': null,
        'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[target.id],
    );
  }

  Future<void> updateRecovery({
    String? email,
    String? question,
    String? answer,
    bool clearEmail = false,
    bool clearQuestion = false,
  }) async {
    final LockRecord? target = await appLock();
    if (target == null) {
      throw StateError('No app lock is configured.');
    }
    final String salt = target.salt ?? LockHasher.newSalt();
    final Map<String, Object?> values = <String, Object?>{
      'salt': salt,
      'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
    };
    if (clearEmail) {
      values['recovery_email'] = null;
    } else if (email != null) {
      values['recovery_email'] = _clean(email);
    }
    if (clearQuestion) {
      values['security_question'] = null;
      values['security_answer_hash'] = null;
    } else {
      if (question != null) {
        values['security_question'] = _clean(question);
      }
      if (answer != null && answer.trim().isNotEmpty) {
        values['security_answer_hash'] = LockHasher.hashAnswer(
          answer,
          salt: salt,
          iterations: target.iterations <= 0
              ? LockHasher.defaultIterations
              : target.iterations,
        );
      }
    }
    await _db.update(
      'locks',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[target.id],
    );
  }

  /// Verifies the primary secret and applies exponential lockout throttling.
  Future<LockVerification> verifyApp(String secret) async {
    final LockRecord? lock = await appLock();
    if (lock == null) {
      return const LockVerification.missing();
    }
    return verifyRecord(lock, secret);
  }

  Future<LockVerification> verifyRecord(LockRecord lock, String secret) async {
    final int now = DateTime.now().millisecondsSinceEpoch;
    if (lock.lockedUntil != null && lock.lockedUntil! > now) {
      return LockVerification.lockedOut(lock.remainingLockout);
    }
    final String candidate = LockHasher.hashSecret(
      secret,
      salt: lock.salt ?? '',
      iterations: lock.iterations <= 0
          ? LockHasher.defaultIterations
          : lock.iterations,
    );
    if (LockHasher.verifyHash(candidate, lock.secretHash)) {
      await _db.update(
        'locks',
        <String, Object?>{
          'failed_attempts': 0,
          'locked_until': null,
          'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[lock.id],
      );
      return const LockVerification.success();
    }
    return _registerFailure(lock);
  }

  Future<LockVerification> verifySecurityAnswer(
    LockRecord lock,
    String answer,
  ) async {
    if (!lock.hasRecoveryQuestion) {
      return const LockVerification.missing();
    }
    final int now = DateTime.now().millisecondsSinceEpoch;
    if (lock.lockedUntil != null && lock.lockedUntil! > now) {
      return LockVerification.lockedOut(lock.remainingLockout);
    }
    final String candidate = LockHasher.hashAnswer(
      answer,
      salt: lock.salt ?? '',
      iterations: lock.iterations <= 0
          ? LockHasher.defaultIterations
          : lock.iterations,
    );
    if (LockHasher.verifyHash(candidate, lock.securityAnswerHash)) {
      await _db.update(
        'locks',
        <String, Object?>{
          'failed_attempts': 0,
          'locked_until': null,
          'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[lock.id],
      );
      return const LockVerification.success();
    }
    return _registerFailure(lock);
  }

  Future<LockVerification> _registerFailure(LockRecord lock) async {
    final int attempts = lock.failedAttempts + 1;
    final bool lockout = attempts >= maxAttempts;
    Duration retryAfter = Duration.zero;
    int? until;
    if (lockout) {
      final int over = attempts - maxAttempts;
      final int multiplier = min(1 << min(over, 6), 64);
      retryAfter = Duration(
        milliseconds: min(
          _baseDelay.inMilliseconds * multiplier,
          _maxDelay.inMilliseconds,
        ),
      );
      until = DateTime.now().add(retryAfter).millisecondsSinceEpoch;
    }
    await _db.update(
      'locks',
      <String, Object?>{
        'failed_attempts': attempts,
        'locked_until': until,
        'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[lock.id],
    );
    if (lockout) {
      return LockVerification.lockedOut(retryAfter);
    }
    return LockVerification(
      outcome: LockVerifyOutcome.failure,
      remainingAttempts: maxAttempts - attempts,
    );
  }

  /// Clears lockout after a successful biometric check or recovery reset.
  Future<void> clearFailures(LockRecord lock) async {
    await _db.update(
      'locks',
      <String, Object?>{
        'failed_attempts': 0,
        'locked_until': null,
        'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[lock.id],
    );
  }

  Future<void> setNoteLocked(int noteId, bool locked) async {
    if (!locked) {
      await _db.update(
        'notes',
        <String, Object?>{'locked': 0, 'lock_id': null},
        where: 'id = ?',
        whereArgs: <Object?>[noteId],
      );
      return;
    }
    final LockRecord? app = await appLock();
    if (app == null) {
      throw StateError('Set up app lock before locking a note.');
    }
    await _db.update(
      'notes',
      <String, Object?>{'locked': 1, 'lock_id': app.id},
      where: 'id = ?',
      whereArgs: <Object?>[noteId],
    );
  }

  Future<void> setCategoryLocked(int categoryId, bool locked) async {
    if (!locked) {
      await _db.update(
        'categories',
        <String, Object?>{'lock_id': null},
        where: 'id = ?',
        whereArgs: <Object?>[categoryId],
      );
      return;
    }
    final LockRecord? app = await appLock();
    if (app == null) {
      throw StateError('Set up app lock before locking a category.');
    }
    await _db.update(
      'categories',
      <String, Object?>{'lock_id': app.id},
      where: 'id = ?',
      whereArgs: <Object?>[categoryId],
    );
  }

  Future<Set<int>> lockedCategoryIds() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'categories',
      columns: <String>['id'],
      where: 'lock_id IS NOT NULL AND deleted_at IS NULL',
    );
    return rows.map((Map<String, Object?> row) => row['id'] as int).toSet();
  }

  Future<Set<int>> lockedNoteIds() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'notes',
      columns: <String>['id'],
      where: 'locked = 1 AND deleted_at IS NULL',
    );
    return rows.map((Map<String, Object?> row) => row['id'] as int).toSet();
  }

  /// Removes the app secret and unlocks every dependent note/category. The
  /// notes and categories themselves are kept.
  Future<void> removeAppLock() async {
    await _db.transaction((Transaction txn) async {
      await txn.update('notes', <String, Object?>{
        'locked': 0,
        'lock_id': null,
      });
      await txn.update('categories', <String, Object?>{'lock_id': null});
      await txn.delete('locks');
    });
  }

  static String? _clean(String? value) {
    final String trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
