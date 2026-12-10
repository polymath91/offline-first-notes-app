import 'package:flutter/services.dart';

/// Applies the Android screenshot policy and clears it when protection is off.
/// Other platforms record the preference and ignore the platform call.
class ScreenProtectionService {
  static const MethodChannel _channel = MethodChannel('mynotes/security');

  Future<void> setEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<bool>('setSecure', enabled);
    } on MissingPluginException {
      // Desktop and test targets do not register the Android channel.
    } on PlatformException {
      // A protection failure must never block unlocking the library.
    }
  }
}
