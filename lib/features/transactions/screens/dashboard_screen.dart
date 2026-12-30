import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/neo_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_empty_state.dart';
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
  final List<TransactionModel> monthTransactions;
  final double monthIncome;
  final double monthExpense;
  final double todayNet;

  const _DashboardSnapshot({
    required this.monthTransactions,
    required this.monthIncome,
    required this.monthExpense,
    required this.todayNet,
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
  bool _hideAmounts = false;

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
  }

  Future<void> _loadSnapshot() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 1);
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    final current =
        await AppDatabase.instance.getTransactionsBetween(monthStart, monthEnd);

    double monthIncome = 0;
    double monthExpense = 0;
    double todayNet = 0;

    for (final tr in current) {
      if (tr.type == TransactionType.income) {
        monthIncome += tr.amount;
        if (!tr.dateTime.isBefore(todayStart) && tr.dateTime.isBefore(todayEnd)) {
          todayNet += tr.amount;
        }
      } else if (tr.type == TransactionType.expense) {
        monthExpense += tr.amount;
        if (!tr.dateTime.isBefore(todayStart) && tr.dateTime.isBefore(todayEnd)) {
          todayNet -= tr.amount;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _snapshot = _DashboardSnapshot(
        monthTransactions: current,
        monthIncome: monthIncome,
        monthExpense: monthExpense,
        todayNet: todayNet,
      );
      _loading = false;
    });
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _fmt(double amount, String symbol) {
    if (_hideAmounts) return '$symbol••••';
    return CurrencyFormatter.format(amount, symbol: symbol);
  }

  String _fmtCompact(double amount, String symbol) {
    if (_hideAmounts) return '$symbol•••';
    return CurrencyFormatter.formatCompact(amount, symbol: symbol);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TransactionsState>(transactionsProvider, (prev, next) {
      if (prev?.transactions != next.transactions) {
        _loadSnapshot();
      }
    });

    final p = context.palette;
    final ink = NeoColors.inkFor(context);
    final symbol = ref.watch(currencySymbolProvider);
    final accountsState = ref.watch(accountsProvider);
    final budgetState = ref.watch(budgetsProvider);
    final udhaarState = ref.watch(udhaarProvider);
    final goalsState = ref.watch(savingsGoalsProvider);
    final snap = _snapshot;

    // Budget status calculation
    final totalBudgetLimit = budgetState.items.fold<double>(
      0,
      (sum, item) => sum + item.budget.monthlyLimit,
    );
    final totalBudgetSpent = budgetState.items.fold<double>(
      0,
      (sum, item) => sum + item.spent,
    );
    final hasBudgets = totalBudgetLimit > 0;
    final budgetPercent = hasBudgets
        ? ((totalBudgetSpent / totalBudgetLimit) * 100).clamp(0, 999)
        : 0.0;
    final budgetIsSafe = !hasBudgets || budgetPercent < 85;

    // Udhaar summary
    final udhaarNet = udhaarState.summary.netBalance;

    // Savings goals summary
    final totalGoalTarget = goalsState.goals.fold<double>(
      0,
      (sum, g) => sum + g.targetAmount,
    );
    final totalGoalSaved = goalsState.goals.fold<double>(
      0,
      (sum, g) => sum + g.currentAmount,
    );
    final goalProgress = totalGoalTarget > 0
        ? (totalGoalSaved / totalGoalTarget).clamp(0.0, 1.0)
        : 0.0;

    final cardTextColor = p.isDark ? p.textPrimary : NeoColors.inkBlack;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: NeoColors.inkBlack,
          backgroundColor: NeoColors.mustard,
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
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              // Top Bar: Greeting, Budget: SAFE sticker, Notification bell, INR ₹ pill
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: AppTypography.caption(
                            p.textSecondary,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Wallet Manager',
                          style: AppTypography.title(p.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  NeoBadge(
                    label: budgetIsSafe ? 'Budget: SAFE' : 'Budget: ALERT',
                    backgroundColor: budgetIsSafe
                        ? NeoColors.cardFor(
                            context,
                            NeoColors.mint,
                            NeoColors.darkMint,
                          )
                        : NeoColors.cardFor(
                            context,
                            NeoColors.coral,
                            NeoColors.darkCoral,
                          ),
                    textColor: cardTextColor,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  NeoButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RecurringScreen()),
                    ),
                    backgroundColor: p.card,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Icon(
                      Icons.notifications_outlined,
                      size: 18,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  NeoBadge(
                    label: symbol.trim() == '₹' ? 'INR ₹' : symbol.trim(),
                    backgroundColor: p.card,
                    textColor: p.textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Main Total Balance Hero Card (#FFE55C Mustard Yellow)
              NeoBentoCard(
                backgroundColor: NeoColors.cardFor(
                  context,
                  NeoColors.mustard,
                  NeoColors.darkMustard,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountsTabScreen()),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'TOTAL BALANCE',
                          style: AppTypography.caption(
                            NeoColors.inkBlack,
                            weight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _hideAmounts = !_hideAmounts);
                          },
                          child: Icon(
                            _hideAmounts
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: NeoColors.inkBlack,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _fmt(accountsState.netWorth, symbol),
                      style: AppTypography.display(
                        NeoColors.inkBlack,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        NeoBadge(
                          label: snap == null
                              ? 'Today: —'
                              : 'Today: ${snap.todayNet >= 0 ? '+' : '-'}${_fmtCompact(snap.todayNet.abs(), symbol)}',
                          backgroundColor: Colors.white,
                          textColor: NeoColors.inkBlack,
                        ),
                        const Spacer(),
                        NeoButton(
                          onPressed: () => TransactionFormModal.show(
                            context,
                            initialType: TransactionType.income,
                          ),
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: NeoColors.inkBlack,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'Add Money',
                                style: AppTypography.caption(
                                  NeoColors.inkBlack,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // 2x2 Pastel Bento Grid
              Row(
                children: [
                  Expanded(
                    child: NeoBentoCard(
                      backgroundColor: NeoColors.cardFor(
                        context,
                        NeoColors.mint,
                        NeoColors.darkMint,
                      ),
                      onTap: widget.onOpenInsightsTab,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'INCOME',
                                style: AppTypography.caption(
                                  cardTextColor,
                                  weight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.arrow_downward_rounded,
                                size: 16,
                                color: cardTextColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            snap != null
                                ? _fmtCompact(snap.monthIncome, symbol)
                                : '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title(
                              cardTextColor,
                              weight: FontWeight.w800,
                              tabular: true,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'This month',
                            style: AppTypography.caption(
                              cardTextColor.withValues(alpha: 0.78),
                              weight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: NeoBentoCard(
                      backgroundColor: NeoColors.cardFor(
                        context,
                        NeoColors.coral,
                        NeoColors.darkCoral,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'EXPENSES',
                                style: AppTypography.caption(
                                  cardTextColor,
                                  weight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.arrow_upward_rounded,
                                size: 16,
                                color: cardTextColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            snap != null
                                ? _fmtCompact(snap.monthExpense, symbol)
                                : '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title(
                              cardTextColor,
                              weight: FontWeight.w800,
                              tabular: true,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          NeoBadge(
                            label: hasBudgets
                                ? '${budgetPercent.toStringAsFixed(0)}% of budget'
                                : 'Set budget',
                            backgroundColor: p.isDark
                                ? p.card
                                : Colors.white.withValues(alpha: 0.85),
                            textColor: cardTextColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                children: [
                  Expanded(
                    child: NeoBentoCard(
                      backgroundColor: NeoColors.cardFor(
                        context,
                        NeoColors.lavender,
                        NeoColors.darkLavender,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const UdhaarScreen()),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'UDHAAR',
                                style: AppTypography.caption(
                                  cardTextColor,
                                  weight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.handshake_outlined,
                                size: 16,
                                color: cardTextColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            '${udhaarNet >= 0 ? '+' : '-'}${_fmtCompact(udhaarNet.abs(), symbol)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title(
                              cardTextColor,
                              weight: FontWeight.w800,
                              tabular: true,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            udhaarNet >= 0 ? 'To receive' : 'To pay',
                            style: AppTypography.caption(
                              cardTextColor.withValues(alpha: 0.78),
                              weight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: NeoBentoCard(
                      backgroundColor: NeoColors.cardFor(
                        context,
                        NeoColors.peach,
                        NeoColors.darkPeach,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SavingsGoalsScreen()),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'GOALS',
                                style: AppTypography.caption(
                                  cardTextColor,
                                  weight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.savings_outlined,
                                size: 16,
                                color: cardTextColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            goalsState.goals.isEmpty
                                ? '0 Goals'
                                : _fmtCompact(totalGoalSaved, symbol),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title(
                              cardTextColor,
                              weight: FontWeight.w800,
                              tabular: true,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          // Hard-bordered progress bar
                          Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: p.isDark ? p.card : Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: ink, width: 1.5),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: goalProgress,
                                child: Container(
                                  color: NeoColors.cardFor(
                                    context,
                                    NeoColors.mint,
                                    NeoColors.darkMint,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Recent Hisaab Section
              Row(
                children: [
                  Text(
                    'Recent Hisaab',
                    style: AppTypography.title(p.textPrimary),
                  ),
                  const Spacer(),
                  NeoButton(
                    onPressed: widget.onOpenActivityTab,
                    backgroundColor: p.card,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(
                      'View All →',
                      style: AppTypography.caption(
                        p.textPrimary,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (snap == null || snap.monthTransactions.isEmpty)
                NeoBentoCard(
                  backgroundColor: p.card,
                  child: AppEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No hisaab yet',
                    subtitle: 'Tap + ADD below to record your first entry.',
                    actionLabel: 'Add Entry',
                    onAction: () => TransactionFormModal.show(context),
                  ),
                )
              else
                Column(
                  children: [
                    for (final tx in snap.monthTransactions.take(6)) ...[
                      TransactionItemTile(
                        transaction: tx,
                        currencySymbol: symbol,
                        onTap: () => TransactionFormModal.show(
                          context,
                          transactionToEdit: tx,
                        ),
                        onReceiptTap: tx.hasReceipt
                            ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReceiptPreviewScreen(
                                      storedPath: tx.effectiveReceiptPath!,
                                    ),
                                  ),
                                )
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
