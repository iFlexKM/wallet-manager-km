import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_manager/features/auth/services/firebase_auth_service.dart';

void main() {
  group('FirebaseAuthService validators', () {
    test('validates name correctly', () {
      expect(FirebaseAuthService.validateName(''), isNotNull);
      expect(FirebaseAuthService.validateName('A'), isNotNull);
      expect(FirebaseAuthService.validateName('Kamlesh'), isNull);
    });

    test('validates email correctly', () {
      expect(FirebaseAuthService.validateEmail(''), isNotNull);
      expect(FirebaseAuthService.validateEmail('not-an-email'), isNotNull);
      expect(FirebaseAuthService.validateEmail('user@example.com'), isNull);
    });

    test('validates password length correctly', () {
      expect(FirebaseAuthService.validatePassword(''), isNotNull);
      expect(FirebaseAuthService.validatePassword('12345'), isNotNull);
      expect(FirebaseAuthService.validatePassword('123456'), isNull);
    });
  });

  group('FirebaseAuthService.mapError', () {
    test('maps common FirebaseAuthException codes to clear messages', () {
      expect(
        FirebaseAuthService.mapError(FirebaseAuthException(code: 'invalid-credential'))
            .errorMessage,
        contains('Invalid email or password'),
      );
      expect(
        FirebaseAuthService.mapError(FirebaseAuthException(code: 'email-already-in-use'))
            .errorMessage,
        contains('already exists'),
      );
      expect(
        FirebaseAuthService.mapError(FirebaseAuthException(code: 'weak-password'))
            .errorMessage,
        contains('at least 6 characters'),
      );
      expect(
        FirebaseAuthService.mapError(FirebaseAuthException(code: 'network-request-failed'))
            .errorMessage,
        contains('internet connection'),
      );
    });

    test('maps Google Sign-In PlatformException and SocketException', () {
      final cancelled = PlatformException(code: 'sign_in_canceled');
      expect(FirebaseAuthService.mapError(cancelled).isCancelled, isTrue);

      final api10 = PlatformException(
        code: 'sign_in_failed',
        message: 'ApiException: 10: ',
      );
      expect(FirebaseAuthService.mapError(api10).errorCode, 'API_10');
      expect(
        FirebaseAuthService.mapError(api10).errorMessage,
        contains('com.kamlesh.walletmanager'),
      );

      expect(
        FirebaseAuthService.mapError(const SocketException('offline')).errorCode,
        'NETWORK',
      );
    });
  });
}
