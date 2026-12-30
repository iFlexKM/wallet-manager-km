import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/services/receipt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../accounts/models/account_model.dart';
import '../../accounts/providers/account_provider.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/amount_calculator_keypad.dart';
import 'receipt_preview_screen.dart';

class TransactionFormModal extends ConsumerStatefulWidget {
  final TransactionType initialType;
  final TransactionModel? transactionToEdit;

  const TransactionFormModal({
    super.key,
    this.initialType = TransactionType.expense,
    this.transactionToEdit,
  });

  static Future<void> show(
    BuildContext context, {
    TransactionType initialType = TransactionType.expense,
    TransactionModel? transactionToEdit,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionFormModal(
        initialType: transactionToEdit?.type ?? initialType,
        transactionToEdit: transactionToEdit,
      ),
    );
  }

  @override
  ConsumerState<TransactionFormModal> createState() =>
      _TransactionFormModalState();
}

class _TransactionFormModalState extends ConsumerState<TransactionFormModal> {
  late TransactionType _selectedType;
  late DateTime _selectedDateTime;
  String? _selectedAccountId;
  String? _selectedToAccountId;
  String? _selectedCategoryId;
  String _amountString = '0';
  late final TextEditingController _noteController;
  String? _receiptPath; // Portable relative path (or legacy absolute path)
  File? _receiptPreviewFile;
  bool _showKeypad = true;
  bool _saving = false;
  String? _inlineError;

  bool get _isEditing => widget.transactionToEdit != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.transactionToEdit;
    if (edit != null) {
      _selectedType = edit.type;
      _selectedDateTime = edit.dateTime;
      _selectedAccountId = edit.accountId;
      _selectedToAccountId = edit.toAccountId;
      _selectedCategoryId = edit.categoryId;
      _amountString = edit.amount % 1 == 0
          ? edit.amount.toInt().toString()
          : edit.amount.toString();
      _noteController = TextEditingController(text: edit.note ?? '');
      _receiptPath = edit.effectiveReceiptPath;
      _showKeypad = false;
      _loadReceiptPreview();
    } else {
      _selectedType = widget.initialType;
      _selectedDateTime = DateTime.now();
      _noteController = TextEditingController();
      _showKeypad = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final accounts = ref.read(accountsProvider).accounts;
        if (accounts.isNotEmpty) {
          setState(() {
            _selectedAccountId = accounts.first.id;
            if (accounts.length > 1) {
              _selectedToAccountId = accounts[1].id;
            }
          });
        }
        _selectDefaultCategory();
      });
    }
  }

  void _selectDefaultCategory() {
    if (_selectedType == TransactionType.transfer) return;
    final cats = ref.read(transactionsProvider).categories;
    final matched =
        cats.where((c) => c.type.name == _selectedType.name).toList();
    if (matched.isNotEmpty && mounted) {
      setState(() => _selectedCategoryId = matched.first.id);
    }
  }

  Future<void> _loadReceiptPreview() async {
    final file = await ReceiptService.instance.resolveReceiptFile(_receiptPath);
    if (!mounted) return;
    setState(() => _receiptPreviewFile = file);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _addPreset(int add) {
    HapticFeedback.lightImpact();
    final cur = double.tryParse(_amountString) ?? 0;
    final next = cur + add;
    setState(() {
      _amountString = next % 1 == 0 ? next.toInt().toString() : next.toStringAsFixed(2);
    });
  }

  Future<void> _pickReceipt(ImageSource source) async {
    final savedRelativePath = await ReceiptService.instance.pickAndSaveReceipt(source);
    if (savedRelativePath == null) return;
    setState(() => _receiptPath = savedRelativePath);
    await _loadReceiptPreview();
  }

  void _showReceiptSourceSheet() {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: p.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: p.accent),
                title: Text('Take Photo', style: TextStyle(color: p.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickReceipt(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: p.accent),
                title: Text('Choose from Gallery', style: TextStyle(color: p.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickReceipt(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (!mounted) return;
    setState(() {
      _selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _selectedDateTime.hour,
        time?.minute ?? _selectedDateTime.minute,
      );
    });
  }

  Future<void> _createDefaultCashAccount() async {
    final now = DateTime.now();
    final cash = AccountModel(
      id: const Uuid().v4(),
      name: 'Cash',
      group: AccountGroup.cash,
      balance: 0.0,
      iconCodePoint: AccountGroup.cash.iconData.codePoint,
      colorValue: 0xFF10B981,
      includeInNetWorth: true,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(accountsProvider.notifier).addAccount(cash);
    if (!mounted) return;
    setState(() {
      _selectedAccountId = cash.id;
      _inlineError = null;
    });
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountString);
    if (amount == null || amount <= 0) {
      setState(() => _inlineError = 'Please enter an amount greater than 0.');
      return;
    }

    final accounts = ref.read(accountsProvider).accounts;
    if (accounts.isEmpty || _selectedAccountId == null) {
      setState(() => _inlineError = 'No account selected. Create a Cash account to save.');
      return;
    }

    if (_selectedType == TransactionType.transfer) {
      if (_selectedToAccountId == null || _selectedToAccountId == _selectedAccountId) {
        setState(() => _inlineError = 'Choose two different accounts for transfer.');
        return;
      }
    }

    setState(() {
      _inlineError = null;
      _saving = true;
    });
    try {
      final now = DateTime.now();
      final edit = widget.transactionToEdit;
      final tx = TransactionModel(
        id: edit?.id ?? const Uuid().v4(),
        type: _selectedType,
        amount: amount,
        dateTime: _selectedDateTime,
        accountId: _selectedAccountId!,
        toAccountId: _selectedType == TransactionType.transfer ? _selectedToAccountId : null,
        categoryId: _selectedType == TransactionType.transfer ? null : _selectedCategoryId,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        photoPath: null,
        receiptPath: _receiptPath,
        recurringId: edit?.recurringId,
        isModifiedBalanceAdjustment: edit?.isModifiedBalanceAdjustment ?? false,
        createdAt: edit?.createdAt ?? now,
        updatedAt: now,
      );

      if (edit == null) {
        await AppDatabase.instance.insertTransaction(tx);
      } else {
        await AppDatabase.instance.updateTransaction(edit, tx);
      }

      HapticFeedback.mediumImpact();
      await ref.read(transactionsProvider.notifier).loadTransactions();
      await ref.read(accountsProvider.notifier).loadAccounts();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final edit = widget.transactionToEdit;
    if (edit == null) return;
    await AppDatabase.instance.deleteTransaction(edit.id);
    await ref.read(transactionsProvider.notifier).loadTransactions();
    await ref.read(accountsProvider.notifier).loadAccounts();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final accounts = ref.watch(accountsProvider).accounts;
    final allCats = ref.watch(transactionsProvider).categories;
    final cats = _selectedType == TransactionType.transfer
        ? const []
        : allCats.where((c) => c.type.name == _selectedType.name).toList();

    final accentTone = switch (_selectedType) {
      TransactionType.expense => p.expense,
      TransactionType.income => p.income,
      TransactionType.transfer => p.transfer,
    };

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.93,
      ),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: p.border),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            // Header row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
              child: Row(
                children: [
                  Text(
                    _isEditing ? 'Edit Transaction' : 'Quick Add',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, color: p.expense),
                      onPressed: _delete,
                    ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: p.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Segmented Expense / Income / Transfer toggle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: TransactionType.values.map((t) {
                    final selected = _selectedType == t;
                    final tone = switch (t) {
                      TransactionType.expense => p.expense,
                      TransactionType.income => p.income,
                      TransactionType.transfer => p.transfer,
                    };
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedType = t;
                            _selectedCategoryId = null;
                          });
                          _selectDefaultCategory();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: selected ? p.card : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: selected ? Border.all(color: p.border) : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            t.displayName,
                            style: TextStyle(
                              color: selected ? tone : p.textSecondary,
                              fontSize: 13,
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  14,
                  16,
                  _showKeypad ? 8 : MediaQuery.of(context).viewInsets.bottom + 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Large amount display
                    GestureDetector(
                      onTap: () => setState(() => _showKeypad = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  symbol,
                                  style: TextStyle(
                                    color: accentTone,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _amountString,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 40,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.2,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              alignment: WrapAlignment.center,
                              children: [20, 50, 100, 500].map((v) {
                                return ActionChip(
                                  label: Text(
                                    '+$symbol$v',
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  backgroundColor: p.surfaceSubtle,
                                  side: BorderSide(color: p.border),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _addPreset(v),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Horizontal category chips
                    if (cats.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: cats.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final cat = cats[idx];
                            final selected = _selectedCategoryId == cat.id;
                            final color = Color(cat.colorValue);
                            return InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedCategoryId = cat.id);
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: selected ? color.withValues(alpha: 0.16) : p.card,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected ? color : p.border,
                                    width: selected ? 1.4 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      IconResolver.resolve(cat.iconCodePoint),
                                      size: 16,
                                      color: selected ? color : p.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      cat.name,
                                      style: TextStyle(
                                        color: selected ? color : p.textPrimary,
                                        fontSize: 12.5,
                                        fontWeight:
                                            selected ? FontWeight.w700 : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // Account & To Account pickers
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: accounts.any((a) => a.id == _selectedAccountId)
                                ? _selectedAccountId
                                : (accounts.isNotEmpty ? accounts.first.id : null),
                            decoration: InputDecoration(
                              labelText: _selectedType == TransactionType.transfer
                                  ? 'From'
                                  : 'Account',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: accounts
                                .map((a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(a.name, overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedAccountId = v),
                          ),
                        ),
                        if (_selectedType == TransactionType.transfer) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: accounts.any((a) => a.id == _selectedToAccountId)
                                  ? _selectedToAccountId
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'To',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              items: accounts
                                  .map((a) => DropdownMenuItem(
                                        value: a.id,
                                        child: Text(a.name, overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() => _selectedToAccountId = v),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Date & Receipt row
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickDateTime,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: p.border),
                              foregroundColor: p.textPrimary,
                              backgroundColor: p.card,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(Icons.schedule_rounded, size: 16, color: p.accent),
                            label: Text(
                              DateFormat('d MMM, h:mm a').format(_selectedDateTime),
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: _receiptPath != null
                              ? () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReceiptPreviewScreen(
                                        storedPath: _receiptPath!,
                                        onReplace: (newPath) async {
                                          setState(() => _receiptPath = newPath);
                                          await _loadReceiptPreview();
                                        },
                                        onDelete: () async {
                                          setState(() {
                                            _receiptPath = null;
                                            _receiptPreviewFile = null;
                                          });
                                        },
                                      ),
                                    ),
                                  );
                                }
                              : _showReceiptSourceSheet,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: _receiptPath != null ? p.accent : p.border,
                            ),
                            foregroundColor:
                                _receiptPath != null ? p.accent : p.textPrimary,
                            backgroundColor:
                                _receiptPath != null ? p.accentSoft : p.card,
                            padding: const EdgeInsets.symmetric(
                              vertical: 11,
                              horizontal: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            _receiptPath != null
                                ? Icons.receipt_long_rounded
                                : Icons.add_a_photo_outlined,
                            size: 16,
                          ),
                          label: Text(
                            _receiptPath != null ? 'Receipt' : 'Attach',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),

                    if (_receiptPreviewFile != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              _receiptPreviewFile!,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Receipt attached offline',
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _receiptPath = null;
                              _receiptPreviewFile = null;
                            }),
                            child: Text('Remove', style: TextStyle(color: p.expense)),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteController,
                      onTap: () => setState(() => _showKeypad = false),
                      style: TextStyle(color: p.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Add a note (optional)',
                        prefixIcon: Icon(Icons.notes_rounded, color: p.textMuted, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Custom numeric keypad
            if (_showKeypad)
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color: p.card,
                  border: Border(top: BorderSide(color: p.border)),
                ),
                child: AmountCalculatorKeypad(
                  initialValue: _amountString,
                  onChanged: (val) => setState(() {
                    _amountString = val;
                    _inlineError = null;
                  }),
                ),
              ),

            if (_inlineError != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: p.expenseSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.expense.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, color: p.expense, size: 17),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _inlineError!,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (accounts.isEmpty)
                      TextButton(
                        onPressed: _createDefaultCashAccount,
                        style: TextButton.styleFrom(
                          foregroundColor: p.accent,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text(
                          'Create Cash',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              ),

            // Save button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _saving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.onAccent,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Update Transaction' : 'Save Transaction',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
