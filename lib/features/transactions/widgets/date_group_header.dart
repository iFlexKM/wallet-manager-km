import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';

class DateGroupHeader extends StatelessWidget {
  final DateTime date;
  final double dailyIncome;
  final double dailyExpense;
  final String currencySymbol;

  const DateGroupHeader({
    super.key,
    required this.date,
    required this.dailyIncome,
    required this.dailyExpense,
    this.currencySymbol = '₹',
  });

  String _labelForDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (dt.year == now.year) {
      return DateFormat('EEE, d MMM').format(dt);
    }
    return DateFormat('d MMM y').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final net = dailyIncome - dailyExpense;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _labelForDate(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                p.textSecondary,
                weight: FontWeight.w500,
              ),
            ),
          ),
          if (dailyIncome > 0 || dailyExpense > 0) ...[
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${net > 0 ? '+' : (net < 0 ? '−' : '')}${CurrencyFormatter.format(net.abs(), symbol: currencySymbol)}',
                  style: AppTypography.caption(
                    net > 0 ? p.income : (net < 0 ? p.expense : p.textSecondary),
                    weight: FontWeight.w500,
                    tabular: true,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
