import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../accounts/providers/account_provider.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/date_group_header.dart';
import '../widgets/transaction_item_tile.dart';
import 'calendar_view_screen.dart';
import 'receipt_preview_screen.dart';
import 'transaction_form_modal.dart';

enum _ActivityFilterChip { all, expenses, income, transfers, recurring }

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  final _searchCtrl = TextEditingController();
  _ActivityFilterChip _chip = _ActivityFilterChip.all;
  String? _filterAccountId;
  String? _filterCategoryId;
  double? _minAmount;
  double? _maxAmount;
  DateTime? _startDate;
  DateTime? _endDate;
  List<TransactionModel> _items = [];
  bool _loading = true;

  bool get _hasAdvancedFilters =>
      _filterAccountId != null ||
      _filterCategoryId != null ||
      _minAmount != null ||
      _maxAmount != null ||
      _startDate != null ||
      _endDate != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    TransactionType? typeFilter;
    bool recurringOnly = false;
    switch (_chip) {
      case _ActivityFilterChip.all:
        break;
      case _ActivityFilterChip.expenses:
        typeFilter = TransactionType.expense;
        break;
      case _ActivityFilterChip.income:
        typeFilter = TransactionType.income;
        break;
      case _ActivityFilterChip.transfers:
        typeFilter = TransactionType.transfer;
        break;
      case _ActivityFilterChip.recurring:
        recurringOnly = true;
        break;
    }

    final results = await AppDatabase.instance.searchTransactions(
      query: _searchCtrl.text.trim(),
      accountId: _filterAccountId,
      categoryId: _filterCategoryId,
      type: typeFilter,
      recurringOnly: recurringOnly,
      minAmount: _minAmount,
      maxAmount: _maxAmount,
      startDate: _startDate,
      endDate: _endDate,
    );

    if (!mounted) return;
    setState(() {
      _items = results;
      _loading = false;
    });
  }

  Map<DateTime, List<TransactionModel>> _groupByDate(List<TransactionModel> list) {
    final map = <DateTime, List<TransactionModel>>{};
    for (final tx in list) {
      final key = DateTime(tx.dateTime.year, tx.dateTime.month, tx.dateTime.day);
      map.putIfAbsent(key, () => []).add(tx);
    }
    return map;
  }

  void _showFilterModal() {
    final accounts = ref.read(accountsProvider).accounts;
    final categories = ref.read(transactionsProvider).categories;

    String? tempAcc = _filterAccountId;
    String? tempCat = _filterCategoryId;
    DateTime? tempStart = _startDate;
    DateTime? tempEnd = _endDate;
    final minCtrl = TextEditingController(
      text: _minAmount?.toStringAsFixed(0) ?? '',
    );
    final maxCtrl = TextEditingController(
      text: _maxAmount?.toStringAsFixed(0) ?? '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final p = ctx.palette;
          return Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: p.border),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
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
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Filter Activity',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setModal(() {
                            tempAcc = null;
                            tempCat = null;
                            tempStart = null;
                            tempEnd = null;
                            minCtrl.clear();
                            maxCtrl.clear();
                          });
                        },
                        child: Text('Clear', style: TextStyle(color: p.expense)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: tempAcc,
                    decoration: const InputDecoration(labelText: 'Account'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('All Accounts')),
                      ...accounts.map(
                        (a) => DropdownMenuItem<String?>(value: a.id, child: Text(a.name)),
                      ),
                    ],
                    onChanged: (v) => setModal(() => tempAcc = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: tempCat,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('All Categories')),
                      ...categories.map(
                        (c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name)),
                      ),
                    ],
                    onChanged: (v) => setModal(() => tempCat = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Min Amount'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: maxCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Max Amount'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final range = await showDateRangePicker(
                        context: ctx,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                        initialDateRange: (tempStart != null && tempEnd != null)
                            ? DateTimeRange(start: tempStart!, end: tempEnd!)
                            : null,
                      );
                      if (range != null) {
                        setModal(() {
                          tempStart = range.start;
                          tempEnd = range.end;
                        });
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.border),
                      foregroundColor: p.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.date_range_rounded, size: 16),
                    label: Text(
                      (tempStart != null && tempEnd != null)
                          ? '${DateFormat('d MMM').format(tempStart!)} – ${DateFormat('d MMM y').format(tempEnd!)}'
                          : 'Select Date Range (Optional)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      setState(() {
                        _filterAccountId = tempAcc;
                        _filterCategoryId = tempCat;
                        _minAmount = double.tryParse(minCtrl.text.trim());
                        _maxAmount = double.tryParse(maxCtrl.text.trim());
                        _startDate = tempStart;
                        _endDate = tempEnd;
                      });
                      Navigator.pop(ctx);
                      _load();
                    },
                    child: const Text(
                      'Apply Filters',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TransactionsState>(transactionsProvider, (prev, next) {
      if (prev?.transactions != next.transactions) {
        _load();
      }
    });

    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final grouped = _groupByDate(_items);
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Text(
                    'Activity',
                    style: AppTypography.title(p.textPrimary),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Calendar view',
                    icon: Icon(Icons.calendar_month_outlined, color: p.textSecondary),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CalendarViewScreen()),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Filter',
                    icon: Badge(
                      isLabelVisible: _hasAdvancedFilters,
                      backgroundColor: p.accent,
                      child: Icon(Icons.tune_rounded, color: p.textSecondary),
                    ),
                    onPressed: _showFilterModal,
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => _load(),
                style: AppTypography.body(p.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search notes, categories, accounts...',
                  prefixIcon: Icon(Icons.search_rounded, color: p.textMuted, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.close_rounded, color: p.textMuted, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _load();
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Horizontal filter chips
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                children: _ActivityFilterChip.values.map((chip) {
                  final selected = _chip == chip;
                  final label = switch (chip) {
                    _ActivityFilterChip.all => 'All',
                    _ActivityFilterChip.expenses => 'Expenses',
                    _ActivityFilterChip.income => 'Income',
                    _ActivityFilterChip.transfers => 'Transfers',
                    _ActivityFilterChip.recurring => 'Recurring',
                  };
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _chip = chip);
                        _load();
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? p.accent : p.card,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: selected ? p.accent : p.border,
                          ),
                        ),
                        child: Text(
                          label,
                          style: AppTypography.caption(
                            selected ? p.onAccent : p.textSecondary,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Date-grouped transactions list
            Expanded(
              child: RefreshIndicator(
                color: p.accent,
                onRefresh: () async {
                  await ref.read(transactionsProvider.notifier).loadTransactions();
                  await _load();
                },
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: p.accent))
                    : _items.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 48),
                              AppEmptyState(
                                icon: Icons.search_off_rounded,
                                title: 'No matching transactions',
                                subtitle: _hasAdvancedFilters || _searchCtrl.text.isNotEmpty
                                    ? 'Try clearing your search or filter selections.'
                                    : 'Tap + to add your first income, expense, or transfer.',
                                actionLabel: _hasAdvancedFilters
                                    ? 'Clear Filters'
                                    : 'Add Transaction',
                                onAction: _hasAdvancedFilters
                                    ? () {
                                        setState(() {
                                          _filterAccountId = null;
                                          _filterCategoryId = null;
                                          _minAmount = null;
                                          _maxAmount = null;
                                          _startDate = null;
                                          _endDate = null;
                                        });
                                        _load();
                                      }
                                    : () => TransactionFormModal.show(context),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                            itemCount: dates.length,
                            itemBuilder: (context, index) {
                              final date = dates[index];
                              final dayItems = grouped[date]!;
                              double dayIn = 0;
                              double dayOut = 0;
                              for (final tx in dayItems) {
                                if (tx.type == TransactionType.income) dayIn += tx.amount;
                                if (tx.type == TransactionType.expense) dayOut += tx.amount;
                              }

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DateGroupHeader(
                                    date: date,
                                    dailyIncome: dayIn,
                                    dailyExpense: dayOut,
                                    currencySymbol: symbol,
                                  ),
                                  GlassCard(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Column(
                                      children: [
                                        for (int i = 0; i < dayItems.length; i++) ...[
                                          Dismissible(
                                            key: ValueKey(dayItems[i].id),
                                            direction: DismissDirection.endToStart,
                                            background: Container(
                                              alignment: Alignment.centerRight,
                                              padding: const EdgeInsets.only(right: 20),
                                              color: p.expenseSoft,
                                              child: Icon(
                                                Icons.delete_outline_rounded,
                                                color: p.expense,
                                              ),
                                            ),
                                            onDismissed: (_) async {
                                              final deleted = dayItems[i];
                                              HapticFeedback.mediumImpact();
                                              await AppDatabase.instance
                                                  .deleteTransaction(deleted.id);
                                              ref
                                                  .read(transactionsProvider.notifier)
                                                  .loadTransactions();
                                              ref.read(accountsProvider.notifier).loadAccounts();
                                              _load();
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: const Text('Transaction deleted'),
                                                    action: SnackBarAction(
                                                      label: 'UNDO',
                                                      onPressed: () async {
                                                        await AppDatabase.instance
                                                            .insertTransaction(deleted);
                                                        ref
                                                            .read(transactionsProvider.notifier)
                                                            .loadTransactions();
                                                        ref
                                                            .read(accountsProvider.notifier)
                                                            .loadAccounts();
                                                        _load();
                                                      },
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                            child: TransactionItemTile(
                                              transaction: dayItems[i],
                                              currencySymbol: symbol,
                                              onTap: () => TransactionFormModal.show(
                                                context,
                                                transactionToEdit: dayItems[i],
                                              ),
                                              onReceiptTap: dayItems[i].hasReceipt
                                                  ? () => Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (_) => ReceiptPreviewScreen(
                                                            storedPath: dayItems[i]
                                                                .effectiveReceiptPath!,
                                                          ),
                                                        ),
                                                      )
                                                  : null,
                                            ),
                                          ),
                                          if (i < dayItems.length - 1)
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
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
