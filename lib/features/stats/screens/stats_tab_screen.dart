import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/quiet_ledger_widgets.dart';
import '../../budgets/screens/budgets_screen.dart';
import '../../transactions/models/transaction_model.dart';
import '../providers/stats_provider.dart';
import '../widgets/interactive_pie_chart.dart';

/// Quiet Ledger Insights screen:
/// one donut chart, one trend chart, and a hairline category list.
class StatsTabScreen extends ConsumerWidget {
  const StatsTabScreen({super.key});

  List<FlSpot> _buildCashflowSpots(StatsState state) {
    final filtered =
        state.periodTransactions.where((t) => t.type == state.statType).toList();
    if (state.period == StatsPeriod.daily) {
      final buckets = List<double>.filled(6, 0.0);
      for (final tr in filtered) {
        buckets[(tr.dateTime.hour ~/ 4).clamp(0, 5)] += tr.amount;
      }
      return List.generate(6, (i) => FlSpot(i.toDouble(), buckets[i]));
    } else if (state.period == StatsPeriod.weekly) {
      final buckets = List<double>.filled(7, 0.0);
      for (final tr in filtered) {
        buckets[(tr.dateTime.weekday - 1).clamp(0, 6)] += tr.amount;
      }
      return List.generate(7, (i) => FlSpot(i.toDouble(), buckets[i]));
    } else {
      final buckets = List<double>.filled(5, 0.0);
      for (final tr in filtered) {
        buckets[((tr.dateTime.day - 1) ~/ 7).clamp(0, 4)] += tr.amount;
      }
      return List.generate(5, (i) => FlSpot(i.toDouble(), buckets[i]));
    }
  }

  String _xAxisLabel(StatsPeriod period, double value) {
    final idx = value.toInt();
    if (period == StatsPeriod.daily) {
      const labels = ['12a', '4a', '8a', '12p', '4p', '8p'];
      return (idx >= 0 && idx < labels.length) ? labels[idx] : '';
    } else if (period == StatsPeriod.weekly) {
      const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      return (idx >= 0 && idx < labels.length) ? labels[idx] : '';
    } else {
      return 'W${idx + 1}';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final statsState = ref.watch(statsProvider);
    final statsNotifier = ref.read(statsProvider.notifier);
    final categoryStats = ref.watch(categoryStatsProvider);

    final isExpense = statsState.statType == TransactionType.expense;
    final totalAmount =
        isExpense ? statsState.totalExpense : statsState.totalIncome;
    final activeColor = isExpense ? p.expense : p.income;
    final spots = _buildCashflowSpots(statsState);
    final netCashflow = statsState.totalIncome - statsState.totalExpense;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.accent,
          onRefresh: () => statsNotifier.loadPeriodData(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.side,
              AppSpacing.sm,
              AppSpacing.side,
              AppSpacing.xl,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Insights',
                      style: AppTypography.title(p.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                    ),
                    child: const Text('Budgets'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),

              // Expense / Income toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TypeToggle(
                        label: 'Expenses',
                        selected: isExpense,
                        color: p.expense,
                        onTap: () =>
                            statsNotifier.setStatType(TransactionType.expense),
                      ),
                    ),
                    Expanded(
                      child: _TypeToggle(
                        label: 'Income',
                        selected: !isExpense,
                        color: p.income,
                        onTap: () =>
                            statsNotifier.setStatType(TransactionType.income),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Period chips + net summary
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PeriodChip(
                        label: 'Day',
                        selected: statsState.period == StatsPeriod.daily,
                        onTap: () => statsNotifier.setPeriod(StatsPeriod.daily),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _PeriodChip(
                        label: 'Week',
                        selected: statsState.period == StatsPeriod.weekly,
                        onTap: () => statsNotifier.setPeriod(StatsPeriod.weekly),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _PeriodChip(
                        label: 'Month',
                        selected: statsState.period == StatsPeriod.monthly ||
                            statsState.period == StatsPeriod.yearly,
                        onTap: () =>
                            statsNotifier.setPeriod(StatsPeriod.monthly),
                      ),
                    ],
                  ),
                  Text(
                    'Net ${netCashflow > 0 ? '+' : (netCashflow < 0 ? '−' : '')}${CurrencyFormatter.formatCompact(netCashflow.abs(), symbol: symbol)}',
                    style: AppTypography.caption(
                      netCashflow > 0
                          ? p.income
                          : (netCashflow < 0 ? p.expense : p.textSecondary),
                      weight: FontWeight.w600,
                      tabular: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              if (statsState.isLoading)
                const LedgerCard(
                  child: LedgerLoadingState(message: 'Loading insights…'),
                )
              else ...[
                // One donut chart
                LedgerCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isExpense ? 'By category' : 'Income sources',
                        style: AppTypography.caption(p.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      InteractivePieChart(
                        items: categoryStats,
                        totalAmount: totalAmount,
                        touchedIndex: statsState.touchedSectionIndex,
                        onTouch: (i) => statsNotifier.setTouchedSectionIndex(i),
                        centerTitle: isExpense ? 'Spent' : 'Earned',
                        currencySymbol: symbol,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // One trend chart
                LedgerCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isExpense ? 'Spending trend' : 'Income trend',
                        style: AppTypography.caption(p.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${isExpense ? '−' : '+'}${CurrencyFormatter.format(totalAmount, symbol: symbol)}',
                        style: AppTypography.title(
                          activeColor,
                          weight: FontWeight.w600,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        height: 156,
                        child: LineChart(
                          LineChartData(
                            minY: 0,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) =>
                                  FlLine(color: p.chartGrid, strokeWidth: 1),
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 1,
                                  reservedSize: 26,
                                  getTitlesWidget: (val, _) => Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      _xAxisLabel(statsState.period, val),
                                      style: AppTypography.caption(
                                        p.textSecondary,
                                        tabular: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: spots,
                                isCurved: false,
                                color: activeColor,
                                barWidth: 2,
                                dotData: FlDotData(
                                  show: true,
                                  getDotPainter: (_, __, ___, ____) =>
                                      FlDotCirclePainter(
                                    radius: 3,
                                    color: activeColor,
                                    strokeWidth: 0,
                                  ),
                                ),
                                belowBarData: BarAreaData(show: false),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Hairline category list
                LedgerSectionHeader(title: 'Categories'),
                if (categoryStats.isEmpty)
                  const LedgerCard(
                    child: AppEmptyState(
                      icon: Icons.pie_chart_outline_rounded,
                      title: 'No data for this period',
                      message: 'Add transactions to see your category breakdown.',
                    ),
                  )
                else
                  LedgerCard(
                    child: Column(
                      children: [
                        for (int i = 0; i < categoryStats.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: categoryStats[i].color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    categoryStats[i].categoryName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.body(
                                      p.textPrimary,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  '${categoryStats[i].percentage.toStringAsFixed(0)}%',
                                  style: AppTypography.caption(
                                    p.textSecondary,
                                    tabular: true,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${isExpense ? '−' : '+'}${CurrencyFormatter.format(categoryStats[i].amount, symbol: symbol)}',
                                  style: AppTypography.body(
                                    activeColor,
                                    weight: FontWeight.w600,
                                    tabular: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i < categoryStats.length - 1)
                            Divider(
                              color: p.divider,
                              height: 1,
                              indent: 38,
                              endIndent: AppSpacing.md,
                            ),
                        ],
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeToggle({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: AppSpacing.motionDuration,
        constraints: const BoxConstraints(minHeight: 40),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.card : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: selected ? Border.all(color: p.border) : null,
        ),
        child: Text(
          label,
          style: AppTypography.caption(
            selected ? color : p.textSecondary,
            weight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ChoiceChip(
      label: Text(
        label,
        style: AppTypography.caption(
          selected ? p.onAccent : p.textSecondary,
          weight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: p.accent,
      backgroundColor: p.card,
      side: BorderSide(color: selected ? p.accent : p.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}
