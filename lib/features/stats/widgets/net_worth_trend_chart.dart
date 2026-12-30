import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../transactions/models/transaction_model.dart';

class NetWorthHistoryPoint {
  final String label;
  final double value;

  const NetWorthHistoryPoint({
    required this.label,
    required this.value,
  });
}

class NetWorthTrendChart extends StatelessWidget {
  final double currentNetWorth;
  final List<TransactionModel> allTransactions;

  const NetWorthTrendChart({
    super.key,
    required this.currentNetWorth,
    this.allTransactions = const [],
  });

  /// Builds real trailing monthly net worth points (up to 6 months) by walking
  /// backward from [currentNetWorth] using actual income/expense transactions.
  /// Returns fewer than 2 points when there isn't enough multi-month history.
  static List<NetWorthHistoryPoint> buildMonthlyHistory({
    required double currentNetWorth,
    required List<TransactionModel> transactions,
    DateTime? nowOverride,
  }) {
    if (transactions.isEmpty) return const [];

    final now = nowOverride ?? DateTime.now();
    final currentMonthStart = DateTime(now.year, now.month, 1);

    // Find earliest transaction month
    DateTime earliest = transactions.first.dateTime;
    for (final tx in transactions) {
      if (tx.dateTime.isBefore(earliest)) earliest = tx.dateTime;
    }
    final earliestMonthStart = DateTime(earliest.year, earliest.month, 1);

    // Need at least 2 distinct months of real activity to show a trend
    if (!earliestMonthStart.isBefore(currentMonthStart)) {
      return const [];
    }

    // Group net cashflow (income - expense) by YYYY-MM
    final Map<String, double> monthlyDelta = {};
    for (final tx in transactions) {
      if (tx.type == TransactionType.transfer) continue;
      final key = '${tx.dateTime.year}-${tx.dateTime.month}';
      final delta = tx.type == TransactionType.income ? tx.amount : -tx.amount;
      monthlyDelta[key] = (monthlyDelta[key] ?? 0.0) + delta;
    }

    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    // Walk backward from current month up to 6 months, stopping at earliestMonthStart
    final List<NetWorthHistoryPoint> reversed = [];
    double runningWorth = currentNetWorth;

    for (int i = 0; i < 6; i++) {
      final m = DateTime(now.year, now.month - i, 1);
      if (m.isBefore(earliestMonthStart)) break;
      reversed.add(
        NetWorthHistoryPoint(
          label: monthNames[m.month - 1],
          value: runningWorth,
        ),
      );
      final key = '${m.year}-${m.month}';
      runningWorth -= (monthlyDelta[key] ?? 0.0);
    }

    return reversed.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final points = buildMonthlyHistory(
      currentNetWorth: currentNetWorth,
      transactions: allTransactions,
    );

    if (points.length < 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Net Worth Trajectory',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            decoration: BoxDecoration(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: [
                Icon(Icons.show_chart_rounded, size: 28, color: p.textMuted),
                const SizedBox(height: 8),
                Text(
                  'Not enough history yet',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Record transactions across 2 or more months to see your real net worth trend.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final spots = List.generate(
      points.length,
      (i) => FlSpot(i.toDouble(), points[i].value),
    );

    double minY = spots.first.y;
    double maxY = spots.first.y;
    for (final s in spots) {
      if (s.y < minY) minY = s.y;
      if (s.y > maxY) maxY = s.y;
    }
    if ((maxY - minY).abs() < 1) {
      minY -= 100;
      maxY += 100;
    } else {
      final pad = (maxY - minY) * 0.12;
      if (minY >= 0 && (minY - pad) < 0) {
        minY = 0;
      } else {
        minY -= pad;
      }
      maxY += pad;
    }

    final firstVal = points.first.value;
    final lastVal = points.last.value;
    final isRising = lastVal >= firstVal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Net Worth Trajectory',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isRising ? p.incomeSoft : p.expenseSoft,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${points.length}M Real',
                style: TextStyle(
                  color: isRising ? p.income : p.expense,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 150,
          child: LineChart(
            LineChartData(
              minY: minY,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: ((maxY - minY) / 3).clamp(1, 1e9).toDouble(),
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: p.chartGrid, strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: 1,
                    getTitlesWidget: (value, _) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < points.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            points[idx].label,
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: false,
                  color: isRising ? p.income : p.expense,
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        (isRising ? p.income : p.expense)
                            .withValues(alpha: p.isDark ? 0.24 : 0.14),
                        (isRising ? p.income : p.expense).withValues(alpha: 0.0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
