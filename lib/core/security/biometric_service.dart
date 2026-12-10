import 'package:local_auth/local_auth.dart';

/// Thin wrapper around `local_auth` so the rest of the app never depends on
/// platform exceptions. Biometrics are an additional gate; the PIN, pattern, or
/// password always remains available as a fallback.
class BiometricService {
  BiometricService([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    try {
      final bool supported = await _auth.isDeviceSupported();
      if (!supported) {
        return false;
      }
      final bool canCheck = await _auth.canCheckBiometrics;
      final List<BiometricType> enrolled = await _auth.getAvailableBiometrics();
      return canCheck && enrolled.isNotEmpty;
    } on Object {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Unlock MyNotes',
    bool biometricOnly = false,
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } on Object {
      return false;
    }
  }
}
