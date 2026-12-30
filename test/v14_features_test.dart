import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_manager/core/providers/theme_provider.dart';
import 'package:wallet_manager/core/services/pdf_export_service.dart';
import 'package:wallet_manager/features/goals/models/savings_goal_model.dart';
import 'package:wallet_manager/features/recurring/models/recurring_model.dart';
import 'package:wallet_manager/features/stats/widgets/net_worth_trend_chart.dart';
import 'package:wallet_manager/features/transactions/models/transaction_model.dart';
import 'package:wallet_manager/features/udhaar/models/udhaar_model.dart';

void main() {
  group('RecurringModel.computeNextDueDate', () {
    test('weekly adds exactly 7 days', () {
      final start = DateTime(2026, 3, 25, 9, 0);
      final next = RecurringModel.computeNextDueDate(start, RecurringFrequency.weekly);
      expect(next, DateTime(2026, 4, 1, 9, 0));
    });

    test('monthly clamps month-end dates safely (Jan 31 -> Feb 28)', () {
      final jan31 = DateTime(2026, 1, 31, 10, 30);
      final feb = RecurringModel.computeNextDueDate(jan31, RecurringFrequency.monthly);
      expect(feb, DateTime(2026, 2, 28, 10, 30));
    });

    test('monthly clamps Jan 31 to Feb 29 on leap year', () {
      final jan31 = DateTime(2028, 1, 31, 8, 0);
      final feb = RecurringModel.computeNextDueDate(jan31, RecurringFrequency.monthly);
      expect(feb, DateTime(2028, 2, 29, 8, 0));
    });

    test('yearly handles leap day Feb 29 -> Feb 28', () {
      final leap = DateTime(2028, 2, 29, 12, 0);
      final next = RecurringModel.computeNextDueDate(leap, RecurringFrequency.yearly);
      expect(next, DateTime(2029, 2, 28, 12, 0));
    });
  });

  group('SavingsGoalModel', () {
    test('computes progress, percentage, remaining, and completion', () {
      final now = DateTime.now();
      final goal = SavingsGoalModel(
        id: 'g1',
        title: 'Emergency Fund',
        targetAmount: 10000,
        currentAmount: 3500,
        iconCodePoint: Icons.savings_rounded.codePoint,
        colorValue: 0xFF10B981,
        createdAt: now,
        updatedAt: now,
      );
      expect(goal.progress, closeTo(0.35, 0.0001));
      expect(goal.progressPercent, closeTo(35.0, 0.0001));
      expect(goal.remainingAmount, 6500);
      expect(goal.isCompleted, isFalse);

      final done = goal.copyWith(currentAmount: 12000);
      expect(done.progress, 1.0);
      expect(done.remainingAmount, 0.0);
      expect(done.isCompleted, isTrue);
    });
  });

  group('UdhaarSummary', () {
    test('aggregates pending lent, pending borrowed, and settled totals', () {
      final now = DateTime.now();
      final entries = [
        UdhaarModel(
          id: 'u1',
          type: UdhaarType.lent,
          personName: 'Aarav',
          amount: 2000,
          date: now,
          status: UdhaarStatus.pending,
          createdAt: now,
          updatedAt: now,
        ),
        UdhaarModel(
          id: 'u2',
          type: UdhaarType.borrowed,
          personName: 'Riya',
          amount: 750,
          date: now,
          status: UdhaarStatus.pending,
          createdAt: now,
          updatedAt: now,
        ),
        UdhaarModel(
          id: 'u3',
          type: UdhaarType.lent,
          personName: 'Dev',
          amount: 1000,
          date: now,
          status: UdhaarStatus.settled,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final summary = UdhaarSummary.fromEntries(entries);
      expect(summary.toReceivePending, 2000);
      expect(summary.toPayPending, 750);
      expect(summary.totalSettled, 1000);
      expect(summary.netBalance, 1250);
    });
  });

  group('TransactionModel receipt compatibility', () {
    test('prefers receiptPath and falls back to legacy photoPath', () {
      final now = DateTime.now();
      final legacy = TransactionModel(
        id: 't1',
        type: TransactionType.expense,
        amount: 250,
        dateTime: now,
        accountId: 'a1',
        photoPath: '/old/path.jpg',
        createdAt: now,
        updatedAt: now,
      );
      expect(legacy.effectiveReceiptPath, '/old/path.jpg');
      expect(legacy.hasReceipt, isTrue);

      final modern = legacy.copyWith(receiptPath: 'receipts/abc.jpg');
      expect(modern.effectiveReceiptPath, 'receipts/abc.jpg');
      expect(modern.copyWith(clearReceipt: true).hasReceipt, isFalse);
    });
  });

  group('AppThemePreference', () {
    test('parses storage strings and maps to ThemeMode', () {
      expect(AppThemePreference.fromStorage(null), AppThemePreference.system);
      expect(AppThemePreference.fromStorage('system').themeMode, ThemeMode.system);
      expect(AppThemePreference.fromStorage('light').themeMode, ThemeMode.light);
      expect(AppThemePreference.fromStorage('dark').themeMode, ThemeMode.dark);
    });
  });

  group('PdfExportService', () {
    test('sanitizes currency symbols safely for built-in PDF fonts', () {
      expect(PdfExportService.safeCurrencySymbol('₹'), 'Rs. ');
      expect(PdfExportService.safeCurrencySymbol('€'), 'EUR ');
      expect(PdfExportService.safeCurrencySymbol('£'), 'GBP ');
      expect(PdfExportService.safeCurrencySymbol('\$'), '\$');
    });

    test('generates valid %PDF bytes for populated and empty months', () async {
      final now = DateTime(2026, 12, 15, 14, 30);
      final txs = [
        TransactionModel(
          id: 'p1',
          type: TransactionType.income,
          amount: 50000,
          dateTime: now,
          accountId: 'a1',
          accountName: 'HDFC Bank',
          categoryName: 'Salary',
          note: 'December salary',
          createdAt: now,
          updatedAt: now,
        ),
        TransactionModel(
          id: 'p2',
          type: TransactionType.expense,
          amount: 1200,
          dateTime: now,
          accountId: 'a1',
          accountName: 'HDFC Bank',
          categoryName: 'Food',
          note: 'Dinner • Friends',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final pdfBytes = await PdfExportService.buildMonthlyPdfBytes(
        year: 2026,
        month: 12,
        transactions: txs,
        currencySymbol: '₹',
      );
      expect(pdfBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

      final emptyPdf = await PdfExportService.buildMonthlyPdfBytes(
        year: 2026,
        month: 11,
        transactions: const [],
        currencySymbol: '₹',
      );
      expect(emptyPdf.length, greaterThan(500));
      expect(String.fromCharCodes(emptyPdf.take(5)), '%PDF-');
    });
  });

  group('NetWorthTrendChart.buildMonthlyHistory', () {
    test('returns empty list when transactions are only in current month', () {
      final now = DateTime(2026, 12, 15);
      final txs = [
        TransactionModel(
          id: 'nw1',
          type: TransactionType.income,
          amount: 5000,
          dateTime: now,
          accountId: 'a1',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final points = NetWorthTrendChart.buildMonthlyHistory(
        currentNetWorth: 5000,
        transactions: txs,
        nowOverride: DateTime(2026, 12, 30),
      );
      expect(points, isEmpty);
    });

    test('computes real monthly net worth points across multiple months', () {
      final nov = DateTime(2026, 11, 10);
      final dec = DateTime(2026, 12, 10);
      final txs = [
        TransactionModel(
          id: 'nw2',
          type: TransactionType.income,
          amount: 10000,
          dateTime: nov,
          accountId: 'a1',
          createdAt: nov,
          updatedAt: nov,
        ),
        TransactionModel(
          id: 'nw3',
          type: TransactionType.expense,
          amount: 2000,
          dateTime: dec,
          accountId: 'a1',
          createdAt: dec,
          updatedAt: dec,
        ),
      ];

      final points = NetWorthTrendChart.buildMonthlyHistory(
        currentNetWorth: 8000,
        transactions: txs,
        nowOverride: DateTime(2026, 12, 30),
      );
      expect(points.length, 2);
      expect(points[0].label, 'Nov');
      expect(points[0].value, 10000);
      expect(points[1].label, 'Dec');
      expect(points[1].value, 8000);
    });
  });
}
