import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_manager/core/theme/app_theme.dart';
import 'package:wallet_manager/core/widgets/quiet_ledger_widgets.dart';
import 'package:wallet_manager/features/transactions/models/transaction_model.dart';
import 'package:wallet_manager/features/transactions/widgets/amount_calculator_keypad.dart';
import 'package:wallet_manager/features/transactions/widgets/date_group_header.dart';
import 'package:wallet_manager/features/transactions/widgets/transaction_item_tile.dart';

Widget _wrap360(Widget child, {ThemeData? theme}) {
  return ProviderScope(
    child: MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 800),
          textScaler: TextScaler.linear(1.3),
        ),
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('Quiet Ledger widgets render without overflow at 360px and 1.3x font',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final now = DateTime(2026, 12, 31, 14, 30);
    final longTx = TransactionModel(
      id: 't1',
      type: TransactionType.expense,
      amount: 142850.50,
      dateTime: now,
      accountId: 'a1',
      accountName: 'HDFC Primary Savings Account',
      categoryName: 'Food & Dining Out',
      note: 'Very long dinner note with friends at a restaurant downtown',
      receiptPath: 'receipts/r1.jpg',
      recurringId: 'rec1',
      createdAt: now,
      updatedAt: now,
    );
    final incomeTx = TransactionModel(
      id: 't2',
      type: TransactionType.income,
      amount: 95000,
      dateTime: now,
      accountId: 'a1',
      accountName: 'HDFC Bank',
      categoryName: 'Salary',
      note: 'Monthly salary credit',
      createdAt: now,
      updatedAt: now,
    );
    final transferTx = TransactionModel(
      id: 't3',
      type: TransactionType.transfer,
      amount: 25000,
      dateTime: now,
      accountId: 'a1',
      accountName: 'HDFC Bank',
      toAccountId: 'a2',
      toAccountName: 'Cash Wallet',
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      _wrap360(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LedgerSectionHeader(
                title: 'Recent transactions',
                actionLabel: 'See all',
                onAction: _noop,
              ),
              DateGroupHeader(
                date: now,
                dailyIncome: 95000,
                dailyExpense: 142850.50,
              ),
              LedgerCard(
                child: Column(
                  children: [
                    TransactionItemTile(transaction: longTx),
                    TransactionItemTile(transaction: incomeTx),
                    TransactionItemTile(transaction: transferTx),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AmountCalculatorKeypad(
                initialValue: '1234',
                onChanged: (_) {},
              ),
              const LedgerLoadingState(),
              const LedgerErrorState(
                message: 'Could not load transactions.',
                onRetry: _noop,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('₹'), findsWidgets);
    expect(find.textContaining('−₹1,42,850.50'), findsOneWidget);
    expect(find.textContaining('+₹95,000'), findsOneWidget);
    expect(find.textContaining('⇄ ₹25,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quiet Ledger renders cleanly in dark mode at 360px and 1.3x font',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap360(
        const Padding(
          padding: EdgeInsets.all(AppSpacing.side),
          child: LedgerCard(
            padding: EdgeInsets.all(AppSpacing.md),
            child: LedgerAmountText(
              amount: 1234567,
              symbol: '₹',
              isIncome: true,
            ),
          ),
        ),
        theme: AppTheme.darkTheme,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('+₹12,34,567'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
