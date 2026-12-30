import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../providers/stats_provider.dart';

class InteractivePieChart extends StatelessWidget {
  final List<CategoryStatItem> items;
  final double totalAmount;
  final int touchedIndex;
  final ValueChanged<int> onTouch;
  final String centerTitle;
  final String currencySymbol;

  const InteractivePieChart({
    super.key,
    required this.items,
    required this.totalAmount,
    required this.touchedIndex,
    required this.onTouch,
    required this.centerTitle,
    this.currencySymbol = '₹',
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (items.isEmpty || totalAmount <= 0) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Text(
          'No data available for this period',
          style: TextStyle(color: p.textSecondary, fontSize: 13),
        ),
      );
    }

    return SizedBox(
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  if (!event.isInterestedForInteractions ||
                      pieTouchResponse == null ||
                      pieTouchResponse.touchedSection == null) {
                    onTouch(-1);
                    return;
                  }
                  onTouch(pieTouchResponse.touchedSection!.touchedSectionIndex);
                },
              ),
              borderData: FlBorderData(show: false),
              sectionsSpace: 3,
              centerSpaceRadius: 62,
              sections: List.generate(items.length, (i) {
                final isTouched = i == touchedIndex;
                final item = items[i];
                final radius = isTouched ? 40.0 : 32.0;
                final fontSize = isTouched ? 12.0 : 10.0;

                return PieChartSectionData(
                  color: item.color,
                  value: item.amount,
                  title: '${item.percentage.toStringAsFixed(0)}%',
                  radius: radius,
                  titleStyle: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Colors.black45, blurRadius: 4),
                    ],
                  ),
                );
              }),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                touchedIndex >= 0 && touchedIndex < items.length
                    ? items[touchedIndex].categoryName
                    : centerTitle,
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                CurrencyFormatter.format(
                  touchedIndex >= 0 && touchedIndex < items.length
                      ? items[touchedIndex].amount
                      : totalAmount,
                  symbol: currencySymbol,
                ),
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (touchedIndex >= 0 && touchedIndex < items.length)
                Text(
                  '${items[touchedIndex].percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: items[touchedIndex].color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
