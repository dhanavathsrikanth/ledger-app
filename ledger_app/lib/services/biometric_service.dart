import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricService {
  static const String prefKey = 'pref_biometrics';
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(prefKey) ?? false;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefKey, enabled);
  }

  Future<bool> isDeviceSupported() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (_) {
      return false;
    }
  }

  Future<String> getCapabilitySummary() async {
    if (kIsWeb) return 'Available on Android & iOS devices';
    try {
      final supported = await isDeviceSupported();
      if (!supported) return 'No biometrics or device PIN enrolled';
      final enrolled = await _auth.getAvailableBiometrics();
      if (enrolled.isEmpty) return 'Device PIN / Pattern available';
      final names = enrolled.map((b) {
        switch (b) {
          case BiometricType.face:
            return 'Face';
          case BiometricType.fingerprint:
            return 'Fingerprint';
          case BiometricType.iris:
            return 'Iris';
          case BiometricType.strong:
            return 'Strong Biometric';
          case BiometricType.weak:
            return 'Biometric';
        }
      }).toSet();
      return '${names.join(' / ')} ready';
    } catch (_) {
      return 'Biometric check unavailable';
    }
  }

  Future<bool> authenticate({
    String reason = 'Authenticate to unlock your Ledger vault',
  }) async {
    if (kIsWeb) return true;
    try {
      final supported = await isDeviceSupported();
      if (!supported) return false;
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
