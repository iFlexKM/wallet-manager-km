import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../accounts/screens/accounts_tab_screen.dart';
import '../../budgets/screens/budgets_screen.dart';
import '../../goals/screens/savings_goals_screen.dart';
import '../../recurring/models/recurring_model.dart';
import '../../recurring/providers/recurring_provider.dart';
import '../../recurring/screens/recurring_screen.dart';
import '../../udhaar/screens/udhaar_screen.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/transaction_item_tile.dart';
import 'receipt_preview_screen.dart';
import 'transaction_form_modal.dart';

enum _CashflowPeriod { week, month, year }

class _DashboardSnapshot {
  final List<TransactionModel> current;
  final List<TransactionModel> previous;
  final double income;
  final double expense;
  final double prevNet;
  final List<FlSpot> netSpots;
  final List<String> xLabels;
  final List<_CatSlice> topCategories;

  const _DashboardSnapshot({
    required this.current,
    required this.previous,
    required this.income,
    required this.expense,
    required this.prevNet,
    required this.netSpots,
    required this.xLabels,
    required this.topCategories,
  });

  double get net => income - expense;
  double get delta => net - prevNet;
}

class _CatSlice {
  final String name;
  final double amount;
  final Color color;
  final double percent;

  const _CatSlice({
    required this.name,
    required this.amount,
    required this.color,
    required this.percent,
  });
}

class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenActivityTab;
  final VoidCallback onOpenInsightsTab;

  const DashboardScreen({
    super.key,
    required this.onOpenActivityTab,
    required this.onOpenInsightsTab,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  _CashflowPeriod _period = _CashflowPeriod.month;
  _DashboardSnapshot? _snapshot;
  bool _loading = true;
  bool _hideAmounts = false;

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
  }

  Future<void> _loadSnapshot() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    late DateTime start;
    late DateTime end;
    late DateTime prevStart;
    late DateTime prevEnd;

    switch (_period) {
      case _CashflowPeriod.week:
        final today = DateTime(now.year, now.month, now.day);
        start = today.subtract(Duration(days: today.weekday - 1));
        end = start.add(const Duration(days: 7));
        prevStart = start.subtract(const Duration(days: 7));
        prevEnd = start;
        break;
      case _CashflowPeriod.month:
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 1);
        prevStart = DateTime(now.year, now.month - 1, 1);
        prevEnd = start;
        break;
      case _CashflowPeriod.year:
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year + 1, 1, 1);
        prevStart = DateTime(now.year - 1, 1, 1);
        prevEnd = start;
        break;
    }

    final current = await AppDatabase.instance.getTransactionsBetween(start, end);
    final previous = await AppDatabase.instance.getTransactionsBetween(prevStart, prevEnd);

    double income = 0;
    double expense = 0;
    final Map<String, double> catTotals = {};
    final Map<String, Color> catColors = {};

    for (final tr in current) {
      if (tr.type == TransactionType.income) {
        income += tr.amount;
      } else if (tr.type == TransactionType.expense) {
        expense += tr.amount;
        final name = tr.categoryName ?? 'Other';
        catTotals[name] = (catTotals[name] ?? 0) + tr.amount;
        catColors.putIfAbsent(
          name,
          () => tr.categoryColorValue != null
              ? Color(tr.categoryColorValue!)
              : AppColors.categoryPalette[catColors.length % AppColors.categoryPalette.length],
        );
      }
    }

    double prevIncome = 0;
    double prevExpense = 0;
    for (final tr in previous) {
      if (tr.type == TransactionType.income) {
        prevIncome += tr.amount;
      } else if (tr.type == TransactionType.expense) {
        prevExpense += tr.amount;
      }
    }

    // Build cumulative cashflow line spots
    List<double> buckets;
    List<String> labels;
    if (_period == _CashflowPeriod.week) {
      buckets = List.filled(7, 0);
      labels = const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      for (final tr in current) {
        if (tr.type == TransactionType.transfer) continue;
        final i = (tr.dateTime.weekday - 1).clamp(0, 6);
        buckets[i] += tr.type == TransactionType.income ? tr.amount : -tr.amount;
      }
    } else if (_period == _CashflowPeriod.month) {
      buckets = List.filled(5, 0);
      labels = const ['W1', 'W2', 'W3', 'W4', 'W5'];
      for (final tr in current) {
        if (tr.type == TransactionType.transfer) continue;
        final i = ((tr.dateTime.day - 1) ~/ 7).clamp(0, 4);
        buckets[i] += tr.type == TransactionType.income ? tr.amount : -tr.amount;
      }
    } else {
      buckets = List.filled(12, 0);
      labels = const ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
      for (final tr in current) {
        if (tr.type == TransactionType.transfer) continue;
        final i = (tr.dateTime.month - 1).clamp(0, 11);
        buckets[i] += tr.type == TransactionType.income ? tr.amount : -tr.amount;
      }
    }

    double running = 0;
    final spots = <FlSpot>[];
    for (int i = 0; i < buckets.length; i++) {
      running += buckets[i];
      spots.add(FlSpot(i.toDouble(), running));
    }

    // Top expense categories for donut chart
    final sortedCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final slices = <_CatSlice>[];
    if (expense > 0) {
      final top = sortedCats.take(4).toList();
      double used = 0;
      for (final e in top) {
        used += e.value;
        slices.add(_CatSlice(
          name: e.key,
          amount: e.value,
          color: catColors[e.key] ?? AppColors.amber,
          percent: (e.value / expense) * 100,
        ));
      }
      final otherAmt = expense - used;
      if (otherAmt > 0.01) {
        slices.add(_CatSlice(
          name: 'Other',
          amount: otherAmt,
          color: const Color(0xFF94A3B8),
          percent: (otherAmt / expense) * 100,
        ));
      }
    }

    if (!mounted) return;
    setState(() {
      _snapshot = _DashboardSnapshot(
        current: current,
        previous: previous,
        income: income,
        expense: expense,
        prevNet: prevIncome - prevExpense,
        netSpots: spots,
        xLabels: labels,
        topCategories: slices,
      );
      _loading = false;
    });
  }

  String _fmt(double amount, String symbol) {
    if (_hideAmounts) return '$symbol••••';
    return CurrencyFormatter.format(amount, symbol: symbol);
  }

  String _periodComparisonLabel() {
    switch (_period) {
      case _CashflowPeriod.week:
        return 'vs last week';
      case _CashflowPeriod.month:
        return 'vs last month';
      case _CashflowPeriod.year:
        return 'vs last year';
    }
  }

  String _periodTitle() {
    final now = DateTime.now();
    switch (_period) {
      case _CashflowPeriod.week:
        return 'This Week';
      case _CashflowPeriod.month:
        return DateFormat('MMMM yyyy').format(now);
      case _CashflowPeriod.year:
        return '${now.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Reload dashboard whenever ledger transactions change
    ref.listen<TransactionsState>(transactionsProvider, (prev, next) {
      if (prev?.transactions != next.transactions) {
        _loadSnapshot();
      }
    });

    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final recurring = ref.watch(recurringProvider).upcomingItems.take(3).toList();
    final snap = _snapshot;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.accent,
          onRefresh: () async {
            await ref.read(transactionsProvider.notifier).loadTransactions();
            await ref.read(recurringProvider.notifier).loadAndProcess();
            await _loadSnapshot();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              // Editorial Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _periodTitle(),
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Wallet Manager',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: _hideAmounts ? 'Show amounts' : 'Hide amounts',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _hideAmounts = !_hideAmounts);
                    },
                    icon: Icon(
                      _hideAmounts
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Period Switcher
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    _PeriodTab(
                      label: 'Week',
                      selected: _period == _CashflowPeriod.week,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _period = _CashflowPeriod.week);
                        _loadSnapshot();
                      },
                    ),
                    _PeriodTab(
                      label: 'Month',
                      selected: _period == _CashflowPeriod.month,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _period = _CashflowPeriod.month);
                        _loadSnapshot();
                      },
                    ),
                    _PeriodTab(
                      label: 'Year',
                      selected: _period == _CashflowPeriod.year,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _period = _CashflowPeriod.year);
                        _loadSnapshot();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Hero Net Cash Flow Card
              AmbientMeshGlow(
                child: GlassCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'NET CASH FLOW',
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const Spacer(),
                          if (snap != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: snap.delta >= 0 ? p.incomeSoft : p.expenseSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    snap.delta >= 0
                                        ? Icons.trending_up_rounded
                                        : Icons.trending_down_rounded,
                                    size: 13,
                                    color: snap.delta >= 0 ? p.income : p.expense,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _hideAmounts
                                        ? '•••'
                                        : '${snap.delta >= 0 ? '+' : '-'}${CurrencyFormatter.formatCompact(snap.delta.abs(), symbol: symbol)}',
                                    style: TextStyle(
                                      color: snap.delta >= 0 ? p.income : p.expense,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (_loading || snap == null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.accent,
                            ),
                          ),
                        )
                      else ...[
                        Text(
                          _hideAmounts
                              ? '$symbol••••••'
                              : '${snap.net >= 0 ? '+' : '-'}${CurrencyFormatter.format(snap.net.abs(), symbol: symbol)}',
                          style: TextStyle(
                            color: snap.net >= 0 ? p.textPrimary : p.expense,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.0,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _periodComparisonLabel(),
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 120,
                          child: _CashflowLineChart(
                            spots: snap.netSpots,
                            labels: snap.xLabels,
                            lineColor: snap.net >= 0 ? p.accent : p.expense,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Side-by-side In / Out Cards
              Row(
                children: [
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: p.incomeSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.arrow_downward_rounded,
                                color: p.income, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'IN',
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  snap != null ? _fmt(snap.income, symbol) : '—',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.income,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: p.expenseSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.arrow_upward_rounded,
                                color: p.expense, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'OUT',
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  snap != null ? _fmt(snap.expense, symbol) : '—',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: p.expense,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Quick Access Pills
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _QuickNavPill(
                      icon: Icons.savings_rounded,
                      label: 'Goals',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SavingsGoalsScreen()),
                      ),
                    ),
                    _QuickNavPill(
                      icon: Icons.handshake_outlined,
                      label: 'Udhaar',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const UdhaarScreen()),
                      ),
                    ),
                    _QuickNavPill(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Accounts',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AccountsTabScreen()),
                      ),
                    ),
                    _QuickNavPill(
                      icon: Icons.track_changes_rounded,
                      label: 'Budgets',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                      ),
                    ),
                    _QuickNavPill(
                      icon: Icons.event_repeat_rounded,
                      label: 'Recurring',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const RecurringScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Spent Donut / Ring Chart Card
              if (snap != null && snap.topCategories.isNotEmpty)
                GestureDetector(
                  onTap: widget.onOpenInsightsTab,
                  child: GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'SPENT',
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Insights →',
                              style: TextStyle(
                                color: p.accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            SizedBox(
                              width: 116,
                              height: 116,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  PieChart(
                                    PieChartData(
                                      sectionsSpace: 2,
                                      centerSpaceRadius: 36,
                                      sections: snap.topCategories
                                          .map(
                                            (c) => PieChartSectionData(
                                              value: c.amount,
                                              color: c.color,
                                              radius: 16,
                                              showTitle: false,
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _hideAmounts
                                            ? '•••'
                                            : CurrencyFormatter.formatCompact(
                                                snap.expense,
                                                symbol: symbol,
                                              ),
                                        style: TextStyle(
                                          color: p.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'total',
                                        style: TextStyle(
                                          color: p.textMuted,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                children: snap.topCategories.map((c) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: c.color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            c.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: p.textPrimary,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${c.percent.toStringAsFixed(0)}%',
                                          style: TextStyle(
                                            color: p.textSecondary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

              // Coming Up (Recurring Bills / EMIs)
              const SizedBox(height: 14),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'COMING UP',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RecurringScreen(),
                            ),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: p.accent,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: Text(
                            recurring.isEmpty ? 'Set Up →' : 'Manage →',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (recurring.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'No upcoming recurring bills or EMIs scheduled.',
                          style: TextStyle(color: p.textMuted, fontSize: 12.5),
                        ),
                      )
                    else
                      ...recurring.map((r) => _ComingUpRow(
                            item: r,
                            symbol: symbol,
                            hideAmounts: _hideAmounts,
                          )),
                  ],
                ),
              ),

              // Recent Activity
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    'RECENT ACTIVITY',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: widget.onOpenActivityTab,
                    child: Text(
                      'See All',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (snap == null || snap.current.isEmpty)
                GlassCard(
                  child: AppEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions yet',
                    subtitle: 'Tap the amber + button below to record your first entry.',
                    actionLabel: 'Add Transaction',
                    onAction: () => TransactionFormModal.show(context),
                  ),
                )
              else
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (int i = 0; i < snap.current.take(6).length; i++) ...[
                        TransactionItemTile(
                          transaction: snap.current[i],
                          currencySymbol: symbol,
                          onTap: () => TransactionFormModal.show(
                            context,
                            transactionToEdit: snap.current[i],
                          ),
                          onReceiptTap: snap.current[i].hasReceipt
                              ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReceiptPreviewScreen(
                                        storedPath:
                                            snap.current[i].effectiveReceiptPath!,
                                      ),
                                    ),
                                  )
                              : null,
                        ),
                        if (i < snap.current.take(6).length - 1)
                          Divider(
                            color: p.divider,
                            height: 1,
                            indent: 66,
                            endIndent: 12,
                          ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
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
              color: selected ? p.textPrimary : p.textSecondary,
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickNavPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickNavPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: p.accent),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComingUpRow extends StatelessWidget {
  final RecurringModel item;
  final String symbol;
  final bool hideAmounts;

  const _ComingUpRow({
    required this.item,
    required this.symbol,
    required this.hideAmounts,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final days = item.daysUntilDue;
    final dueText = days < 0
        ? 'Overdue'
        : (days == 0
            ? 'Today'
            : (days == 1 ? 'Tomorrow' : DateFormat('d MMM').format(item.nextDueDate)));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              IconResolver.resolve(
                item.categoryIconCodePoint,
                fallback: Icons.event_repeat_rounded,
              ),
              color: p.accent,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$dueText • ${item.frequency.displayName}',
                  style: TextStyle(
                    color: days <= 0 ? p.expense : p.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Text(
            hideAmounts
                ? '$symbol•••'
                : CurrencyFormatter.format(item.amount, symbol: symbol),
            style: TextStyle(
              color: item.type == TransactionType.income ? p.income : p.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CashflowLineChart extends StatelessWidget {
  final List<FlSpot> spots;
  final List<String> labels;
  final Color lineColor;

  const _CashflowLineChart({
    required this.spots,
    required this.labels,
    required this.lineColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (spots.isEmpty) return const SizedBox.shrink();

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
      final pad = (maxY - minY) * 0.15;
      minY -= pad;
      maxY += pad;
    }

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY) / 3,
          getDrawingHorizontalLine: (_) => FlLine(
            color: p.chartGrid,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 20,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= labels.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[idx],
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => p.isDark ? p.cardElevated : AppColors.textPrimaryLight,
            getTooltipItems: (items) => items
                .map((s) => LineTooltipItem(
                      s.y.toStringAsFixed(0),
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ))
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.3,
            color: lineColor,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  lineColor.withValues(alpha: p.isDark ? 0.25 : 0.16),
                  lineColor.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
