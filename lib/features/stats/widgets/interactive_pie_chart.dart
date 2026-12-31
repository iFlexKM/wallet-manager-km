import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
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
      return SizedBox(
        height: 180,
        child: Center(
          child: Text(
            'No data for this period',
            style: AppTypography.caption(p.textSecondary),
          ),
        ),
      );
    }

    return SizedBox(
      height: 210,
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
              sectionsSpace: 2,
              centerSpaceRadius: 62,
              sections: List.generate(items.length, (i) {
                final isTouched = i == touchedIndex;
                final item = items[i];
                final radius = isTouched ? 30.0 : 24.0;
                return PieChartSectionData(
                  color: item.color,
                  value: item.amount,
                  title: '',
                  radius: radius,
                );
              }),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 112),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  touchedIndex >= 0 && touchedIndex < items.length
                      ? items[touchedIndex].categoryName
                      : centerTitle,
                  style: AppTypography.caption(p.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyFormatter.format(
                      touchedIndex >= 0 && touchedIndex < items.length
                          ? items[touchedIndex].amount
                          : totalAmount,
                      symbol: currencySymbol,
                    ),
                    style: AppTypography.body(
                      p.textPrimary,
                      weight: FontWeight.w600,
                      tabular: true,
                    ),
                  ),
                ),
                if (touchedIndex >= 0 && touchedIndex < items.length)
                  Text(
                    '${items[touchedIndex].percentage.toStringAsFixed(0)}%',
                    style: AppTypography.caption(
                      p.textSecondary,
                      tabular: true,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
