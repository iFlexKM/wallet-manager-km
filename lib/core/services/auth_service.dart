import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

/// Pure brute-force lockout policy for passcode entry.
/// Allows 4 wrong tries with no delay; starting at the 5th consecutive failure
/// applies an escalating cooldown capped at 15 minutes.
class PasscodeLockoutPolicy {
  static const int maxFreeAttempts = 4;

  static Duration delayForFailedAttempts(int failedAttempts) {
    if (failedAttempts <= maxFreeAttempts) {
      return Duration.zero;
    }
    const scheduleSeconds = [30, 60, 120, 300, 900];
    final idx = (failedAttempts - (maxFreeAttempts + 1))
        .clamp(0, scheduleSeconds.length - 1);
    return Duration(seconds: scheduleSeconds[idx]);
  }

  static Duration remainingLockout({
    required int? lockoutUntilMs,
    required DateTime now,
  }) {
    if (lockoutUntilMs == null || lockoutUntilMs <= 0) {
      return Duration.zero;
    }
    final remainingMs = lockoutUntilMs - now.millisecondsSinceEpoch;
    if (remainingMs <= 0) return Duration.zero;
    return Duration(milliseconds: remainingMs);
  }

  static String formatRemaining(Duration d) {
    final totalSeconds = (d.inMilliseconds / 1000).ceil();
    if (totalSeconds <= 0) return '0s';
    if (totalSeconds < 60) return '${totalSeconds}s';
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (seconds == 0) return '${minutes}m';
    return '${minutes}m ${seconds}s';
  }
}

class PinVerificationResult {
  final bool success;
  final int failedAttempts;
  final Duration lockoutRemaining;

  const PinVerificationResult({
    required this.success,
    required this.failedAttempts,
    required this.lockoutRemaining,
  });

  bool get isLockedOut => lockoutRemaining > Duration.zero;
}

class AuthService {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _keyPinHash = 'user_pin_hash_v2';
  static const String _keyPinSalt = 'user_pin_salt_v2';
  static const String _keyFailedAttempts = 'pin_failed_attempts_v1';
  static const String _keyLockoutUntilMs = 'pin_lockout_until_ms_v1';
  static const String _legacyPinKey = 'user_pin_hash';

  Future<bool> isBiometricAvailable() async {
    try {
      final canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final canAuthenticate =
          canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics({
    String reason = 'Authenticate to access Wallet Manager',
  }) async {
    try {
      final available = await isBiometricAvailable();
      if (!available) return false;

      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
      if (ok) {
        await resetLockout();
      }
      return ok;
    } on PlatformException catch (_) {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isPasscodeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.prefPasscodeEnabled) ?? false;
  }

  Future<void> setPasscodeEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefPasscodeEnabled, enabled);
  }

  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.prefBiometricEnabled) ?? false;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefBiometricEnabled, enabled);
  }

  String _hashPinWithSalt(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin:$salt');
    return sha256.convert(bytes).toString();
  }

  String _generateSalt([int length = 16]) {
    final random = Random.secure();
    final values = List<int>.generate(length, (i) => random.nextInt(256));
    return base64Url.encode(values);
  }

  Future<void> savePin(String pin) async {
    final normalizedPin = pin.trim();
    final salt = _generateSalt();
    final hash = _hashPinWithSalt(normalizedPin, salt);

    await _secureStorage.write(key: _keyPinSalt, value: salt);
    await _secureStorage.write(key: _keyPinHash, value: hash);
    await resetLockout();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyPinKey);
  }

  Future<int> getFailedPinAttempts() async {
    try {
      final raw = await _secureStorage.read(key: _keyFailedAttempts);
      return int.tryParse(raw ?? '') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<Duration> getRemainingLockoutDuration({DateTime? now}) async {
    try {
      final raw = await _secureStorage.read(key: _keyLockoutUntilMs);
      final untilMs = int.tryParse(raw ?? '');
      return PasscodeLockoutPolicy.remainingLockout(
        lockoutUntilMs: untilMs,
        now: now ?? DateTime.now(),
      );
    } catch (_) {
      return Duration.zero;
    }
  }

  Future<void> resetLockout() async {
    try {
      await _secureStorage.delete(key: _keyFailedAttempts);
      await _secureStorage.delete(key: _keyLockoutUntilMs);
    } catch (_) {}
  }

  Future<PinVerificationResult> recordFailedPinAttempt({DateTime? now}) async {
    final currentTime = now ?? DateTime.now();
    final nextAttempts = await getFailedPinAttempts() + 1;
    final delay = PasscodeLockoutPolicy.delayForFailedAttempts(nextAttempts);
    final lockoutUntilMs = delay > Duration.zero
        ? currentTime.millisecondsSinceEpoch + delay.inMilliseconds
        : 0;

    try {
      await _secureStorage.write(
        key: _keyFailedAttempts,
        value: nextAttempts.toString(),
      );
      if (lockoutUntilMs > 0) {
        await _secureStorage.write(
          key: _keyLockoutUntilMs,
          value: lockoutUntilMs.toString(),
        );
      } else {
        await _secureStorage.delete(key: _keyLockoutUntilMs);
      }
    } catch (_) {}

    return PinVerificationResult(
      success: false,
      failedAttempts: nextAttempts,
      lockoutRemaining: delay,
    );
  }

  Future<bool> verifyPin(String enteredPin) async {
    final normalizedPin = enteredPin.trim();
    final salt = await _secureStorage.read(key: _keyPinSalt);
    final hash = await _secureStorage.read(key: _keyPinHash);

    if (salt != null && hash != null) {
      final calculated = _hashPinWithSalt(normalizedPin, salt);
      return calculated == hash;
    }

    // Backward compatibility migration path for legacy plaintext PIN
    final prefs = await SharedPreferences.getInstance();
    final legacyPin = prefs.getString(_legacyPinKey);
    if (legacyPin != null && legacyPin.isNotEmpty) {
      if (legacyPin == enteredPin) {
        await savePin(enteredPin);
        return true;
      }
    }

    return false;
  }

  /// Verifies [enteredPin] while enforcing persistent escalating lockout delays.
  Future<PinVerificationResult> verifyPinWithLockout(String enteredPin) async {
    final remaining = await getRemainingLockoutDuration();
    if (remaining > Duration.zero) {
      return PinVerificationResult(
        success: false,
        failedAttempts: await getFailedPinAttempts(),
        lockoutRemaining: remaining,
      );
    }

    final ok = await verifyPin(enteredPin);
    if (ok) {
      await resetLockout();
      return const PinVerificationResult(
        success: true,
        failedAttempts: 0,
        lockoutRemaining: Duration.zero,
      );
    }

    return await recordFailedPinAttempt();
  }

  Future<bool> hasPin() async {
    final hash = await _secureStorage.read(key: _keyPinHash);
    if (hash != null && hash.isNotEmpty) return true;

    final prefs = await SharedPreferences.getInstance();
    final legacyPin = prefs.getString(_legacyPinKey);
    return legacyPin != null && legacyPin.isNotEmpty;
  }

  Future<void> clearAll() async {
    try {
      await _secureStorage.delete(key: _keyPinSalt);
      await _secureStorage.delete(key: _keyPinHash);
      await _secureStorage.delete(key: _keyFailedAttempts);
      await _secureStorage.delete(key: _keyLockoutUntilMs);
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyPinKey);
      await prefs.remove(AppConstants.prefPasscodeEnabled);
      await prefs.remove(AppConstants.prefBiometricEnabled);
    } catch (_) {}
  }
}
