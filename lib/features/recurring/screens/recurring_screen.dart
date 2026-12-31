import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../accounts/providers/account_provider.dart';
import '../../transactions/models/category_model.dart';
import '../../transactions/models/transaction_model.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../models/recurring_model.dart';
import '../providers/recurring_provider.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final state = ref.watch(recurringProvider);
    final currency = ref.watch(currencySymbolProvider);
    final active = state.upcomingItems;
    final paused = state.pausedItems;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Recurring & EMIs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add recurring',
            onPressed: () => _showAddEditSheet(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditSheet(context, ref),
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Bill / EMI', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: RefreshIndicator(
        color: p.accent,
        onRefresh: () => ref.read(recurringProvider.notifier).loadAndProcess(),
        child: state.items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 64),
                  AppEmptyState(
                    icon: Icons.event_repeat_rounded,
                    title: 'No recurring bills or EMIs yet',
                    subtitle:
                        'Track rent, EMIs, SIPs, subscriptions, or monthly salary with due-date reminders and optional auto-logging.',
                    actionLabel: 'Add First Recurring',
                    onAction: () => _showAddEditSheet(context, ref),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  GlassCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'EST. MONTHLY BILLS',
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                CurrencyFormatter.format(
                                  state.monthlyCommitment,
                                  symbol: currency,
                                ),
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: state.dueItems.isNotEmpty ? p.expenseSoft : p.accentSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${state.dueItems.isNotEmpty ? state.dueItems.length : active.length}',
                                style: TextStyle(
                                  color: state.dueItems.isNotEmpty ? p.expense : p.accent,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                state.dueItems.isNotEmpty ? 'Due Now' : 'Active',
                                style: TextStyle(
                                  color: state.dueItems.isNotEmpty ? p.expense : p.accent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (active.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                      child: Text(
                        'UPCOMING & ACTIVE',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    ...active.map(
                      (item) => _RecurringCard(
                        item: item,
                        currency: currency,
                        isLogging: state.loggingIds.contains(item.id),
                        onEdit: () => _showAddEditSheet(context, ref, existing: item),
                        onToggle: (v) =>
                            ref.read(recurringProvider.notifier).toggleActive(item, v),
                        onLogNow: () async {
                          HapticFeedback.mediumImpact();
                          final ok = await ref.read(recurringProvider.notifier).logNow(item);
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Logged "${item.title}" to ledger')),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                  if (paused.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                      child: Text(
                        'PAUSED',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    ...paused.map(
                      (item) => _RecurringCard(
                        item: item,
                        currency: currency,
                        isLogging: false,
                        onEdit: () => _showAddEditSheet(context, ref, existing: item),
                        onToggle: (v) =>
                            ref.read(recurringProvider.notifier).toggleActive(item, v),
                        onLogNow: null,
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  void _showAddEditSheet(
    BuildContext context,
    WidgetRef ref, {
    RecurringModel? existing,
  }) {
    final accounts = ref.read(accountsProvider).accounts;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create an account first before adding a recurring payment.'),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RecurringEditorSheet(existing: existing),
    );
  }
}

class _RecurringCard extends StatelessWidget {
  final RecurringModel item;
  final String currency;
  final bool isLogging;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onLogNow;

  const _RecurringCard({
    required this.item,
    required this.currency,
    required this.isLogging,
    required this.onEdit,
    required this.onToggle,
    required this.onLogNow,
  });

  String _dueLabel() {
    final days = item.daysUntilDue;
    final dateStr = DateFormat('d MMM').format(item.nextDueDate);
    if (days < 0) return 'Overdue (${-days}d) • $dateStr';
    if (days == 0) return 'Due today • $dateStr';
    if (days == 1) return 'Due tomorrow • $dateStr';
    if (days <= 7) return 'In $days days • $dateStr';
    return 'Next: $dateStr';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isIncome = item.type == TransactionType.income;
    final accentColor = isIncome ? p.income : p.expense;
    final catColor = item.categoryColorValue != null
        ? Color(item.categoryColorValue!)
        : accentColor;
    final iconData = IconResolver.resolve(
      item.categoryIconCodePoint,
      fallback: Icons.event_repeat_rounded,
    );

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: p.isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconData, color: catColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          color: item.isActive ? p.textPrimary : p.textMuted,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.frequency.displayName} • ${item.accountName ?? 'Account'}',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? '+' : '-'}${CurrencyFormatter.format(item.amount, symbol: currency)}',
                      style: TextStyle(
                        color: item.isActive ? accentColor : p.textMuted,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: item.autoLog ? p.incomeSoft : p.surfaceSubtle,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.autoLog ? 'Auto-log' : 'Reminder',
                        style: TextStyle(
                          color: item.autoLog ? p.income : p.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(color: p.divider, height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 14,
                  color: (item.isActive && item.isDueTodayOrOverdue)
                      ? p.expense
                      : p.textSecondary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    item.isActive ? _dueLabel() : 'Paused',
                    style: TextStyle(
                      color: (item.isActive && item.isDueTodayOrOverdue)
                          ? p.expense
                          : p.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (onLogNow != null)
                  TextButton(
                    onPressed: isLogging ? null : onLogNow,
                    style: TextButton.styleFrom(
                      foregroundColor: p.accent,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: isLogging
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.accent,
                            ),
                          )
                        : const Text(
                            'Log now',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                  ),
                SizedBox(
                  height: 28,
                  child: Transform.scale(
                    scale: 0.8,
                    child: Switch(
                      value: item.isActive,
                      onChanged: onToggle,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurringEditorSheet extends ConsumerStatefulWidget {
  final RecurringModel? existing;
  const _RecurringEditorSheet({this.existing});

  @override
  ConsumerState<_RecurringEditorSheet> createState() => _RecurringEditorSheetState();
}

class _RecurringEditorSheetState extends ConsumerState<_RecurringEditorSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  DateTime _startDate = DateTime.now();
  DateTime _nextDueDate = DateTime.now();
  String? _accountId;
  String? _categoryId;
  bool _autoLog = false;
  bool _isActive = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final accounts = ref.read(accountsProvider).accounts;
    final e = widget.existing;
    if (e != null) {
      _titleController.text = e.title;
      _amountController.text = e.amount.toStringAsFixed(e.amount.truncateToDouble() == e.amount ? 0 : 2);
      _noteController.text = e.note ?? '';
      _type = e.type == TransactionType.income ? TransactionType.income : TransactionType.expense;
      _frequency = e.frequency;
      _startDate = e.startDate;
      _nextDueDate = e.nextDueDate;
      _accountId = e.accountId;
      _categoryId = e.categoryId;
      _autoLog = e.autoLog;
      _isActive = e.isActive;
    } else if (accounts.isNotEmpty) {
      _accountId = accounts.first.id;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final initial = isStart ? _startDate : _nextDueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (widget.existing == null) {
          _nextDueDate = picked;
        }
      } else {
        _nextDueDate = picked;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    if (title.isEmpty || amount == null || amount <= 0 || _accountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid title, amount, and account.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final model = RecurringModel(
        id: widget.existing?.id ?? const Uuid().v4(),
        title: title,
        type: _type,
        amount: amount,
        accountId: _accountId!,
        categoryId: _categoryId,
        frequency: _frequency,
        startDate: _startDate,
        nextDueDate: _nextDueDate,
        isActive: _isActive,
        autoLog: _autoLog,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: now,
      );

      if (widget.existing == null) {
        await ref.read(recurringProvider.notifier).addItem(model);
      } else {
        await ref.read(recurringProvider.notifier).updateItem(model);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accounts = ref.watch(accountsProvider).accounts;
    final allCats = ref.watch(transactionsProvider).categories;
    final filteredCats = allCats
        .where((c) => _type == TransactionType.income
            ? c.type == CategoryType.income
            : c.type == CategoryType.expense)
        .toList();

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
        MediaQuery.of(context).viewInsets.bottom + 24,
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
                  widget.existing == null ? 'New Recurring Bill / EMI' : 'Edit Recurring',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (widget.existing != null)
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: p.expense),
                    onPressed: _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            try {
                              await ref
                                  .read(recurringProvider.notifier)
                                  .deleteItem(widget.existing!.id);
                              if (context.mounted) Navigator.pop(context);
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SegmentChoice(
                    label: 'Expense',
                    selected: _type == TransactionType.expense,
                    selectedColor: p.expense,
                    onTap: () => setState(() {
                      _type = TransactionType.expense;
                      _categoryId = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegmentChoice(
                    label: 'Income',
                    selected: _type == TransactionType.income,
                    selectedColor: p.income,
                    onTap: () => setState(() {
                      _type = TransactionType.income;
                      _categoryId = null;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title (e.g. Home Rent, SIP, Netflix)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<RecurringFrequency>(
              value: _frequency,
              decoration: const InputDecoration(labelText: 'Frequency'),
              items: RecurringFrequency.values
                  .map((f) => DropdownMenuItem(value: f, child: Text(f.displayName)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _frequency = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: accounts.any((a) => a.id == _accountId) ? _accountId : accounts.first.id,
              decoration: const InputDecoration(labelText: 'Account'),
              items: accounts
                  .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                  .toList(),
              onChanged: (v) => setState(() => _accountId = v),
            ),
            if (filteredCats.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                value: filteredCats.any((c) => c.id == _categoryId) ? _categoryId : null,
                decoration: const InputDecoration(labelText: 'Category (Optional)'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('None')),
                  ...filteredCats.map(
                    (c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name)),
                  ),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(true),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.border),
                      foregroundColor: p.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text('Start: ${DateFormat('d MMM y').format(_startDate)}',
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(false),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.border),
                      foregroundColor: p.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: Text('Next: ${DateFormat('d MMM y').format(_nextDueDate)}',
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note (Optional)'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Auto-log transaction when due',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                _autoLog
                    ? 'Automatically records to ledger on due date'
                    : 'Reminder-only mode — you approve before logging',
                style: TextStyle(color: p.textSecondary, fontSize: 12),
              ),
              value: _autoLog,
              onChanged: (v) => setState(() => _autoLog = v),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.onAccent,
                      ),
                    )
                  : Text(
                      widget.existing == null ? 'Save recurring item' : 'Update recurring item',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _SegmentChoice({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? selectedColor.withValues(alpha: 0.14) : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? selectedColor : p.border,
            width: 1.2,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? selectedColor : p.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
