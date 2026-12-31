import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../transactions/models/category_model.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../models/budget_model.dart';
import '../providers/budget_provider.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  Future<void> _showBudgetDialog(
    BuildContext context,
    WidgetRef ref, {
    BudgetModel? existing,
  }) async {
    final categories = ref
        .read(transactionsProvider)
        .categories
        .where((c) => c.type == CategoryType.expense)
        .toList();

    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No expense categories available yet.')),
      );
      return;
    }

    String selectedCategoryId = existing?.categoryId ?? categories.first.id;
    final limitController = TextEditingController(
      text: existing != null
          ? existing.monthlyLimit.toStringAsFixed(existing.monthlyLimit % 1 == 0 ? 0 : 2)
          : '',
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setModalState) {
          final p = sheetCtx.palette;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(color: p.border),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      existing == null ? 'Set Category Budget' : 'Edit Monthly Budget',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Category',
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        final selected = cat.id == selectedCategoryId;
                        final color = Color(cat.colorValue);
                        return ChoiceChip(
                          avatar: Icon(
                            IconResolver.resolve(cat.iconCodePoint),
                            size: 16,
                            color: selected ? p.onAccent : color,
                          ),
                          label: Text(
                            cat.name,
                            style: TextStyle(
                              color: selected ? p.onAccent : p.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          selected: selected,
                          selectedColor: p.accent,
                          backgroundColor: p.surfaceSubtle,
                          side: BorderSide(color: selected ? p.accent : p.border),
                          showCheckmark: false,
                          onSelected: existing != null
                              ? null
                              : (_) {
                                  HapticFeedback.selectionClick();
                                  setModalState(() => selectedCategoryId = cat.id);
                                },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: limitController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      autofocus: existing != null,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        labelText: 'Monthly Spending Limit',
                        prefixText: '${ref.read(currencySymbolProvider)} ',
                        prefixStyle: TextStyle(
                          color: p.accent,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        hintText: 'e.g. 5000',
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      onPressed: () {
                        final amount = double.tryParse(limitController.text.trim());
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(sheetCtx).showSnackBar(
                            const SnackBar(
                              content: Text('Please enter a valid positive amount.'),
                            ),
                          );
                          return;
                        }
                        HapticFeedback.mediumImpact();
                        Navigator.pop(sheetCtx, true);
                      },
                      child: Text(
                        existing == null ? 'Save Budget' : 'Update Limit',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (saved == true) {
      final amount = double.tryParse(limitController.text.trim());
      if (amount != null && amount > 0) {
        await ref.read(budgetsProvider.notifier).saveBudget(
              categoryId: selectedCategoryId,
              monthlyLimit: amount,
            );
      }
    }
    limitController.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final state = ref.watch(budgetsProvider);
    final notifier = ref.read(budgetsProvider.notifier);
    final monthLabel = DateFormatters.formatFullMonthYear(
      DateTime(state.year, state.month, 1),
    );

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Monthly Budgets'),
        actions: [
          IconButton(
            tooltip: 'Add Budget',
            icon: Icon(Icons.add_circle_outline_rounded, color: p.accent),
            onPressed: () => _showBudgetDialog(context, ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: p.accent,
        onRefresh: () => notifier.loadBudgets(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.chevron_left_rounded, color: p.textPrimary),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      notifier.prevMonth();
                    },
                  ),
                  Text(
                    monthLabel,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right_rounded, color: p.textPrimary),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      notifier.nextMonth();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (state.items.isNotEmpty) ...[
              AmbientMeshGlow(
                child: GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'TOTAL BUDGET USED',
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.7,
                            ),
                          ),
                          if (state.warningCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: p.warningSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${state.warningCount} alert${state.warningCount == 1 ? '' : 's'}',
                                style: TextStyle(
                                  color: p.warning,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${CurrencyFormatter.format(state.totalSpent, symbol: symbol)} / ${CurrencyFormatter.format(state.totalLimit, symbol: symbol)}',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: state.overallRatio,
                          minHeight: 8,
                          backgroundColor: p.surfaceSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            state.totalSpent > state.totalLimit
                                ? p.expense
                                : (state.overallRatio >= 0.8 ? p.accent : p.income),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.totalRemaining >= 0
                            ? '${CurrencyFormatter.format(state.totalRemaining, symbol: symbol)} remaining this month'
                            : '${CurrencyFormatter.format(state.totalRemaining.abs(), symbol: symbol)} over overall limit',
                        style: TextStyle(
                          color: state.totalRemaining >= 0 ? p.income : p.expense,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (state.isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator(color: p.accent)),
              )
            else if (state.items.isEmpty)
              AppEmptyState(
                icon: Icons.pie_chart_outline_rounded,
                title: 'No budgets set for $monthLabel',
                subtitle:
                    'Set monthly spending limits per category to stay on track with visual progress bars and near-limit alerts.',
                actionLabel: 'Create First Budget',
                actionIcon: Icons.add_rounded,
                onAction: () => _showBudgetDialog(context, ref),
              )
            else
              ...state.items.map(
                (item) => _BudgetItemCard(
                  item: item,
                  symbol: symbol,
                  onEdit: () => _showBudgetDialog(context, ref, existing: item.budget),
                  onDelete: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await notifier.deleteBudget(item.budget.id);
                    messenger
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Removed budget for ${item.budget.categoryName ?? 'category'}',
                          ),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () => notifier.saveBudget(
                              categoryId: item.budget.categoryId,
                              monthlyLimit: item.budget.monthlyLimit,
                            ),
                          ),
                        ),
                      );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetItemCard extends StatelessWidget {
  final BudgetProgress item;
  final String symbol;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BudgetItemCard({
    required this.item,
    required this.symbol,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = item.isOverBudget
        ? p.expense
        : (item.isNearLimit ? p.accent : p.income);
    final catColor = Color(item.budget.categoryColorValue ?? p.accent.toARGB32());
    final pct = (item.ratio * 100).toStringAsFixed(0);

    return Dismissible(
      key: ValueKey(item.budget.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Remove budget?'),
                content: Text(
                  'Remove the monthly limit for ${item.budget.categoryName ?? 'this category'}?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ctx.palette.expense,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: p.expenseSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(Icons.delete_outline_rounded, color: p.expense),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onTap: onEdit,
        child: GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: p.isDark ? 0.2 : 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      IconResolver.resolve(item.budget.categoryIconCodePoint),
                      color: catColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.budget.categoryName ?? 'Category',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${CurrencyFormatter.format(item.spent, symbol: symbol)} of ${CurrencyFormatter.format(item.budget.monthlyLimit, symbol: symbol)}',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.isOverBudget || item.isNearLimit) ...[
                          Icon(
                            item.isOverBudget
                                ? Icons.error_outline_rounded
                                : Icons.warning_amber_rounded,
                            size: 13,
                            color: color,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          '$pct%',
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: item.clampedRatio,
                  minHeight: 7,
                  backgroundColor: p.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.isOverBudget
                        ? 'Over budget by ${CurrencyFormatter.format(item.remaining.abs(), symbol: symbol)}'
                        : item.isNearLimit
                            ? 'Near limit • ${CurrencyFormatter.format(item.remaining, symbol: symbol)} left'
                            : '${CurrencyFormatter.format(item.remaining, symbol: symbol)} left',
                    style: TextStyle(
                      color: item.isOverBudget || item.isNearLimit
                          ? color
                          : p.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Tap to edit',
                    style: TextStyle(color: p.textMuted, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
