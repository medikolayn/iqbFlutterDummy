import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;

enum BiometricType { fingerprint, face, iris, none }

class BiometricResult {
  final bool success;
  final String? errorMessage;
  final BiometricType type;

  const BiometricResult({
    required this.success,
    this.errorMessage,
    required this.type,
  });
}

class BiometricService {
  static final LocalAuthentication _localAuth = LocalAuthentication();

  // Check if biometric authentication is available
  static Future<bool> isAvailable() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } catch (e) {
      return false;
    }
  }

  // Check if device supports biometrics (not necessarily enrolled)
  static Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.isDeviceSupported();
    } catch (e) {
      return false;
    }
  }

  // Get available biometric types
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      final biometrics = await _localAuth.getAvailableBiometrics();
      return biometrics.map((b) {
        switch (b) {
          case BiometricType.fingerprint:
            return BiometricType.fingerprint;
          case BiometricType.face:
            return BiometricType.face;
          case BiometricType.iris:
            return BiometricType.iris;
          default:
            return BiometricType.none;
        }
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // Get primary biometric type for display
  static Future<BiometricType> getPrimaryBiometricType() async {
    final types = await getAvailableBiometrics();
    if (types.contains(BiometricType.face)) return BiometricType.face;
    if (types.contains(BiometricType.fingerprint)) return BiometricType.fingerprint;
    if (types.contains(BiometricType.iris)) return BiometricType.iris;
    return BiometricType.none;
  }

  static String getBiometricName(BiometricType type) {
    switch (type) {
      case BiometricType.face:
        return 'Face ID';
      case BiometricType.fingerprint:
        return 'Parmak İzi';
      case BiometricType.iris:
        return 'İris Tanıma';
      case BiometricType.none:
        return 'Biyometrik';
    }
  }

  static String getBiometricIcon(BiometricType type) {
    switch (type) {
      case BiometricType.face:
        return '🧠'; // Use actual icons in real app
      case BiometricType.fingerprint:
        return '☝️';
      case BiometricType.iris:
        return '👁️';
      case BiometricType.none:
        return '🔐';
    }
  }

  // Authenticate with biometrics
  static Future<BiometricResult> authenticate({
    String reason = 'Kimliğinizi doğrulamak için biyometrik tanıma kullanın.',
    bool useErrorDialogs = true,
    bool stickyAuth = true,
  }) async {
    final primaryType = await getPrimaryBiometricType();

    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          useErrorDialogs: useErrorDialogs,
          stickyAuth: stickyAuth,
          biometricOnly: false, // Allow PIN fallback
          sensitiveTransaction: true,
        ),
      );

      return BiometricResult(
        success: authenticated,
        type: primaryType,
        errorMessage: authenticated ? null : 'Kimlik doğrulama başarısız.',
      );
    } on PlatformException catch (e) {
      String message;
      switch (e.code) {
        case auth_error.notAvailable:
          message = 'Biyometrik doğrulama bu cihazda mevcut değil.';
          break;
        case auth_error.notEnrolled:
          message = 'Biyometrik kayıt bulunamadı. Lütfen önce kaydedin.';
          break;
        case auth_error.lockedOut:
          message = 'Çok fazla yanlış deneme. Lütfen bekleyin.';
          break;
        case auth_error.permanentlyLockedOut:
          message = 'Biyometrik kalıcı olarak kilitlendi. PIN kullanın.';
          break;
        case auth_error.passcodeNotSet:
          message = 'Cihaz şifresi ayarlanmamış.';
          break;
        default:
          message = e.message ?? 'Kimlik doğrulama hatası.';
      }
      return BiometricResult(
        success: false,
        errorMessage: message,
        type: primaryType,
      );
    } catch (e) {
      return BiometricResult(
        success: false,
        errorMessage: 'Beklenmeyen hata: ${e.toString()}',
        type: primaryType,
      );
    }
  }

  // Stop ongoing authentication
  static Future<void> stopAuthentication() async {
    await _localAuth.stopAuthentication();
  }
}