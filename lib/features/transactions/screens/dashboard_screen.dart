import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/quiet_ledger_widgets.dart';
import '../../accounts/providers/account_provider.dart';
import '../../accounts/screens/accounts_tab_screen.dart';
import '../../budgets/providers/budget_provider.dart';
import '../../budgets/screens/budgets_screen.dart';
import '../../goals/providers/savings_goal_provider.dart';
import '../../goals/screens/savings_goals_screen.dart';
import '../../recurring/screens/recurring_screen.dart';
import '../../udhaar/providers/udhaar_provider.dart';
import '../../udhaar/screens/udhaar_screen.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/transaction_item_tile.dart';
import 'receipt_preview_screen.dart';
import 'transaction_form_modal.dart';

class _DashboardSnapshot {
  final List<TransactionModel> recentTransactions;
  final double monthIncome;
  final double monthExpense;

  const _DashboardSnapshot({
    required this.recentTransactions,
    required this.monthIncome,
    required this.monthExpense,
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
  _DashboardSnapshot? _snapshot;
  bool _loading = true;
  String? _errorMessage;
  bool _hideAmounts = false;

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
  }

  Future<void> _loadSnapshot() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final now = DateTime.now();
      final monthStart = DateTime(now.year, now.month, 1);
      final monthEnd = DateTime(now.year, now.month + 1, 1);

      final current =
          await AppDatabase.instance.getTransactionsBetween(monthStart, monthEnd);

      double monthIncome = 0;
      double monthExpense = 0;
      for (final tr in current) {
        if (tr.type == TransactionType.income) {
          monthIncome += tr.amount;
        } else if (tr.type == TransactionType.expense) {
          monthExpense += tr.amount;
        }
      }

      if (!mounted) return;
      setState(() {
        _snapshot = _DashboardSnapshot(
          recentTransactions: current.take(5).toList(),
          monthIncome: monthIncome,
          monthExpense: monthExpense,
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load your summary. Pull down to try again.';
        _loading = false;
      });
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _fmt(double amount, String symbol, {bool compact = false}) {
    if (_hideAmounts) return '$symbol••••';
    return compact
        ? CurrencyFormatter.formatCompact(amount, symbol: symbol)
        : CurrencyFormatter.format(amount, symbol: symbol);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TransactionsState>(transactionsProvider, (prev, next) {
      if (prev?.transactions != next.transactions) {
        _loadSnapshot();
      }
    });

    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final accountsState = ref.watch(accountsProvider);
    final budgetState = ref.watch(budgetsProvider);
    final udhaarState = ref.watch(udhaarProvider);
    final goalsState = ref.watch(savingsGoalsProvider);
    final snap = _snapshot;

    final monthIncome = snap?.monthIncome ?? 0;
    final monthExpense = snap?.monthExpense ?? 0;
    final flowTotal = monthIncome + monthExpense;
    final incomeFraction =
        flowTotal > 0 ? (monthIncome / flowTotal).clamp(0.0, 1.0) : 0.0;

    final totalBudgetLimit = budgetState.totalLimit;
    final totalBudgetSpent = budgetState.totalSpent;
    final hasBudgets = totalBudgetLimit > 0;
    final budgetPct =
        hasBudgets ? ((totalBudgetSpent / totalBudgetLimit) * 100).round() : 0;
    final budgetOver = hasBudgets && totalBudgetSpent > totalBudgetLimit;
    final budgetNear = hasBudgets && !budgetOver && budgetPct >= 80;

    final udhaarNet = udhaarState.summary.netBalance;
    final totalGoalTarget = goalsState.totalTarget;
    final totalGoalSaved = goalsState.totalSaved;
    final goalPct = totalGoalTarget > 0
        ? ((totalGoalSaved / totalGoalTarget) * 100).clamp(0, 999).round()
        : 0;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.accent,
          backgroundColor: p.card,
          onRefresh: () async {
            await ref.read(transactionsProvider.notifier).loadTransactions();
            await ref.read(accountsProvider.notifier).loadAccounts();
            await ref.read(budgetsProvider.notifier).loadBudgets();
            await ref.read(udhaarProvider.notifier).load();
            await ref.read(savingsGoalsProvider.notifier).load();
            await _loadSnapshot();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.side,
              AppSpacing.sm,
              AppSpacing.side,
              AppSpacing.xl,
            ),
            children: [
              // Greeting row
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _greeting(),
                      style: AppTypography.title(p.textPrimary, weight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: _hideAmounts ? 'Show balances' : 'Hide balances',
                    icon: Icon(
                      _hideAmounts
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: p.textSecondary,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _hideAmounts = !_hideAmounts);
                    },
                  ),
                  IconButton(
                    tooltip: 'Recurring bills',
                    icon: Icon(
                      Icons.event_repeat_outlined,
                      size: 20,
                      color: p.textSecondary,
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RecurringScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Total balance
              Text(
                'Total balance',
                style: AppTypography.caption(p.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xs),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountsTabScreen()),
                ),
                child: Text(
                  _fmt(accountsState.netWorth, symbol),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.display(
                    p.textPrimary,
                    weight: FontWeight.w600,
                    tabular: true,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Month flow bar (income vs expense)
              InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                onTap: widget.onOpenInsightsTab,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(Icons.south_west_rounded, size: 14, color: p.income),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  _hideAmounts
                                      ? '+$symbol••••'
                                      : '+${CurrencyFormatter.formatCompact(monthIncome, symbol: symbol)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption(
                                    p.income,
                                    weight: FontWeight.w600,
                                    tabular: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Icon(Icons.north_east_rounded, size: 14, color: p.expense),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  _hideAmounts
                                      ? '−$symbol••••'
                                      : '−${CurrencyFormatter.formatCompact(monthExpense, symbol: symbol)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption(
                                    p.expense,
                                    weight: FontWeight.w600,
                                    tabular: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        height: 6,
                        child: flowTotal <= 0
                            ? ColoredBox(color: p.border)
                            : Row(
                                children: [
                                  if (monthIncome > 0)
                                    Expanded(
                                      flex: (incomeFraction * 1000).round().clamp(1, 1000),
                                      child: ColoredBox(color: p.income),
                                    ),
                                  if (monthIncome > 0 && monthExpense > 0)
                                    const SizedBox(width: 2),
                                  if (monthExpense > 0)
                                    Expanded(
                                      flex: ((1 - incomeFraction) * 1000).round().clamp(1, 1000),
                                      child: ColoredBox(color: p.expense),
                                    ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      hasBudgets
                          ? 'Budget: ${_fmt(totalBudgetSpent, symbol, compact: true)} of ${_fmt(totalBudgetLimit, symbol, compact: true)} spent ($budgetPct%)'
                          : 'No monthly budget set yet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(
                        budgetOver
                            ? p.expense
                            : (budgetNear ? p.warning : p.textSecondary),
                        weight: budgetOver || budgetNear
                            ? FontWeight.w500
                            : FontWeight.w400,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Accounts horizontal row
              LedgerSectionHeader(
                title: 'Accounts',
                actionLabel: 'Manage',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountsTabScreen()),
                ),
              ),
              if (accountsState.accounts.isEmpty)
                LedgerCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    'No accounts yet. Tap Manage to add one.',
                    style: AppTypography.caption(p.textSecondary),
                  ),
                )
              else
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: accountsState.accounts.length,
                    separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final acc = accountsState.accounts[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AccountsTabScreen(),
                          ),
                        ),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 132),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                            border: Border.all(color: p.border, width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                acc.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption(p.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _fmt(acc.balance, symbol),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.body(
                                  acc.balance < 0 ? p.expense : p.textPrimary,
                                  weight: FontWeight.w600,
                                  tabular: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              // 5 recent transactions
              LedgerSectionHeader(
                title: 'Recent transactions',
                actionLabel: 'See all',
                onAction: widget.onOpenActivityTab,
              ),
              if (_loading)
                const LedgerCard(child: LedgerLoadingState(message: 'Loading transactions…'))
              else if (_errorMessage != null)
                LedgerCard(
                  child: LedgerErrorState(
                    message: _errorMessage!,
                    onRetry: _loadSnapshot,
                  ),
                )
              else if (snap == null || snap.recentTransactions.isEmpty)
                LedgerCard(
                  child: AppEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No entries this month',
                    message: 'Tap + below to record your first transaction.',
                    actionLabel: 'Add transaction',
                    onAction: () => TransactionFormModal.show(context),
                  ),
                )
              else
                LedgerCard(
                  child: Column(
                    children: [
                      for (int i = 0; i < snap.recentTransactions.length; i++) ...[
                        TransactionItemTile(
                          transaction: snap.recentTransactions[i],
                          currencySymbol: symbol,
                          hideAmount: _hideAmounts,
                          onTap: () => TransactionFormModal.show(
                            context,
                            transactionToEdit: snap.recentTransactions[i],
                          ),
                          onReceiptTap: snap.recentTransactions[i].hasReceipt
                              ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReceiptPreviewScreen(
                                        storedPath: snap.recentTransactions[i]
                                            .effectiveReceiptPath!,
                                      ),
                                    ),
                                  )
                              : null,
                        ),
                        if (i < snap.recentTransactions.length - 1)
                          Divider(
                            color: p.divider,
                            height: 1,
                            indent: 64,
                            endIndent: AppSpacing.md,
                          ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              // Udhaar & Goals rows
              LedgerCard(
                child: Column(
                  children: [
                    _SummaryNavRow(
                      icon: Icons.handshake_outlined,
                      title: 'Udhaar',
                      subtitle: udhaarNet == 0
                          ? 'All settled'
                          : (udhaarNet > 0 ? 'To receive' : 'To pay'),
                      trailing: _hideAmounts
                          ? '$symbol••••'
                          : '${udhaarNet > 0 ? '+' : (udhaarNet < 0 ? '−' : '')}${CurrencyFormatter.formatCompact(udhaarNet.abs(), symbol: symbol)}',
                      trailingColor: udhaarNet > 0
                          ? p.income
                          : (udhaarNet < 0 ? p.expense : p.textSecondary),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const UdhaarScreen()),
                      ),
                    ),
                    Divider(color: p.divider, height: 1, indent: 56),
                    _SummaryNavRow(
                      icon: Icons.savings_outlined,
                      title: 'Savings goals',
                      subtitle: goalsState.goals.isEmpty
                          ? 'No goals yet'
                          : '${goalsState.goals.length} active · $goalPct% saved',
                      trailing: _hideAmounts
                          ? '$symbol••••'
                          : CurrencyFormatter.formatCompact(totalGoalSaved, symbol: symbol),
                      trailingColor: p.textPrimary,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SavingsGoalsScreen(),
                        ),
                      ),
                    ),
                    Divider(color: p.divider, height: 1, indent: 56),
                    _SummaryNavRow(
                      icon: Icons.track_changes_outlined,
                      title: 'Monthly budgets',
                      subtitle: hasBudgets
                          ? '${budgetState.items.length} categories tracked'
                          : 'Set spending limits',
                      trailing: hasBudgets ? '$budgetPct%' : 'Set up',
                      trailingColor: budgetOver
                          ? p.expense
                          : (budgetNear ? p.warning : p.textSecondary),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                      ),
                    ),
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

class _SummaryNavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String trailing;
  final Color trailingColor;
  final VoidCallback onTap;

  const _SummaryNavRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.trailingColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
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
              Icon(icon, size: 20, color: p.textSecondary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body(p.textPrimary, weight: FontWeight.w500),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(p.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                trailing,
                maxLines: 1,
                style: AppTypography.body(
                  trailingColor,
                  weight: FontWeight.w600,
                  tabular: true,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, size: 18, color: p.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
