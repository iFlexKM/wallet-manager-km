import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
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
    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'YESTERDAY';
    if (dt.year == now.year) {
      return DateFormat('EEE, d MMM').format(dt).toUpperCase();
    }
    return DateFormat('d MMM y').format(dt).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final net = dailyIncome - dailyExpense;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          Text(
            _labelForDate(date),
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
          const Spacer(),
          if (dailyIncome > 0 || dailyExpense > 0)
            Text(
              '${net >= 0 ? '+' : '-'}${CurrencyFormatter.format(net.abs(), symbol: currencySymbol)}',
              style: TextStyle(
                color: p.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}
