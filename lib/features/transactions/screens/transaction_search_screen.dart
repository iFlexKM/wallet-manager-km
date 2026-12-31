import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/quiet_ledger_widgets.dart';
import '../../accounts/providers/account_provider.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/transaction_item_tile.dart';
import 'transaction_form_modal.dart';

class TransactionSearchScreen extends ConsumerStatefulWidget {
  const TransactionSearchScreen({super.key});

  @override
  ConsumerState<TransactionSearchScreen> createState() =>
      _TransactionSearchScreenState();
}

class _TransactionSearchScreenState
    extends ConsumerState<TransactionSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<TransactionModel> _searchResults = [];
  bool _isSearching = false;
  String? _errorMessage;
  String? _filterAccountId;
  String? _filterCategoryId;
  TransactionType? _filterType;
  DateTimeRange? _dateRange;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _performSearch();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {});
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 220), _performSearch);
  }

  Future<void> _performSearch() async {
    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });
    try {
      final results =
          await ref.read(transactionsProvider.notifier).searchDatabase(
                query: _searchController.text,
                accountId: _filterAccountId,
                categoryId: _filterCategoryId,
                type: _filterType,
                startDate: _dateRange?.start,
                endDate: _dateRange?.end,
              );
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not search transactions. Please try again.';
          _isSearching = false;
        });
      }
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _dateRange,
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      setState(() => _dateRange = picked);
      _performSearch();
    }
  }

  void _clearAllFilters() {
    HapticFeedback.lightImpact();
    _searchController.clear();
    setState(() {
      _filterAccountId = null;
      _filterCategoryId = null;
      _filterType = null;
      _dateRange = null;
    });
    _performSearch();
  }

  bool get _hasActiveFilters =>
      _searchController.text.isNotEmpty ||
      _filterAccountId != null ||
      _filterCategoryId != null ||
      _filterType != null ||
      _dateRange != null;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accounts = ref.watch(accountsProvider).accounts;
    final categories = ref.watch(transactionsProvider).categories;

    final activeAccountName = _filterAccountId == null
        ? 'Account'
        : accounts
                .where((a) => a.id == _filterAccountId)
                .map((a) => a.name)
                .firstOrNull ??
            'Account';

    final activeCategoryName = _filterCategoryId == null
        ? 'Category'
        : categories
                .where((c) => c.id == _filterCategoryId)
                .map((c) => c.name)
                .firstOrNull ??
            'Category';

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search note, category, account',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            fillColor: Colors.transparent,
          ),
          style: AppTypography.body(p.textPrimary),
          onChanged: _onSearchChanged,
        ),
        actions: [
          if (_hasActiveFilters)
            IconButton(
              tooltip: 'Clear filters',
              icon: Icon(Icons.filter_alt_off_outlined, color: p.accent),
              onPressed: _clearAllFilters,
            ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.side,
              AppSpacing.xs,
              AppSpacing.side,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                _TypeFilterChip(
                  label: 'All',
                  selected: _filterType == null,
                  onTap: () {
                    setState(() => _filterType = null);
                    _performSearch();
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _TypeFilterChip(
                  label: 'Expense',
                  selected: _filterType == TransactionType.expense,
                  onTap: () {
                    setState(() => _filterType = TransactionType.expense);
                    _performSearch();
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _TypeFilterChip(
                  label: 'Income',
                  selected: _filterType == TransactionType.income,
                  onTap: () {
                    setState(() => _filterType = TransactionType.income);
                    _performSearch();
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                _TypeFilterChip(
                  label: 'Transfer',
                  selected: _filterType == TransactionType.transfer,
                  onTap: () {
                    setState(() => _filterType = TransactionType.transfer);
                    _performSearch();
                  },
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.side,
              AppSpacing.xs,
              AppSpacing.side,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                PopupMenuButton<String>(
                  onSelected: (val) {
                    setState(
                      () => _filterAccountId = val == '__ALL__' ? null : val,
                    );
                    _performSearch();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: '__ALL__',
                      child: Text('All accounts'),
                    ),
                    ...accounts.map(
                      (a) => PopupMenuItem(value: a.id, child: Text(a.name)),
                    ),
                  ],
                  child: _PillFilterButton(
                    icon: Icons.account_balance_wallet_outlined,
                    label: activeAccountName,
                    isActive: _filterAccountId != null,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    setState(
                      () => _filterCategoryId = val == '__ALL__' ? null : val,
                    );
                    _performSearch();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: '__ALL__',
                      child: Text('All categories'),
                    ),
                    ...categories.map(
                      (c) => PopupMenuItem(value: c.id, child: Text(c.name)),
                    ),
                  ],
                  child: _PillFilterButton(
                    icon: Icons.category_outlined,
                    label: activeCategoryName,
                    isActive: _filterCategoryId != null,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _pickDateRange,
                  child: _PillFilterButton(
                    icon: Icons.date_range_outlined,
                    label: _dateRange == null
                        ? 'Date range'
                        : '${DateFormatters.formatDateWithDay(_dateRange!.start).split(' ').take(2).join(' ')} – ${DateFormatters.formatDateWithDay(_dateRange!.end).split(' ').take(2).join(' ')}',
                    isActive: _dateRange != null,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: p.divider, height: 1),
          Expanded(
            child: _isSearching
                ? const LedgerLoadingState(message: 'Searching…')
                : _errorMessage != null
                    ? LedgerErrorState(
                        message: _errorMessage!,
                        onRetry: _performSearch,
                      )
                    : _searchResults.isEmpty
                        ? AppEmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'No matching entries',
                            message: _hasActiveFilters
                                ? 'Try adjusting your search or clearing filters.'
                                : 'Start typing to search your ledger.',
                            actionLabel:
                                _hasActiveFilters ? 'Clear filters' : null,
                            actionIcon: Icons.refresh_rounded,
                            onAction:
                                _hasActiveFilters ? _clearAllFilters : null,
                          )
                        : ListView(
                            padding: const EdgeInsets.all(AppSpacing.side),
                            children: [
                              LedgerCard(
                                child: Column(
                                  children: [
                                    for (int i = 0;
                                        i < _searchResults.length;
                                        i++) ...[
                                      TransactionItemTile(
                                        transaction: _searchResults[i],
                                        onTap: () async {
                                          await TransactionFormModal.show(
                                            context,
                                            transactionToEdit:
                                                _searchResults[i],
                                          );
                                          _performSearch();
                                        },
                                      ),
                                      if (i < _searchResults.length - 1)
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
                          ),
          ),
        ],
      ),
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeFilterChip({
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

class _PillFilterButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;

  const _PillFilterButton({
    required this.icon,
    required this.label,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = isActive ? p.accent : p.textSecondary;
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? p.accentSoft : p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isActive ? p.accent : p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.caption(color, weight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
