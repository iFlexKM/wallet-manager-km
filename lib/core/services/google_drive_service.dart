import 'dart:io';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import 'backup_service.dart';

/// Structured result returned by Google Sign-In and Drive backup/restore calls
/// so the UI can surface exact failure reasons instead of silent booleans.
class DriveOperationResult<T> {
  final bool success;
  final T? data;
  final bool isCancelled;
  final String? errorCode;
  final String? errorMessage;
  final String? errorDetail;

  const DriveOperationResult._({
    required this.success,
    this.data,
    this.isCancelled = false,
    this.errorCode,
    this.errorMessage,
    this.errorDetail,
  });

  factory DriveOperationResult.ok([T? data]) =>
      DriveOperationResult._(success: true, data: data);

  factory DriveOperationResult.cancelled() => const DriveOperationResult._(
        success: false,
        isCancelled: true,
        errorCode: 'sign_in_canceled',
        errorMessage: 'Google Sign-In was cancelled.',
      );

  factory DriveOperationResult.failure({
    String? code,
    required String message,
    String? detail,
  }) =>
      DriveOperationResult._(
        success: false,
        errorCode: code,
        errorMessage: message,
        errorDetail: detail,
      );
}

class GoogleDriveBackupService {
  static final GoogleDriveBackupService instance = GoogleDriveBackupService._internal();
  GoogleDriveBackupService._internal();

  static const List<String> _requiredScopes = [
    drive.DriveApi.driveAppdataScope,
  ];

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: _requiredScopes,
  );

  GoogleSignInAccount? _currentUser;
  GoogleSignInAccount? get currentUser => _currentUser;

  String? _lastError;
  String? get lastError => _lastError;

  /// Pure helper mapping PlatformException / ApiException / Drive errors into
  /// actionable diagnostics for users and developers (also covered by unit tests).
  static DriveOperationResult<T> classifyError<T>(Object error) {
    final raw = error.toString();
    String? code;
    if (error is PlatformException) {
      code = error.code;
    } else if (error is drive.DetailedApiRequestError) {
      code = 'HTTP_${error.status}';
    }

    final lower = raw.toLowerCase();

    // Android OAuth misconfiguration (ApiException: 10 / DEVELOPER_ERROR)
    if (raw.contains('ApiException: 10') ||
        lower.contains('developer_error') ||
        (code == 'sign_in_failed' && raw.contains(': 10'))) {
      return DriveOperationResult.failure(
        code: 'API_10',
        message:
            'Google Sign-In configuration error (ApiException: 10). Verify the Android OAuth client package name (com.kamlesh.walletmanager) and release SHA-1 fingerprint in Google Cloud Console.',
        detail: raw,
      );
    }

    // Internal / Play Services configuration error (ApiException: 12500)
    if (raw.contains('ApiException: 12500') || lower.contains('sign_in_failed') && raw.contains('12500')) {
      return DriveOperationResult.failure(
        code: 'API_12500',
        message:
            'Google Sign-In failed (ApiException: 12500). Check your OAuth consent screen, support email, and test users in Google Cloud Console.',
        detail: raw,
      );
    }

    // User cancelled sign-in (ApiException: 12501 / sign_in_canceled)
    if (raw.contains('ApiException: 12501') ||
        code == 'sign_in_canceled' ||
        code == 'canceled' ||
        lower.contains('sign_in_canceled')) {
      return DriveOperationResult.cancelled();
    }

    // Network connectivity errors (ApiException: 7 / SocketException)
    if (raw.contains('ApiException: 7') ||
        code == 'network_error' ||
        error is SocketException ||
        lower.contains('network_error') ||
        lower.contains('socketexception') ||
        lower.contains('failed host lookup')) {
      return DriveOperationResult.failure(
        code: 'NETWORK',
        message: 'Network error while contacting Google Services. Check your internet connection and try again.',
        detail: raw,
      );
    }

    // Google Drive API disabled / insufficient permissions (403)
    if (error is drive.DetailedApiRequestError && error.status == 403) {
      return DriveOperationResult.failure(
        code: 'HTTP_403',
        message:
            'Google Drive access denied (HTTP 403). Ensure the Google Drive API is enabled in Google Cloud Console and the Drive AppData permission was approved.',
        detail: raw,
      );
    }

    // Unauthorized / expired OAuth token (401)
    if (error is drive.DetailedApiRequestError && error.status == 401) {
      return DriveOperationResult.failure(
        code: 'HTTP_401',
        message: 'Google session expired (HTTP 401). Disconnect and sign in again.',
        detail: raw,
      );
    }

    // Missing scope / consent declined
    if (lower.contains('insufficient') || lower.contains('scope')) {
      return DriveOperationResult.failure(
        code: 'MISSING_SCOPE',
        message:
            'Required Google Drive AppData permission was not granted. Please allow Drive access when signing in.',
        detail: raw,
      );
    }

    return DriveOperationResult.failure(
      code: code ?? 'UNKNOWN',
      message: error is PlatformException
          ? 'Google Sign-In failed (${error.code}): ${error.message ?? raw}'
          : 'Google Drive operation failed: $raw',
      detail: raw,
    );
  }

  Future<bool> init() async {
    try {
      _googleSignIn.onCurrentUserChanged.listen((account) {
        _currentUser = account;
      });
      _currentUser = await _googleSignIn.signInSilently();
      _lastError = null;
      return _currentUser != null;
    } catch (e) {
      final result = classifyError<GoogleSignInAccount>(e);
      if (!result.isCancelled) {
        _lastError = result.errorMessage;
      }
      debugPrint('Google Drive Silent Sign In error: $e');
      return false;
    }
  }

  Future<DriveOperationResult<GoogleSignInAccount>> signInWithResult() async {
    _lastError = null;
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return DriveOperationResult.cancelled();
      }
      _currentUser = account;

      // Verify Drive appDataFolder scope was actually approved on the consent screen
      final hasScope = await _ensureDriveScope();
      if (!hasScope) {
        const msg =
            'Google Drive AppData permission was declined. Please approve Drive access to back up and restore.';
        _lastError = msg;
        return DriveOperationResult.failure(
          code: 'MISSING_SCOPE',
          message: msg,
        );
      }

      return DriveOperationResult.ok(account);
    } catch (e) {
      final classified = classifyError<GoogleSignInAccount>(e);
      if (!classified.isCancelled) {
        _lastError = classified.errorMessage;
      }
      debugPrint('Google Drive Sign In error: $e');
      return classified;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    final result = await signInWithResult();
    return result.success ? result.data : null;
  }

  Future<bool> _ensureDriveScope() async {
    try {
      final granted = await _googleSignIn.canAccessScopes(_requiredScopes);
      if (granted) return true;
      return await _googleSignIn.requestScopes(_requiredScopes);
    } catch (e) {
      debugPrint('Google Drive scope check error: $e');
      // On older plugin/device combinations where canAccessScopes throws, fall back to authenticatedClient check
      return true;
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      _currentUser = null;
      _lastError = null;
    } catch (e) {
      debugPrint('Google Drive Sign Out error: $e');
    }
  }

  Future<DriveOperationResult<drive.DriveApi>> _getDriveApiResult() async {
    if (_currentUser == null) {
      final signInRes = await signInWithResult();
      if (!signInRes.success) {
        return signInRes.isCancelled
            ? DriveOperationResult.cancelled()
            : DriveOperationResult.failure(
                code: signInRes.errorCode,
                message: signInRes.errorMessage ?? 'Google Sign-In failed.',
                detail: signInRes.errorDetail,
              );
      }
    }

    final hasScope = await _ensureDriveScope();
    if (!hasScope) {
      const msg =
          'Google Drive AppData permission was not granted. Please disconnect, sign in again, and approve Drive access.';
      _lastError = msg;
      return DriveOperationResult.failure(
        code: 'MISSING_SCOPE',
        message: msg,
      );
    }

    final client = await _googleSignIn.authenticatedClient();
    if (client == null) {
      const msg =
          'Could not obtain an authenticated Google Drive client. Please disconnect and sign in again.';
      _lastError = msg;
      return DriveOperationResult.failure(
        code: 'NO_AUTH_CLIENT',
        message: msg,
      );
    }

    return DriveOperationResult.ok(drive.DriveApi(client));
  }

  Future<DriveOperationResult<DateTime>> uploadBackupToDrive() async {
    _lastError = null;
    File? archiveFile;
    try {
      final apiRes = await _getDriveApiResult();
      if (!apiRes.success || apiRes.data == null) {
        return apiRes.isCancelled
            ? DriveOperationResult.cancelled()
            : DriveOperationResult.failure(
                code: apiRes.errorCode,
                message: apiRes.errorMessage ?? 'Could not connect to Google Drive.',
                detail: apiRes.errorDetail,
              );
      }
      final driveApi = apiRes.data!;

      archiveFile = await BackupService.instance.createBackupArchiveFile();

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '${AppConstants.googleDriveBackupArchiveFileName}' and trashed = false",
      );

      final now = DateTime.now();
      final media = drive.Media(archiveFile.openRead(), await archiveFile.length());

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        final existingFileId = fileList.files!.first.id!;
        final driveFile = drive.File()
          ..description = 'Wallet Manager Backup Archive ${now.toIso8601String()}';
        await driveApi.files.update(
          driveFile,
          existingFileId,
          uploadMedia: media,
        );
      } else {
        final driveFile = drive.File()
          ..name = AppConstants.googleDriveBackupArchiveFileName
          ..parents = ['appDataFolder']
          ..description = 'Wallet Manager Backup Archive ${now.toIso8601String()}';

        await driveApi.files.create(
          driveFile,
          uploadMedia: media,
        );
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefLastSyncTime, now.toIso8601String());

      return DriveOperationResult.ok(now);
    } catch (e) {
      final classified = classifyError<DateTime>(e);
      if (!classified.isCancelled) {
        _lastError = classified.errorMessage;
      }
      debugPrint('Google Drive Upload error: $e');
      return classified;
    } finally {
      if (archiveFile != null && await archiveFile.exists()) {
        try {
          await archiveFile.delete();
        } catch (_) {}
      }
    }
  }

  Future<DriveOperationResult<BackupRestoreResult>> restoreBackupFromDrive() async {
    _lastError = null;
    try {
      final apiRes = await _getDriveApiResult();
      if (!apiRes.success || apiRes.data == null) {
        return apiRes.isCancelled
            ? DriveOperationResult.cancelled()
            : DriveOperationResult.failure(
                code: apiRes.errorCode,
                message: apiRes.errorMessage ?? 'Could not connect to Google Drive.',
                detail: apiRes.errorDetail,
              );
      }
      final driveApi = apiRes.data!;

      // Prefer new archive backup (with receipts), fall back to legacy .sqlite
      final archiveList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '${AppConstants.googleDriveBackupArchiveFileName}' and trashed = false",
        orderBy: 'modifiedTime desc',
      );

      drive.File? targetFile =
          (archiveList.files != null && archiveList.files!.isNotEmpty)
              ? archiveList.files!.first
              : null;
      bool isLegacy = false;

      if (targetFile == null) {
        final legacyList = await driveApi.files.list(
          spaces: 'appDataFolder',
          q: "name = '${AppConstants.googleDriveBackupFileName}' and trashed = false",
          orderBy: 'modifiedTime desc',
        );
        if (legacyList.files != null && legacyList.files!.isNotEmpty) {
          targetFile = legacyList.files!.first;
          isLegacy = true;
        }
      }

      if (targetFile == null || targetFile.id == null) {
        const msg =
            'No Wallet Manager backup was found in this Google account\'s Drive AppData folder.';
        _lastError = msg;
        return DriveOperationResult.failure(code: 'NOT_FOUND', message: msg);
      }

      final drive.Media downloaded = await driveApi.files.get(
        targetFile.id!,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final tempDir = await Directory.systemTemp.createTemp('gdrive_restore_');
      try {
        final tempFileName = isLegacy ? 'incoming_backup.sqlite' : 'incoming_backup.wmbak';
        final tempFile = File('${tempDir.path}/$tempFileName');

        final sink = tempFile.openWrite();
        await downloaded.stream.pipe(sink);
        await sink.flush();
        await sink.close();

        final result = await BackupService.instance.restoreBackupFileSafely(tempFile);
        return DriveOperationResult.ok(result);
      } finally {
        if (await tempDir.exists()) {
          try {
            await tempDir.delete(recursive: true);
          } catch (_) {}
        }
      }
    } on BackupValidationException catch (e) {
      _lastError = e.message;
      return DriveOperationResult.failure(
        code: 'INVALID_BACKUP',
        message: e.message,
      );
    } catch (e) {
      final classified = classifyError<BackupRestoreResult>(e);
      if (!classified.isCancelled) {
        _lastError = classified.errorMessage;
      }
      debugPrint('Google Drive Restore error: $e');
      return classified;
    }
  }

  /// Deletes Wallet Manager backups (both `.wmbak` and legacy `.sqlite`) from
  /// Google Drive `appDataFolder`. Returns the count of deleted files.
  Future<DriveOperationResult<int>> deleteBackupFromDrive() async {
    _lastError = null;
    try {
      final apiRes = await _getDriveApiResult();
      if (!apiRes.success || apiRes.data == null) {
        return apiRes.isCancelled
            ? DriveOperationResult.cancelled()
            : DriveOperationResult.failure(
                code: apiRes.errorCode,
                message: apiRes.errorMessage ?? 'Could not connect to Google Drive.',
                detail: apiRes.errorDetail,
              );
      }
      final driveApi = apiRes.data!;

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "(name = '${AppConstants.googleDriveBackupArchiveFileName}' or name = '${AppConstants.googleDriveBackupFileName}') and trashed = false",
        $fields: 'files(id, name)',
      );

      final files = fileList.files ?? const [];
      int deletedCount = 0;
      for (final f in files) {
        final id = f.id;
        if (id == null) continue;
        await driveApi.files.delete(id);
        deletedCount++;
      }

      return DriveOperationResult.ok(deletedCount);
    } catch (e) {
      final classified = classifyError<int>(e);
      if (!classified.isCancelled) {
        _lastError = classified.errorMessage;
      }
      debugPrint('Google Drive Delete error: $e');
      return classified;
    }
  }

  Future<DateTime?> getLastBackupTimestamp() async {
    try {
      if (_currentUser == null) return null;
      final apiRes = await _getDriveApiResult();
      if (!apiRes.success || apiRes.data == null) return null;

      final fileList = await apiRes.data!.files.list(
        spaces: 'appDataFolder',
        q: "(name = '${AppConstants.googleDriveBackupArchiveFileName}' or name = '${AppConstants.googleDriveBackupFileName}') and trashed = false",
        orderBy: 'modifiedTime desc',
        $fields: 'files(id, name, modifiedTime)',
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        return fileList.files!.first.modifiedTime;
      }
      return null;
    } catch (e) {
      final classified = classifyError<DateTime>(e);
      if (!classified.isCancelled) {
        _lastError = classified.errorMessage;
      }
      debugPrint('Get backup timestamp error: $e');
      return null;
    }
  }
}
