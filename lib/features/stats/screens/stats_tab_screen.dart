import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../budgets/providers/budget_provider.dart';
import '../../budgets/screens/budgets_screen.dart';
import '../../transactions/models/transaction_model.dart';
import '../providers/stats_provider.dart';
import '../widgets/interactive_pie_chart.dart';
import '../widgets/net_worth_trend_chart.dart';
import '../../accounts/providers/account_provider.dart';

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
      const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
    final accountsState = ref.watch(accountsProvider);
    final categoryStats = ref.watch(categoryStatsProvider);
    final budgetState = ref.watch(budgetsProvider);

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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            112,
          ),
          children: [
            Row(
              children: [
                Text(
                  'Insights & Budgets',
                  style: AppTypography.title(p.textPrimary),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                    );
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: p.accent,
                    backgroundColor: p.accentSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(
                    'Manage',
                    style: AppTypography.caption(
                      p.accent,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Monthly Category Budgets Card
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'MONTHLY BUDGETS',
                        style: AppTypography.caption(
                          p.textSecondary.withValues(alpha: 0.85),
                          weight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                        ),
                        child: Text(
                          budgetState.items.isEmpty ? 'Set Limits →' : 'See All →',
                          style: AppTypography.caption(
                            p.accent,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (budgetState.items.isEmpty)
                    Text(
                      'No category budgets set for this month yet. Tap Manage to add spending limits.',
                      style: AppTypography.caption(
                        p.textMuted,
                        weight: FontWeight.w400,
                      ),
                    )
                  else
                    ...budgetState.items.take(4).map((bp) {
                      final b = bp.budget;
                      final spent = bp.spent;
                      final ratio = bp.ratio;
                      final isOver = bp.isOverBudget;
                      final isNear = bp.isNearLimit;
                      final barColor = isOver
                          ? p.expense
                          : (isNear ? p.accent : p.income);
                      final rem = bp.remaining;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  IconResolver.resolve(b.categoryIconCodePoint),
                                  size: 16,
                                  color: b.categoryColorValue != null
                                      ? Color(b.categoryColorValue!)
                                      : p.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    b.categoryName ?? 'Category',
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${CurrencyFormatter.formatCompact(spent, symbol: symbol)} / ${CurrencyFormatter.formatCompact(b.monthlyLimit, symbol: symbol)}',
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: p.surfaceSubtle,
                                valueColor: AlwaysStoppedAnimation<Color>(barColor),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isOver
                                  ? 'Over by ${CurrencyFormatter.format(rem.abs(), symbol: symbol)}'
                                  : '${CurrencyFormatter.format(rem, symbol: symbol)} remaining',
                              style: TextStyle(
                                color: isOver ? p.expense : p.textMuted,
                                fontSize: 11,
                                fontWeight:
                                    isOver ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Expense / Income Toggle + Period Switcher
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ChipToggle(
                      label: 'Expenses',
                      selected: isExpense,
                      color: p.expense,
                      onTap: () => statsNotifier.setStatType(TransactionType.expense),
                    ),
                  ),
                  Expanded(
                    child: _ChipToggle(
                      label: 'Income',
                      selected: !isExpense,
                      color: p.income,
                      onTap: () => statsNotifier.setStatType(TransactionType.income),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _MiniPeriodPill(
                  label: 'Day',
                  selected: statsState.period == StatsPeriod.daily,
                  onTap: () => statsNotifier.setPeriod(StatsPeriod.daily),
                ),
                const SizedBox(width: 8),
                _MiniPeriodPill(
                  label: 'Week',
                  selected: statsState.period == StatsPeriod.weekly,
                  onTap: () => statsNotifier.setPeriod(StatsPeriod.weekly),
                ),
                const SizedBox(width: 8),
                _MiniPeriodPill(
                  label: 'Month',
                  selected: statsState.period == StatsPeriod.monthly ||
                      statsState.period == StatsPeriod.yearly,
                  onTap: () => statsNotifier.setPeriod(StatsPeriod.monthly),
                ),
                const Spacer(),
                Text(
                  'Net: ${netCashflow >= 0 ? '+' : '-'}${CurrencyFormatter.formatCompact(netCashflow.abs(), symbol: symbol)}',
                  style: TextStyle(
                    color: netCashflow >= 0 ? p.income : p.expense,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Spending Trend Line Chart
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isExpense ? 'SPENDING TREND' : 'INCOME TREND',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(totalAmount, symbol: symbol),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 150,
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
                              reservedSize: 22,
                              getTitlesWidget: (val, _) => Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  _xAxisLabel(statsState.period, val),
                                  style: TextStyle(
                                    color: p.textMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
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
                            barWidth: 2.5,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: activeColor.withValues(alpha: 0.14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Category Donut Breakdown
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CATEGORY BREAKDOWN',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 12),
                  InteractivePieChart(
                    items: categoryStats,
                    totalAmount: totalAmount,
                    touchedIndex: statsState.touchedSectionIndex,
                    onTouch: (i) => statsNotifier.setTouchedSectionIndex(i),
                    centerTitle: isExpense ? 'Total Spent' : 'Total Income',
                    currencySymbol: symbol,
                  ),
                  if (categoryStats.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    ...categoryStats.map((item) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: item.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.categoryName,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${item.percentage.toStringAsFixed(0)}%',
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              CurrencyFormatter.format(item.amount, symbol: symbol),
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Net Worth Trend (real history only)
            GlassCard(
              child: NetWorthTrendChart(
                currentNetWorth: accountsState.netWorth,
                allTransactions:
                    ref.watch(allTransactionsForHistoryProvider).valueOrNull ??
                        const [],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _ChipToggle({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.card : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: p.border) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : p.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MiniPeriodPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MiniPeriodPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.accent : p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? p.accent : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? p.onAccent : p.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
