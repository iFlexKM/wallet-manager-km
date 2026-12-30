import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:wallet_manager/core/services/google_drive_service.dart';

void main() {
  group('GoogleDriveBackupService.classifyError', () {
    test('detects ApiException 10 (SHA-1 / package mismatch)', () {
      final err = PlatformException(
        code: 'sign_in_failed',
        message: 'com.google.android.gms.common.api.ApiException: 10: ',
      );
      final res = GoogleDriveBackupService.classifyError(err);
      expect(res.success, isFalse);
      expect(res.isCancelled, isFalse);
      expect(res.errorCode, 'API_10');
      expect(res.errorMessage, contains('SHA-1'));
      expect(res.errorMessage, contains('com.kamlesh.walletmanager'));
    });

    test('detects ApiException 12500 (OAuth consent screen / config)', () {
      final err = PlatformException(
        code: 'sign_in_failed',
        message: 'com.google.android.gms.common.api.ApiException: 12500: ',
      );
      final res = GoogleDriveBackupService.classifyError(err);
      expect(res.success, isFalse);
      expect(res.errorCode, 'API_12500');
      expect(res.errorMessage, contains('consent screen'));
    });

    test('detects user cancellation (sign_in_canceled / 12501)', () {
      final cancelled = PlatformException(code: 'sign_in_canceled');
      final res1 = GoogleDriveBackupService.classifyError(cancelled);
      expect(res1.isCancelled, isTrue);

      final api12501 = PlatformException(
        code: 'sign_in_failed',
        message: 'ApiException: 12501: ',
      );
      final res2 = GoogleDriveBackupService.classifyError(api12501);
      expect(res2.isCancelled, isTrue);
    });

    test('detects network failures (ApiException 7 / SocketException)', () {
      final net = PlatformException(
        code: 'network_error',
        message: 'ApiException: 7: ',
      );
      expect(GoogleDriveBackupService.classifyError(net).errorCode, 'NETWORK');
      expect(
        GoogleDriveBackupService.classifyError(const SocketException('offline')).errorCode,
        'NETWORK',
      );
    });

    test('detects HTTP 403 and HTTP 401 Drive API errors', () {
      final e403 = drive.DetailedApiRequestError(403, 'Drive API disabled');
      final r403 = GoogleDriveBackupService.classifyError(e403);
      expect(r403.errorCode, 'HTTP_403');
      expect(r403.errorMessage, contains('Google Drive API'));

      final e401 = drive.DetailedApiRequestError(401, 'Unauthorized');
      final r401 = GoogleDriveBackupService.classifyError(e401);
      expect(r401.errorCode, 'HTTP_401');
    });

    test('detects missing scope errors', () {
      final res = GoogleDriveBackupService.classifyError(
        Exception('Insufficient Permission: scope not granted'),
      );
      expect(res.errorCode, 'MISSING_SCOPE');
    });
  });
}
