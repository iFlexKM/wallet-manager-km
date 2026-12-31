import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/providers/currency_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/glass_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../accounts/providers/account_provider.dart';
import '../models/udhaar_model.dart';
import '../providers/udhaar_provider.dart';

class UdhaarScreen extends ConsumerStatefulWidget {
  const UdhaarScreen({super.key});

  @override
  ConsumerState<UdhaarScreen> createState() => _UdhaarScreenState();
}

class _UdhaarScreenState extends ConsumerState<UdhaarScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  UdhaarStatus? _statusFilter = UdhaarStatus.pending; // null = All

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final state = ref.watch(udhaarProvider);
    final currency = ref.watch(currencySymbolProvider);
    final summary = state.summary;

    final currentType =
        _tabController.index == 0 ? UdhaarType.lent : UdhaarType.borrowed;
    final baseList =
        currentType == UdhaarType.lent ? state.lentEntries : state.borrowedEntries;
    final filtered = _statusFilter == null
        ? baseList
        : baseList.where((e) => e.status == _statusFilter).toList();

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: const Text('Udhaar Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add entry',
            onPressed: () => _showEditorSheet(context, defaultType: currentType),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'To Receive (${state.lentEntries.where((e) => e.isPending).length})'),
            Tab(text: 'To Pay (${state.borrowedEntries.where((e) => e.isPending).length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEditorSheet(context, defaultType: currentType),
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          currentType == UdhaarType.lent ? 'Add Lent' : 'Add Borrowed',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: RefreshIndicator(
        color: p.accent,
        onRefresh: () => ref.read(udhaarProvider.notifier).load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TO RECEIVE',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatter.format(summary.toReceivePending, symbol: currency),
                          style: TextStyle(
                            color: p.income,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TO PAY',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatter.format(summary.toPayPending, symbol: currency),
                          style: TextStyle(
                            color: p.expense,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _FilterPill(
                  label: 'Pending',
                  selected: _statusFilter == UdhaarStatus.pending,
                  onTap: () => setState(() => _statusFilter = UdhaarStatus.pending),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Settled',
                  selected: _statusFilter == UdhaarStatus.settled,
                  onTap: () => setState(() => _statusFilter = UdhaarStatus.settled),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'All',
                  selected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 32),
                child: AppEmptyState(
                  icon: Icons.handshake_outlined,
                  title: currentType == UdhaarType.lent
                      ? 'No lent entries here'
                      : 'No borrowed entries here',
                  subtitle:
                      'Keep track of money shared with friends or family and settle entries with one tap.',
                  actionLabel: 'Add Entry',
                  onAction: () => _showEditorSheet(context, defaultType: currentType),
                ),
              )
            else
              ...filtered.map(
                (entry) => _UdhaarCard(
                  entry: entry,
                  currency: currency,
                  onEdit: () => _showEditorSheet(context, existing: entry),
                  onSettle: entry.isPending
                      ? () => _showSettleDialog(context, entry, currency)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showEditorSheet(
    BuildContext context, {
    UdhaarModel? existing,
    UdhaarType defaultType = UdhaarType.lent,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _UdhaarEditorSheet(
        existing: existing,
        defaultType: defaultType,
      ),
    );
  }

  void _showSettleDialog(
    BuildContext context,
    UdhaarModel entry,
    String currency,
  ) {
    final accounts = ref.read(accountsProvider).accounts;
    bool recordInLedger = accounts.isNotEmpty;
    String? selectedAccountId = accounts.isNotEmpty ? accounts.first.id : null;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final p = ctx.palette;
          final isReceiving = entry.type == UdhaarType.lent;
          return AlertDialog(
            title: const Text('Mark as settled?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isReceiving
                      ? 'Confirm you received ${CurrencyFormatter.format(entry.amount, symbol: currency)} from ${entry.personName}.'
                      : 'Confirm you repaid ${CurrencyFormatter.format(entry.amount, symbol: currency)} to ${entry.personName}.',
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                if (accounts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Also record in ledger',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      isReceiving
                          ? 'Adds an income entry to selected account'
                          : 'Adds an expense entry to selected account',
                      style: TextStyle(color: p.textSecondary, fontSize: 13),
                    ),
                    value: recordInLedger,
                    onChanged: isSaving
                        ? null
                        : (v) => setDialogState(() => recordInLedger = v),
                  ),
                  if (recordInLedger) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedAccountId,
                      decoration: const InputDecoration(labelText: 'Account'),
                      items: accounts
                          .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                          .toList(),
                      onChanged: isSaving
                          ? null
                          : (v) => setDialogState(() => selectedAccountId = v),
                    ),
                  ],
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.income,
                  foregroundColor: p.onAccent,
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        setDialogState(() => isSaving = true);
                        try {
                          HapticFeedback.mediumImpact();
                          await ref.read(udhaarProvider.notifier).markSettled(
                                entry: entry,
                                recordInLedger: recordInLedger,
                                accountId: selectedAccountId,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() => isSaving = false);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text('Could not settle entry: $e')),
                            );
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Mark settled'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.accent : p.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? p.accent : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? p.onAccent : p.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _UdhaarCard extends StatelessWidget {
  final UdhaarModel entry;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback? onSettle;

  const _UdhaarCard({
    required this.entry,
    required this.currency,
    required this.onEdit,
    this.onSettle,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLent = entry.type == UdhaarType.lent;
    final tone = entry.isSettled
        ? p.textMuted
        : (isLent ? p.income : p.expense);

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: tone.withValues(alpha: 0.15),
                  child: Text(
                    entry.personName.isNotEmpty
                        ? entry.personName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: tone,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.personName,
                        style: TextStyle(
                          color: entry.isSettled ? p.textSecondary : p.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          decoration:
                              entry.isSettled ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${DateFormat('d MMM y').format(entry.date)}'
                        '${entry.note != null && entry.note!.isNotEmpty ? ' • ${entry.note}' : ''}',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Text(
                  CurrencyFormatter.format(entry.amount, symbol: currency),
                  style: TextStyle(
                    color: tone,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: entry.isSettled
                        ? p.surfaceSubtle
                        : (entry.isOverdue ? p.expenseSoft : p.accentSoft),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    entry.isSettled
                        ? 'Settled'
                        : (entry.dueDate != null
                            ? '${entry.isOverdue ? 'Overdue' : 'Due'}: ${DateFormat('d MMM').format(entry.dueDate!)}'
                            : 'Pending'),
                    style: TextStyle(
                      color: entry.isSettled
                          ? p.textSecondary
                          : (entry.isOverdue ? p.expense : p.accent),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                if (onSettle != null)
                  TextButton.icon(
                    onPressed: onSettle,
                    style: TextButton.styleFrom(
                      foregroundColor: p.income,
                      backgroundColor: p.incomeSoft,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 15),
                    label: const Text(
                      'Mark Settled',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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

class _UdhaarEditorSheet extends ConsumerStatefulWidget {
  final UdhaarModel? existing;
  final UdhaarType defaultType;

  const _UdhaarEditorSheet({
    this.existing,
    required this.defaultType,
  });

  @override
  ConsumerState<_UdhaarEditorSheet> createState() => _UdhaarEditorSheetState();
}

class _UdhaarEditorSheetState extends ConsumerState<_UdhaarEditorSheet> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late UdhaarType _type;
  DateTime _date = DateTime.now();
  DateTime? _dueDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.defaultType;
    if (e != null) {
      _nameCtrl.text = e.personName;
      _amountCtrl.text =
          e.amount.toStringAsFixed(e.amount.truncateToDouble() == e.amount ? 0 : 2);
      _noteCtrl.text = e.note ?? '';
      _date = e.date;
      _dueDate = e.dueDate;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (name.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a person name and a valid amount.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final entry = UdhaarModel(
        id: widget.existing?.id ?? const Uuid().v4(),
        type: _type,
        personName: name,
        amount: amount,
        date: _date,
        dueDate: _dueDate,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        status: widget.existing?.status ?? UdhaarStatus.pending,
        settledAt: widget.existing?.settledAt,
        linkedTransactionId: widget.existing?.linkedTransactionId,
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: now,
      );

      if (widget.existing == null) {
        await ref.read(udhaarProvider.notifier).addEntry(entry);
      } else {
        await ref.read(udhaarProvider.notifier).updateEntry(entry);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
                  widget.existing == null ? 'New Udhaar Entry' : 'Edit Entry',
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
                                  .read(udhaarProvider.notifier)
                                  .deleteEntry(widget.existing!.id);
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
                  child: _TypeBtn(
                    label: 'To Receive (Lent)',
                    selected: _type == UdhaarType.lent,
                    color: p.income,
                    onTap: () => setState(() => _type = UdhaarType.lent),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TypeBtn(
                    label: 'To Pay (Borrowed)',
                    selected: _type == UdhaarType.borrowed,
                    color: p.expense,
                    onTap: () => setState(() => _type = UdhaarType.borrowed),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Person Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.border),
                      foregroundColor: p.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.calendar_today_rounded, size: 15),
                    label: Text('Date: ${DateFormat('d MMM y').format(_date)}',
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) setState(() => _dueDate = picked);
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.border),
                      foregroundColor: p.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.event_rounded, size: 15),
                    label: Text(
                      _dueDate != null
                          ? 'Due: ${DateFormat('d MMM').format(_dueDate!)}'
                          : 'Due (Opt.)',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (Optional)'),
            ),
            const SizedBox(height: 20),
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
                      widget.existing == null ? 'Save entry' : 'Update entry',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeBtn({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : p.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? color : p.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
