import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Salted PBKDF2-HMAC-SHA256 hashing for app, note, and category locks.
///
/// The plan recommends Argon2id or PBKDF2. PBKDF2 is implemented locally with
/// `package:crypto` so no native dependency is required. Secrets and recovery
/// answers are never stored in plaintext.
abstract final class LockHasher {
  /// A balance between resistance to offline guessing and unlock latency on
  /// low-end phones. Every record stores its own count, so this can be raised
  /// for new locks without breaking existing ones.
  static const int defaultIterations = 20000;
  static const int saltBytes = 16;
  static const int keyBytes = 32;

  static final Random _random = Random.secure();

  static String newSalt() {
    final Uint8List bytes = Uint8List(saltBytes);
    for (int i = 0; i < bytes.length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return base64Encode(bytes);
  }

  static String hashSecret(
    String secret, {
    required String salt,
    int iterations = defaultIterations,
  }) {
    return _pbkdf2(utf8.encode(secret), base64Decode(salt), iterations);
  }

  static String hashAnswer(
    String answer, {
    required String salt,
    int iterations = defaultIterations,
  }) {
    final String normalized = normaliseAnswer(answer);
    return _pbkdf2(
      utf8.encode('recovery:$normalized'),
      base64Decode(salt),
      iterations,
    );
  }

  static bool verifyHash(String candidate, String? expected) {
    if (expected == null || expected.isEmpty) {
      return false;
    }
    return constantTimeEquals(candidate, expected);
  }

  static bool constantTimeEquals(String a, String b) {
    final List<int> left = utf8.encode(a);
    final List<int> right = utf8.encode(b);
    if (left.length != right.length) {
      return false;
    }
    int diff = 0;
    for (int i = 0; i < left.length; i++) {
      diff |= left[i] ^ right[i];
    }
    return diff == 0;
  }

  static String normaliseAnswer(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String _pbkdf2(List<int> password, List<int> salt, int iterations) {
    final Hmac hmac = Hmac(sha256, password);
    final List<int> block = <int>[...salt, 0, 0, 0, 1];
    List<int> u = hmac.convert(block).bytes;
    final List<int> output = List<int>.from(u);
    for (int round = 1; round < iterations; round++) {
      u = hmac.convert(u).bytes;
      for (int i = 0; i < output.length; i++) {
        output[i] ^= u[i];
      }
    }
    return base64Encode(output.sublist(0, keyBytes));
  }

  /// Pattern secrets are serialised as "0-1-2-5". Sorting is deliberately not
  /// applied: direction matters, like the original 3×3 pattern lock.
  static String patternSecret(Iterable<int> dots) => dots.join('-');

  static bool isValidPin(String value) {
    return RegExp(r'^\d{4,8}$').hasMatch(value);
  }

  static bool isValidPassword(String value) => value.length >= 4;

  static bool isValidPattern(List<int> dots) {
    if (dots.length < 4) {
      return false;
    }
    return dots.toSet().length == dots.length;
  }

  static String pinStrength(String pin) {
    if (pin.length < 4) {
      return 'Use at least 4 digits.';
    }
    if (pin.length < 6) {
      return 'Add two more digits for a stronger PIN.';
    }
    return 'Your PIN is protected with a salted hash.';
  }

  static String passwordStrength(String password) {
    if (password.length < 4) {
      return 'Use at least 4 characters.';
    }
    int score = 0;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    return switch (score) {
      0 || 1 => 'Weak · add length or mix in numbers.',
      2 || 3 => 'Good · this will be hard to guess.',
      _ => 'Strong · stored only as a salted hash.',
    };
  }
}
