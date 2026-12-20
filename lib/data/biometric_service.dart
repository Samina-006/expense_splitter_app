import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ================= BIOMETRIC STATUS =================

class BiometricStatus {
  final bool supported;
  final bool available;
  final List<BiometricType> biometrics;
  final String message;

  const BiometricStatus({
    required this.supported,
    required this.available,
    required this.biometrics,
    required this.message,
  });
}

// ================= AUTHENTICATION RESULT =================

class BiometricResult {
  final bool success;
  final String message;

  const BiometricResult({required this.success, required this.message});
}

// ================= BIOMETRIC SERVICE =================

class BiometricService {
  final LocalAuthentication auth = LocalAuthentication();

 late final SharedPreferencesAsync preferences = SharedPreferencesAsync();

  bool authenticating = false;

  // ================= PLATFORM CHECK =================

  bool get supportedPlatform {
    if (kIsWeb) return false;

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  // ================= CHECK BIOMETRIC HARDWARE =================

  Future<BiometricStatus> checkStatus() async {
    if (!supportedPlatform) {
      return const BiometricStatus(
        supported: false,

        available: false,

        biometrics: [],

        message:
            'Biometric authentication is unavailable '
            'on this platform. Use a supported mobile device.',
      );
    }

    try {
      final deviceSupported = await auth.isDeviceSupported();

      final canCheck = await auth.canCheckBiometrics;

      if (!deviceSupported || !canCheck) {
        return const BiometricStatus(
          supported: false,

          available: false,

          biometrics: [],

          message:
              'Biometric hardware is not available '
              'on this device.',
        );
      }

      final enrolled = await auth.getAvailableBiometrics();

      if (enrolled.isEmpty) {
        return const BiometricStatus(
          supported: true,

          available: false,

          biometrics: [],

          message:
              'No biometrics are enrolled. '
              'Configure fingerprint or face recognition '
              'in your device settings.',
        );
      }

      return BiometricStatus(
        supported: true,

        available: true,

        biometrics: enrolled,

        message: 'Biometric authentication is available.',
      );
    } catch (_) {
      return const BiometricStatus(
        supported: false,

        available: false,

        biometrics: [],

        message: 'Unable to check biometric availability.',
      );
    }
  }

  // ================= AUTHENTICATE =================

  Future<BiometricResult> authenticate({
    String reason = 'Verify your identity to access Expense Splitter',
  }) async {
    if (authenticating) {
      return const BiometricResult(
        success: false,

        message: 'Authentication is already in progress.',
      );
    }

    authenticating = true;

    try {
      final status = await checkStatus();

      if (!status.available) {
        return BiometricResult(success: false, message: status.message);
      }

      final authenticated = await auth.authenticate(
        localizedReason: reason,

        biometricOnly: true,

        persistAcrossBackgrounding: false,
      );

      return BiometricResult(
        success: authenticated,

        message: authenticated
            ? 'Identity verified successfully.'
            : 'Authentication failed or was cancelled.',
      );
    } on LocalAuthException catch (error) {
      return BiometricResult(
        success: false,

        message:
            'Biometric authentication failed: '
            '${error.code.name}',
      );
    } catch (_) {
      return const BiometricResult(
        success: false,

        message:
            'Unable to authenticate. '
            'Please try again.',
      );
    } finally {
      authenticating = false;
    }
  }

  // ================= USER-SPECIFIC PREFERENCE =================

  String preferenceKey(String userId) {
    return 'biometric_enabled_'
        '${userId.trim().toLowerCase()}';
  }

  Future<bool> isEnabled(String userId) async {
    return await preferences.getBool(preferenceKey(userId)) ?? false;
  }

  Future<void> setEnabled(String userId, bool enabled) async {
    await preferences.setBool(preferenceKey(userId), enabled);
  }


  /// Returns true when the user is allowed to continue. If biometrics
  /// are enabled for this account, a fresh biometric check is mandatory.
  Future<bool> authenticateIfEnabled(
    String userId, {
    required String reason,
  }) async {
    if (!await isEnabled(userId)) return true;
    final result = await authenticate(reason: reason);
    return result.success;
  }

  Future<void> clearPreference(String userId) async {
    await preferences.remove(preferenceKey(userId));
  }

  // ================= BIOMETRIC TYPE NAME =================

  String biometricName(BiometricType type) {
    switch (type) {
      case BiometricType.fingerprint:
        return 'Fingerprint';

      case BiometricType.face:
        return 'Face Recognition';

      case BiometricType.iris:
        return 'Iris Recognition';

      case BiometricType.strong:
        return 'Strong Biometrics';

      case BiometricType.weak:
        return 'Device Biometrics';
    }
  }
}
