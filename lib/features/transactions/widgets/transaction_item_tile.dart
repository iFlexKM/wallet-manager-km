import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/icon_resolver.dart';
import '../models/transaction_model.dart';

class TransactionItemTile extends StatelessWidget {
  final TransactionModel transaction;
  final String currencySymbol;
  final VoidCallback? onTap;
  final VoidCallback? onReceiptTap;

  const TransactionItemTile({
    super.key,
    required this.transaction,
    this.currencySymbol = '₹',
    this.onTap,
    this.onReceiptTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tx = transaction;
    final isExpense = tx.type == TransactionType.expense;
    final isIncome = tx.type == TransactionType.income;
    final isTransfer = tx.type == TransactionType.transfer;

    final Color amountColor =
        isIncome ? p.income : (isExpense ? p.expense : p.transfer);
    final Color badgeColor = isTransfer
        ? p.transfer
        : (tx.categoryColorValue != null
            ? Color(tx.categoryColorValue!)
            : amountColor);

    final IconData iconData = isTransfer
        ? Icons.swap_horiz_rounded
        : (tx.isModifiedBalanceAdjustment
            ? Icons.tune_rounded
            : IconResolver.resolve(
                tx.categoryIconCodePoint,
                fallback: isIncome
                    ? Icons.arrow_downward_rounded
                    : Icons.receipt_long_rounded,
              ));

    final String title = isTransfer
        ? '${tx.accountName ?? 'Account'} → ${tx.toAccountName ?? 'Account'}'
        : (tx.note != null && tx.note!.trim().isNotEmpty
            ? tx.note!.split('\n').first.trim()
            : (tx.categoryName ??
                (tx.isModifiedBalanceAdjustment
                    ? 'Balance Adjustment'
                    : tx.type.displayName)));

    final String subtitleCategory = isTransfer
        ? 'Transfer'
        : (tx.categoryName ??
            (tx.isModifiedBalanceAdjustment ? 'Adjustment' : tx.type.displayName));
    final String accountLabel = tx.accountName ?? 'Account';
    final String timeLabel = DateFormatters.formatTime(tx.dateTime);
    final String amountPrefix = isIncome ? '+' : (isExpense ? '-' : '');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: p.isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(iconData, color: badgeColor, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body(
                              p.textPrimary,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (tx.hasReceipt) ...[
                          const SizedBox(width: AppSpacing.xs),
                          GestureDetector(
                            onTap: onReceiptTap,
                            child: Icon(
                              Icons.receipt_long_rounded,
                              size: 14,
                              color: p.accent,
                            ),
                          ),
                        ],
                        if (tx.isRecurring) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            Icons.repeat_rounded,
                            size: 14,
                            color: p.textMuted,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '$subtitleCategory • $accountLabel • $timeLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(
                        p.textSecondary.withValues(alpha: 0.85),
                        weight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '$amountPrefix${CurrencyFormatter.format(tx.amount, symbol: currencySymbol)}',
                style: AppTypography.body(
                  amountColor,
                  weight: FontWeight.w700,
                  tabular: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
