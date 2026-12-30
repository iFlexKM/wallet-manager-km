import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class NetWorthTrendChart extends StatelessWidget {
  final double currentNetWorth;

  const NetWorthTrendChart({
    super.key,
    required this.currentNetWorth,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = DateTime.now();
    final List<String> months = [];
    const List<String> monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    for (int i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      months.add(monthNames[d.month - 1]);
    }

    final double base = currentNetWorth == 0 ? 0 : currentNetWorth * 0.75;
    final double step = currentNetWorth == 0 ? 0 : (currentNetWorth - base) / 5;

    final spots = currentNetWorth == 0
        ? List.generate(6, (i) => FlSpot(i.toDouble(), 0))
        : [
            FlSpot(0, base),
            FlSpot(1, base + step * 0.8),
            FlSpot(2, base + step * 1.5),
            FlSpot(3, base + step * 2.2),
            FlSpot(4, base + step * 3.4),
            FlSpot(5, currentNetWorth),
          ];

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
            if (currentNetWorth > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.incomeSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '6M Trend',
                  style: TextStyle(
                    color: p.income,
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
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval:
                    (currentNetWorth.abs() / 3).clamp(1000, 1000000).toDouble(),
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
                      if (idx >= 0 && idx < months.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            months[idx],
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
                  isCurved: true,
                  curveSmoothness: 0.35,
                  color: p.income,
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        p.income.withValues(alpha: p.isDark ? 0.28 : 0.16),
                        p.income.withValues(alpha: 0.0),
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
