import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../../core/widgets/quiet_ledger_widgets.dart';
import '../models/transaction_model.dart';

/// Quiet Ledger hairline row for transactions. Uses sign/icon + color so
/// transaction type is never conveyed by color alone.
class TransactionItemTile extends StatelessWidget {
  final TransactionModel transaction;
  final String currencySymbol;
  final bool hideAmount;
  final VoidCallback? onTap;
  final VoidCallback? onReceiptTap;

  const TransactionItemTile({
    super.key,
    required this.transaction,
    this.currencySymbol = '₹',
    this.hideAmount = false,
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

    final IconData iconData = isTransfer
        ? Icons.swap_horiz_rounded
        : (tx.isModifiedBalanceAdjustment
            ? Icons.tune_rounded
            : IconResolver.resolve(
                tx.categoryIconCodePoint,
                fallback: isIncome
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded,
              ));

    final Color iconColor = isIncome
        ? p.income
        : (isTransfer ? p.transfer : p.textSecondary);

    final String title = isTransfer
        ? '${tx.accountName ?? 'Account'} → ${tx.toAccountName ?? 'Account'}'
        : (tx.note != null && tx.note!.trim().isNotEmpty
            ? tx.note!.split('\n').first.trim()
            : (tx.categoryName ??
                (tx.isModifiedBalanceAdjustment
                    ? 'Balance adjustment'
                    : tx.type.displayName)));

    final String subtitleCategory = isTransfer
        ? 'Transfer'
        : (tx.categoryName ??
            (tx.isModifiedBalanceAdjustment ? 'Adjustment' : tx.type.displayName));
    final String accountLabel = tx.accountName ?? 'Account';
    final String timeLabel = DateFormatters.formatTime(tx.dateTime);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(iconData, color: iconColor, size: 18),
                ),
                const SizedBox(width: 12),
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
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (tx.hasReceipt) ...[
                            const SizedBox(width: AppSpacing.xs),
                            InkWell(
                              onTap: onReceiptTap,
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  Icons.receipt_outlined,
                                  size: 15,
                                  color: p.accent,
                                ),
                              ),
                            ),
                          ],
                          if (tx.isRecurring) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              Icons.repeat_rounded,
                              size: 14,
                              color: p.textSecondary,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$subtitleCategory · $accountLabel · $timeLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption(p.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 128),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: LedgerAmountText(
                      amount: tx.amount,
                      symbol: currencySymbol,
                      isIncome: isIncome,
                      isExpense: isExpense,
                      isTransfer: isTransfer,
                      hidden: hideAmount,
                      style: AppTypography.body(
                        p.textPrimary,
                        weight: FontWeight.w600,
                        tabular: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
