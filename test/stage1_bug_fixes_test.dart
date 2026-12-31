import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_manager/core/constants/app_constants.dart';
import 'package:wallet_manager/core/services/auth_service.dart';
import 'package:wallet_manager/core/services/backup_service.dart';
import 'package:wallet_manager/features/recurring/models/recurring_model.dart';
import 'package:wallet_manager/features/recurring/providers/recurring_provider.dart';
import 'package:wallet_manager/features/transactions/models/transaction_model.dart';

Uint8List _fakeSqliteBytes() {
  final magic = utf8.encode('SQLite format 3\x00');
  final bytes = Uint8List(64);
  bytes.setRange(0, magic.length, magic);
  return bytes;
}

void main() {
  group('Recurring auto-log concurrency & anchor day preservation', () {
    test('RecurringAutoLogCoordinator prevents concurrent runs', () async {
      final coordinator = RecurringAutoLogCoordinator();
      final completer = Completer<int>();
      int callCount = 0;

      final firstRun = coordinator.run(() async {
        callCount++;
        return completer.future;
      });
      final secondRun = await coordinator.run(() async {
        callCount++;
        return 99;
      });

      expect(coordinator.isRunning, isTrue);
      expect(secondRun, 0);
      expect(callCount, 1);

      completer.complete(3);
      expect(await firstRun, 3);
      expect(coordinator.isRunning, isFalse);

      // Next sequential run succeeds
      final thirdRun = await coordinator.run(() async {
        callCount++;
        return 1;
      });
      expect(thirdRun, 1);
      expect(callCount, 2);
    });

    test('monthly recurring preserves 31st day using startDate (31 Jan -> 28 Feb -> 31 Mar -> 30 Apr -> 31 May)', () {
      final start = DateTime(2026, 1, 31, 9, 0);
      final feb = RecurringModel.computeNextDueDate(
        start,
        RecurringFrequency.monthly,
        startDate: start,
      );
      final mar = RecurringModel.computeNextDueDate(
        feb,
        RecurringFrequency.monthly,
        startDate: start,
      );
      final apr = RecurringModel.computeNextDueDate(
        mar,
        RecurringFrequency.monthly,
        startDate: start,
      );
      final may = RecurringModel.computeNextDueDate(
        apr,
        RecurringFrequency.monthly,
        startDate: start,
      );

      expect(feb, DateTime(2026, 2, 28, 9, 0));
      expect(mar, DateTime(2026, 3, 31, 9, 0));
      expect(apr, DateTime(2026, 4, 30, 9, 0));
      expect(may, DateTime(2026, 5, 31, 9, 0));
    });

    test('yearly recurring preserves Feb 29 leap-day anchor using startDate', () {
      final start = DateTime(2028, 2, 29, 10, 0);
      var cursor = start;
      final dates = <DateTime>[];
      for (int i = 0; i < 4; i++) {
        cursor = RecurringModel.computeNextDueDate(
          cursor,
          RecurringFrequency.yearly,
          startDate: start,
        );
        dates.add(cursor);
      }

      expect(dates[0], DateTime(2029, 2, 28, 10, 0));
      expect(dates[1], DateTime(2030, 2, 28, 10, 0));
      expect(dates[2], DateTime(2031, 2, 28, 10, 0));
      expect(dates[3], DateTime(2032, 2, 29, 10, 0));
    });

    test('computePendingOccurrences catches up using startDate anchor day', () {
      final start = DateTime(2026, 1, 31, 8, 0);
      final rule = RecurringModel(
        id: 'r1',
        title: 'Rent',
        type: TransactionType.expense,
        amount: 12000,
        accountId: 'acc_1',
        frequency: RecurringFrequency.monthly,
        startDate: start,
        nextDueDate: start,
        autoLog: true,
        createdAt: start,
        updatedAt: start,
      );

      final result = computePendingOccurrences(rule, DateTime(2026, 4, 5));
      expect(result.dueDates, [
        DateTime(2026, 1, 31, 8, 0),
        DateTime(2026, 2, 28, 8, 0),
        DateTime(2026, 3, 31, 8, 0),
      ]);
      expect(result.nextDueDate, DateTime(2026, 4, 30, 8, 0));
    });
  });

  group('BackupService archive validation & receipts', () {
    test('round-trips .wmbak archive with database bytes and receipt photos', () {
      final dbBytes = _fakeSqliteBytes();
      final receiptBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
      final archiveBytes = BackupService.buildBackupArchiveBytes(
        dbBytes: dbBytes,
        receipts: {'receipts/bill_1.jpg': receiptBytes},
        dbVersion: AppConstants.databaseVersion,
        createdAt: DateTime(2026, 12, 31, 10, 0),
      );

      expect(BackupService.isZipBytes(archiveBytes), isTrue);
      final parsed = BackupService.parseBackupArchiveBytes(archiveBytes);
      expect(parsed.manifest['dbVersion'], AppConstants.databaseVersion);
      expect(parsed.manifest['receiptCount'], 1);
      expect(parsed.dbBytes, dbBytes);
      expect(parsed.receipts['receipts/bill_1.jpg'], receiptBytes);
    });

    test('rejects newer database schema version and newer format version', () {
      expect(
        () => BackupService.validateSchemaVersion(AppConstants.databaseVersion + 1),
        throwsA(isA<BackupValidationException>()),
      );

      final futureManifest = jsonEncode({
        'formatVersion': AppConstants.backupFormatVersion,
        'dbVersion': AppConstants.databaseVersion + 2,
      });
      expect(
        () => BackupService.validateManifestJson(futureManifest),
        throwsA(isA<BackupValidationException>()),
      );

      final futureFormat = jsonEncode({
        'formatVersion': AppConstants.backupFormatVersion + 1,
        'dbVersion': AppConstants.databaseVersion,
      });
      expect(
        () => BackupService.validateManifestJson(futureFormat),
        throwsA(isA<BackupValidationException>()),
      );
    });

    test('rejects invalid bytes, missing manifest, and path-traversal entries', () {
      expect(
        () => BackupService.parseBackupArchiveBytes(utf8.encode('not a backup')),
        throwsA(isA<BackupValidationException>()),
      );

      // Unsafe paths rejected
      expect(BackupService.isSafeArchiveEntryPath('../evil.txt'), isFalse);
      expect(BackupService.isSafeArchiveEntryPath('receipts/../../etc/passwd'), isFalse);
      expect(BackupService.isSafeArchiveEntryPath('/abs/path.jpg'), isFalse);
      expect(BackupService.isSafeArchiveEntryPath('receipts/ok.jpg'), isTrue);

      // Archive missing manifest
      final noManifest = Archive()
        ..addFile(ArchiveFile.bytes('database.sqlite', _fakeSqliteBytes()));
      final noManifestBytes = ZipEncoder().encode(noManifest);
      expect(
        () => BackupService.parseBackupArchiveBytes(noManifestBytes),
        throwsA(isA<BackupValidationException>()),
      );

      // Archive containing traversal path
      final evil = Archive()
        ..addFile(
          ArchiveFile.string(
            'manifest.json',
            jsonEncode({
              'formatVersion': AppConstants.backupFormatVersion,
              'dbVersion': AppConstants.databaseVersion,
            }),
          ),
        )
        ..addFile(ArchiveFile.bytes('database.sqlite', _fakeSqliteBytes()))
        ..addFile(ArchiveFile.bytes('../outside.jpg', [1, 2, 3]));
      final evilBytes = ZipEncoder().encode(evil);
      expect(
        () => BackupService.parseBackupArchiveBytes(evilBytes),
        throwsA(isA<BackupValidationException>()),
      );
    });
  });

  group('PasscodeLockoutPolicy', () {
    test('applies escalating delay after 5 wrong tries and caps at 15m', () {
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(1), Duration.zero);
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(4), Duration.zero);
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(5), const Duration(seconds: 30));
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(6), const Duration(seconds: 60));
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(7), const Duration(seconds: 120));
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(8), const Duration(seconds: 300));
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(9), const Duration(seconds: 900));
      expect(PasscodeLockoutPolicy.delayForFailedAttempts(15), const Duration(seconds: 900));
    });

    test('computes and formats remaining lockout across restart timestamp', () {
      final now = DateTime(2026, 12, 31, 12, 0, 0);
      final untilMs = now.add(const Duration(seconds: 95)).millisecondsSinceEpoch;
      final remaining = PasscodeLockoutPolicy.remainingLockout(
        lockoutUntilMs: untilMs,
        now: now,
      );
      expect(remaining, const Duration(seconds: 95));
      expect(PasscodeLockoutPolicy.formatRemaining(remaining), '1m 35s');

      final expired = PasscodeLockoutPolicy.remainingLockout(
        lockoutUntilMs: now.subtract(const Duration(seconds: 1)).millisecondsSinceEpoch,
        now: now,
      );
      expect(expired, Duration.zero);
    });
  });
}
