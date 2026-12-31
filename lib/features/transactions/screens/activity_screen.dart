import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/quiet_ledger_widgets.dart';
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
  String? _errorMessage;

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
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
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
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load transactions. Please try again.';
        _loading = false;
      });
    }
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final p = ctx.palette;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.side,
                AppSpacing.md,
                AppSpacing.side,
                MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Filter activity',
                          style: AppTypography.title(p.textPrimary),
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
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String?>(
                      value: tempAcc,
                      decoration: const InputDecoration(labelText: 'Account'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All accounts'),
                        ),
                        ...accounts.map(
                          (a) => DropdownMenuItem<String?>(
                            value: a.id,
                            child: Text(a.name),
                          ),
                        ),
                      ],
                      onChanged: (v) => setModal(() => tempAcc = v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String?>(
                      value: tempCat,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All categories'),
                        ),
                        ...categories.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) => setModal(() => tempCat = v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Min amount',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: maxCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Max amount',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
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
                      icon: const Icon(Icons.date_range_outlined, size: 18),
                      label: Text(
                        (tempStart != null && tempEnd != null)
                            ? '${DateFormat('d MMM').format(tempStart!)} – ${DateFormat('d MMM y').format(tempEnd!)}'
                            : 'Select date range',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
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
                      child: const Text('Apply filters'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      minCtrl.dispose();
      maxCtrl.dispose();
    });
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
                AppSpacing.side,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Activity',
                      style: AppTypography.title(p.textPrimary),
                    ),
                  ),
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
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.side),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => _load(),
                style: AppTypography.body(p.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search notes, categories, accounts',
                  prefixIcon: Icon(Icons.search_rounded, color: p.textSecondary, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          icon: Icon(Icons.close_rounded, color: p.textSecondary, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _load();
                          },
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Filter chips
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.side),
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
                    child: ChoiceChip(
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _chip = chip);
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            // Grouped transactions list
            Expanded(
              child: RefreshIndicator(
                color: p.accent,
                onRefresh: () async {
                  await ref.read(transactionsProvider.notifier).loadTransactions();
                  await _load();
                },
                child: _loading
                    ? const LedgerLoadingState(message: 'Loading activity…')
                    : _errorMessage != null
                        ? LedgerErrorState(
                            message: _errorMessage!,
                            onRetry: _load,
                          )
                        : _items.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  const SizedBox(height: 48),
                                  AppEmptyState(
                                    icon: Icons.search_off_rounded,
                                    title: 'No transactions found',
                                    message: _hasAdvancedFilters ||
                                            _searchCtrl.text.isNotEmpty
                                        ? 'Try clearing your search or filters.'
                                        : 'Tap + below to add your first entry.',
                                    actionLabel: _hasAdvancedFilters
                                        ? 'Clear filters'
                                        : 'Add transaction',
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
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.side,
                                  AppSpacing.xs,
                                  AppSpacing.side,
                                  AppSpacing.xl,
                                ),
                                itemCount: dates.length,
                                itemBuilder: (context, index) {
                                  final date = dates[index];
                                  final dayItems = grouped[date]!;
                                  double dayIn = 0;
                                  double dayOut = 0;
                                  for (final tx in dayItems) {
                                    if (tx.type == TransactionType.income) {
                                      dayIn += tx.amount;
                                    }
                                    if (tx.type == TransactionType.expense) {
                                      dayOut += tx.amount;
                                    }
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
                                      LedgerCard(
                                        child: Column(
                                          children: [
                                            for (int i = 0;
                                                i < dayItems.length;
                                                i++) ...[
                                              Dismissible(
                                                key: ValueKey(dayItems[i].id),
                                                direction:
                                                    DismissDirection.endToStart,
                                                background: Container(
                                                  alignment: Alignment.centerRight,
                                                  padding: const EdgeInsets.only(
                                                    right: AppSpacing.md,
                                                  ),
                                                  color: p.expenseSoft,
                                                  child: Icon(
                                                    Icons.delete_outline_rounded,
                                                    color: p.expense,
                                                  ),
                                                ),
                                                onDismissed: (_) async {
                                                  final deleted = dayItems[i];
                                                  HapticFeedback.mediumImpact();
                                                  final messenger =
                                                      ScaffoldMessenger.of(context);
                                                  await AppDatabase.instance
                                                      .deleteTransaction(deleted.id);
                                                  ref
                                                      .read(transactionsProvider
                                                          .notifier)
                                                      .loadTransactions();
                                                  ref
                                                      .read(accountsProvider.notifier)
                                                      .loadAccounts();
                                                  _load();
                                                  messenger
                                                    ..clearSnackBars()
                                                    ..showSnackBar(
                                                      SnackBar(
                                                        content: const Text(
                                                          'Transaction deleted',
                                                        ),
                                                        action: SnackBarAction(
                                                          label: 'Undo',
                                                          onPressed: () async {
                                                            await AppDatabase.instance
                                                                .insertTransaction(
                                                                    deleted);
                                                            ref
                                                                .read(
                                                                    transactionsProvider
                                                                        .notifier)
                                                                .loadTransactions();
                                                            ref
                                                                .read(accountsProvider
                                                                    .notifier)
                                                                .loadAccounts();
                                                            _load();
                                                          },
                                                        ),
                                                      ),
                                                    );
                                                },
                                                child: TransactionItemTile(
                                                  transaction: dayItems[i],
                                                  currencySymbol: symbol,
                                                  onTap: () =>
                                                      TransactionFormModal.show(
                                                    context,
                                                    transactionToEdit: dayItems[i],
                                                  ),
                                                  onReceiptTap:
                                                      dayItems[i].hasReceipt
                                                          ? () => Navigator.push(
                                                                context,
                                                                MaterialPageRoute(
                                                                  builder: (_) =>
                                                                      ReceiptPreviewScreen(
                                                                    storedPath: dayItems[
                                                                            i]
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
                                                  indent: 64,
                                                  endIndent: AppSpacing.md,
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
