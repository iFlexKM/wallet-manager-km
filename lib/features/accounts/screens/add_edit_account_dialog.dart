import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../models/account_model.dart';
import '../providers/account_provider.dart';

class AddEditAccountDialog extends ConsumerStatefulWidget {
  final AccountModel? accountToEdit;

  const AddEditAccountDialog({super.key, this.accountToEdit});

  static Future<void> show(BuildContext context, {AccountModel? accountToEdit}) {
    return showDialog(
      context: context,
      builder: (_) => AddEditAccountDialog(accountToEdit: accountToEdit),
    );
  }

  @override
  ConsumerState<AddEditAccountDialog> createState() => _AddEditAccountDialogState();
}

class _AddEditAccountDialogState extends ConsumerState<AddEditAccountDialog> {
  late TextEditingController _nameController;
  late TextEditingController _balanceController;
  late AccountGroup _selectedGroup;
  late bool _includeInNetWorth;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final acc = widget.accountToEdit;
    _nameController = TextEditingController(text: acc?.name ?? '');
    _balanceController =
        TextEditingController(text: acc != null ? acc.balance.toStringAsFixed(0) : '0');
    _selectedGroup = acc?.group ?? AccountGroup.accounts;
    _includeInNetWorth = acc?.includeInNetWorth ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an account name')),
      );
      return;
    }
    setState(() => _saving = true);
    final balance = double.tryParse(_balanceController.text.trim()) ?? 0.0;
    final now = DateTime.now();
    try {
      if (widget.accountToEdit != null) {
        final existing = widget.accountToEdit!;
        final balanceChanged = (existing.balance - balance).abs() > 0.001;
        if (balanceChanged) {
          await ref.read(accountsProvider.notifier).adjustBalance(
                accountId: existing.id,
                newBalance: balance,
                note: 'Account edit balance change',
              );
        }
        final updated = existing.copyWith(
          name: name,
          group: _selectedGroup,
          balance: balanceChanged ? balance : existing.balance,
          includeInNetWorth: _includeInNetWorth,
          updatedAt: now,
        );
        await ref.read(accountsProvider.notifier).updateAccount(updated);
      } else {
        final newAcc = AccountModel(
          id: const Uuid().v4(),
          name: name,
          group: _selectedGroup,
          balance: balance,
          includeInNetWorth: _includeInNetWorth,
          iconCodePoint: _selectedGroup.iconData.codePoint,
          colorValue: _selectedGroup.isLiability ? 0xFFEF4444 : 0xFF0EA5E9,
          createdAt: now,
          updatedAt: now,
        );
        await ref.read(accountsProvider.notifier).addAccount(newAcc);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save account: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (widget.accountToEdit != null) {
      try {
        await ref.read(accountsProvider.notifier).deleteAccount(widget.accountToEdit!.id);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          final p = context.palette;
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: Text('Cannot Delete Account', style: TextStyle(color: p.expense)),
              content: Text(
                e.toString().replaceAll('Exception: ', ''),
                style: TextStyle(color: p.textPrimary),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('OK', style: TextStyle(color: p.accent)),
                ),
              ],
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEditing = widget.accountToEdit != null;

    return AlertDialog(
      title: Text(
        isEditing ? 'Edit Account' : 'Add New Account',
        style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Account Name'),
              style: TextStyle(color: p.textPrimary),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<AccountGroup>(
              value: _selectedGroup,
              dropdownColor: p.card,
              decoration: const InputDecoration(labelText: 'Group'),
              style: TextStyle(color: p.textPrimary),
              items: AccountGroup.values.map((g) {
                return DropdownMenuItem(
                  value: g,
                  child: Row(
                    children: [
                      Icon(g.iconData, size: 18, color: p.textSecondary),
                      const SizedBox(width: 8),
                      Text(g.displayName),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedGroup = val);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: const InputDecoration(labelText: 'Starting Balance'),
              style: TextStyle(color: p.textPrimary),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Include in Net Worth',
                style: TextStyle(color: p.textPrimary, fontSize: 13.5),
              ),
              value: _includeInNetWorth,
              onChanged: (val) => setState(() => _includeInNetWorth = val),
            ),
          ],
        ),
      ),
      actions: [
        if (isEditing)
          TextButton(
            onPressed: _saving ? null : _delete,
            child: Text('Delete', style: TextStyle(color: p.expense)),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: p.accent,
            foregroundColor: p.onAccent,
          ),
          onPressed: _saving ? null : _save,
          child: _saving
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                )
              : const Text('Save', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

class AdjustBalanceDialog extends ConsumerStatefulWidget {
  final AccountModel account;

  const AdjustBalanceDialog({super.key, required this.account});

  static Future<void> show(BuildContext context, AccountModel account) {
    return showDialog(
      context: context,
      builder: (_) => AdjustBalanceDialog(account: account),
    );
  }

  @override
  ConsumerState<AdjustBalanceDialog> createState() => _AdjustBalanceDialogState();
}

class _AdjustBalanceDialogState extends ConsumerState<AdjustBalanceDialog> {
  late TextEditingController _balanceController;
  late TextEditingController _noteController;
  double _diff = 0.0;

  @override
  void initState() {
    super.initState();
    _balanceController =
        TextEditingController(text: widget.account.balance.toStringAsFixed(2));
    _noteController = TextEditingController(text: 'Modified Bal. adjustment');
  }

  @override
  void dispose() {
    _balanceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _calculateDiff(String val) {
    final newBal = double.tryParse(val) ?? widget.account.balance;
    setState(() => _diff = newBal - widget.account.balance);
  }

  Future<void> _applyAdjustment() async {
    final newBal = double.tryParse(_balanceController.text.trim()) ?? widget.account.balance;
    try {
      await ref.read(accountsProvider.notifier).adjustBalance(
            accountId: widget.account.id,
            newBalance: newBal,
            note: _noteController.text.trim(),
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to adjust balance: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AlertDialog(
      title: Text(
        'Adjust Balance: ${widget.account.name}',
        style: TextStyle(color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Current Balance:', style: TextStyle(color: p.textSecondary, fontSize: 13)),
              Text(
                CurrencyFormatter.format(widget.account.balance),
                style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _balanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(labelText: 'New Actual Balance'),
            style: TextStyle(color: p.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
            onChanged: _calculateDiff,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ledger Adjustment:', style: TextStyle(color: p.textSecondary, fontSize: 12)),
              Text(
                _diff == 0
                    ? 'No change'
                    : CurrencyFormatter.format(_diff, showSign: true),
                style: TextStyle(
                  color: _diff > 0
                      ? p.income
                      : (_diff < 0 ? p.expense : p.textSecondary),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(labelText: 'Reason / Note'),
            style: TextStyle(color: p.textPrimary, fontSize: 13),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: p.accent,
            foregroundColor: p.onAccent,
          ),
          onPressed: _applyAdjustment,
          child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
