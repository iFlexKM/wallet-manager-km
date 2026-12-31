import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import '../database/app_database.dart';
import 'receipt_service.dart';

/// Thrown when a backup file is corrupt, missing required data, uses an
/// unsafe archive entry path, or was created by a newer app/database version.
class BackupValidationException implements Exception {
  final String message;
  const BackupValidationException(this.message);

  @override
  String toString() => message;
}

class BackupRestoreResult {
  final bool isArchive;
  final int receiptsRestored;

  const BackupRestoreResult({
    required this.isArchive,
    required this.receiptsRestored,
  });
}

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  static const String manifestEntryName = 'manifest.json';
  static const String databaseEntryName = 'database.sqlite';
  static const List<int> _sqliteMagic = [
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66,
    0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00,
  ];
  static const List<int> _zipMagic = [0x50, 0x4B, 0x03, 0x04];

  /// Returns true if [bytes] start with the standard SQLite 3 file header.
  static bool isSqliteBytes(List<int> bytes) {
    if (bytes.length < _sqliteMagic.length) return false;
    for (int i = 0; i < _sqliteMagic.length; i++) {
      if (bytes[i] != _sqliteMagic[i]) return false;
    }
    return true;
  }

  /// Returns true if [bytes] start with a standard ZIP local file header.
  static bool isZipBytes(List<int> bytes) {
    if (bytes.length < _zipMagic.length) return false;
    for (int i = 0; i < _zipMagic.length; i++) {
      if (bytes[i] != _zipMagic[i]) return false;
    }
    return true;
  }

  /// Validates a backup database or archive schema version against
  /// [currentVersion]. Throws [BackupValidationException] for invalid or
  /// newer-version backups.
  static void validateSchemaVersion(
    int version, {
    int currentVersion = AppConstants.databaseVersion,
  }) {
    if (version < 0) {
      throw const BackupValidationException(
        'This backup file has an invalid schema version and cannot be restored.',
      );
    }
    if (version > currentVersion) {
      throw BackupValidationException(
        'This backup was created by a newer version of Wallet Manager (schema v$version, app supports up to v$currentVersion). Please update the app before restoring.',
      );
    }
  }

  /// Validates that a ZIP archive entry path cannot escape its extraction directory.
  static bool isSafeArchiveEntryPath(String entryName) {
    final normalized = entryName.replaceAll('\\', '/');
    if (normalized.isEmpty || normalized.startsWith('/')) return false;
    if (normalized.contains(':')) return false;
    final segments = normalized.split('/');
    for (final seg in segments) {
      if (seg == '..') return false;
    }
    return true;
  }

  /// Pure helper validating a decoded `manifest.json` string.
  static Map<String, dynamic> validateManifestJson(
    String rawJson, {
    int currentDbVersion = AppConstants.databaseVersion,
    int currentFormatVersion = AppConstants.backupFormatVersion,
  }) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const BackupValidationException(
        'Backup manifest is corrupted and cannot be read.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const BackupValidationException(
        'Backup manifest format is invalid.',
      );
    }

    final formatVersion = decoded['formatVersion'];
    if (formatVersion is int && formatVersion > currentFormatVersion) {
      throw BackupValidationException(
        'This backup format (v$formatVersion) is newer than this app supports (v$currentFormatVersion). Please update the app first.',
      );
    }

    final dbVersion = decoded['dbVersion'];
    if (dbVersion is! int) {
      throw const BackupValidationException(
        'Backup manifest is missing a valid database version.',
      );
    }
    validateSchemaVersion(dbVersion, currentVersion: currentDbVersion);
    return decoded;
  }

  /// Pure helper building a `.wmbak` ZIP archive from database bytes and
  /// receipt file map (`relativePath -> bytes`).
  static Uint8List buildBackupArchiveBytes({
    required Uint8List dbBytes,
    required Map<String, Uint8List> receipts,
    int dbVersion = AppConstants.databaseVersion,
    String appVersion = AppConstants.currentVersion,
    DateTime? createdAt,
  }) {
    if (!isSqliteBytes(dbBytes)) {
      throw const BackupValidationException(
        'Cannot create backup: database file is not a valid SQLite database.',
      );
    }

    final archive = Archive();
    final safeReceipts = <String, Uint8List>{};
    for (final entry in receipts.entries) {
      final rel = entry.key.replaceAll('\\', '/');
      if (isSafeArchiveEntryPath(rel) && rel.startsWith('${ReceiptService.receiptsFolder}/')) {
        safeReceipts[rel] = entry.value;
      }
    }

    final manifest = <String, dynamic>{
      'formatVersion': AppConstants.backupFormatVersion,
      'dbVersion': dbVersion,
      'appVersion': appVersion,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'receiptCount': safeReceipts.length,
    };

    archive.addFile(ArchiveFile.string(manifestEntryName, jsonEncode(manifest)));
    archive.addFile(ArchiveFile.bytes(databaseEntryName, dbBytes));
    for (final entry in safeReceipts.entries) {
      archive.addFile(ArchiveFile.bytes(entry.key, entry.value));
    }

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  /// Pure helper decoding and validating a `.wmbak` ZIP archive.
  static ({
    Map<String, dynamic> manifest,
    Uint8List dbBytes,
    Map<String, Uint8List> receipts,
  }) parseBackupArchiveBytes(
    List<int> archiveBytes, {
    int currentDbVersion = AppConstants.databaseVersion,
    int currentFormatVersion = AppConstants.backupFormatVersion,
  }) {
    if (!isZipBytes(archiveBytes)) {
      throw const BackupValidationException(
        'Selected file is not a valid Wallet Manager backup archive.',
      );
    }

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(archiveBytes);
    } catch (_) {
      throw const BackupValidationException(
        'Backup archive is corrupted or unreadable.',
      );
    }

    Map<String, dynamic>? manifest;
    Uint8List? dbBytes;
    final receipts = <String, Uint8List>{};

    for (final file in archive.files) {
      if (!file.isFile) continue;
      final normalized = file.name.replaceAll('\\', '/');
      if (!isSafeArchiveEntryPath(normalized)) {
        throw const BackupValidationException(
          'Backup archive contains an unsafe file path and was rejected.',
        );
      }

      if (normalized == manifestEntryName) {
        final raw = utf8.decode(file.content);
        manifest = validateManifestJson(
          raw,
          currentDbVersion: currentDbVersion,
          currentFormatVersion: currentFormatVersion,
        );
      } else if (normalized == databaseEntryName) {
        dbBytes = Uint8List.fromList(file.content);
      } else if (normalized.startsWith('${ReceiptService.receiptsFolder}/')) {
        receipts[normalized] = Uint8List.fromList(file.content);
      }
    }

    if (manifest == null) {
      throw const BackupValidationException(
        'Backup archive is missing manifest.json and cannot be verified.',
      );
    }
    if (dbBytes == null || !isSqliteBytes(dbBytes)) {
      throw const BackupValidationException(
        'Backup archive does not contain a valid Wallet Manager database.',
      );
    }

    return (manifest: manifest, dbBytes: dbBytes, receipts: receipts);
  }

  /// Creates a `.wmbak` backup file in temporary storage containing the local
  /// SQLite database, manifest metadata, and all offline receipt photos.
  Future<File> createBackupArchiveFile() async {
    await AppDatabase.instance.checkpointWal();
    final dbPath = await AppDatabase.instance.getDatabasePath();
    final dbFile = File(dbPath);
    if (!await dbFile.exists()) {
      throw const FileSystemException(
        'Local database file not found yet. Add an account or transaction first.',
      );
    }
    final dbBytes = await dbFile.readAsBytes();

    final docsDir = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory(p.join(docsDir.path, ReceiptService.receiptsFolder));
    final receipts = <String, Uint8List>{};
    if (await receiptsDir.exists()) {
      await for (final entity in receiptsDir.list(recursive: false, followLinks: false)) {
        if (entity is File) {
          final name = p.basename(entity.path);
          final relPath = '${ReceiptService.receiptsFolder}/$name';
          try {
            receipts[relPath] = await entity.readAsBytes();
          } catch (e) {
            debugPrint('Skipping unreadable receipt during backup ($name): $e');
          }
        }
      }
    }

    final archiveBytes = buildBackupArchiveBytes(
      dbBytes: dbBytes,
      receipts: receipts,
    );

    final tempDir = await getTemporaryDirectory();
    final outFile = File(
      p.join(
        tempDir.path,
        'wallet_manager_backup_${DateTime.now().millisecondsSinceEpoch}.${AppConstants.backupExtension}',
      ),
    );
    await outFile.writeAsBytes(archiveBytes, flush: true);
    return outFile;
  }

  /// Restores either a new `.wmbak`/`.zip` backup archive (with receipt photos)
  /// or a legacy raw `.sqlite`/`.db` database backup safely.
  Future<BackupRestoreResult> restoreBackupFileSafely(File sourceFile) async {
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Selected backup file does not exist.');
    }

    final length = await sourceFile.length();
    if (length < 16) {
      throw const BackupValidationException(
        'Selected file is empty or too small to be a valid backup.',
      );
    }

    final headerStream = sourceFile.openRead(0, 16);
    final headerBytes = <int>[];
    await for (final chunk in headerStream) {
      headerBytes.addAll(chunk);
    }

    if (isZipBytes(headerBytes)) {
      final bytes = await sourceFile.readAsBytes();
      final parsed = parseBackupArchiveBytes(bytes);

      final tempDir = await Directory.systemTemp.createTemp('wm_restore_');
      try {
        final tempDbFile = File(p.join(tempDir.path, databaseEntryName));
        await tempDbFile.writeAsBytes(parsed.dbBytes, flush: true);

        // Validate schema, tables, user_version, integrity, then swap DB atomically
        await AppDatabase.instance.replaceDatabaseFileSafely(tempDbFile);

        // Restore receipt files into app documents/receipts/
        int restoredReceipts = 0;
        final docsDir = await getApplicationDocumentsDirectory();
        final targetReceiptsDir =
            Directory(p.join(docsDir.path, ReceiptService.receiptsFolder));
        if (parsed.receipts.isNotEmpty && !await targetReceiptsDir.exists()) {
          await targetReceiptsDir.create(recursive: true);
        }

        for (final entry in parsed.receipts.entries) {
          final fileName = p.basename(entry.key);
          if (fileName.isEmpty || fileName == '.' || fileName == '..') continue;
          final targetFile = File(p.join(targetReceiptsDir.path, fileName));
          await targetFile.writeAsBytes(entry.value, flush: true);
          restoredReceipts++;
        }

        return BackupRestoreResult(
          isArchive: true,
          receiptsRestored: restoredReceipts,
        );
      } finally {
        if (await tempDir.exists()) {
          try {
            await tempDir.delete(recursive: true);
          } catch (_) {}
        }
      }
    }

    if (isSqliteBytes(headerBytes)) {
      await AppDatabase.instance.replaceDatabaseFileSafely(sourceFile);
      return const BackupRestoreResult(
        isArchive: false,
        receiptsRestored: 0,
      );
    }

    throw const BackupValidationException(
      'Unsupported or corrupted file. Choose a Wallet Manager backup (.wmbak) or legacy SQLite (.sqlite) file.',
    );
  }
}
