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
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../accounts/models/account_model.dart';
import '../../accounts/providers/account_provider.dart';
import '../../recurring/screens/recurring_screen.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/amount_calculator_keypad.dart';
import 'receipt_preview_screen.dart';

/// Fast, calm Quiet Ledger transaction entry:
/// large amount, type segmented control, category & account chips,
/// custom keypad, and one Save button (< 5 seconds for a normal expense).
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
    return Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => TransactionFormModal(
          initialType: transactionToEdit?.type ?? initialType,
          transactionToEdit: transactionToEdit,
        ),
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
  String? _selectedSubCategory;
  String _amountString = '0';

  late final TextEditingController _noteController;
  final FocusNode _noteFocus = FocusNode();

  String? _receiptPath;
  File? _receiptPreviewFile;
  bool _saving = false;
  bool _copiedAsNew = false;
  bool _showNoteField = false;
  String? _inlineError;

  bool get _isEditing => widget.transactionToEdit != null && !_copiedAsNew;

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
      _selectedSubCategory = edit.subCategory;
      _amountString = edit.amount % 1 == 0
          ? edit.amount.toInt().toString()
          : edit.amount.toString();
      _noteController = TextEditingController(text: edit.note ?? '');
      _showNoteField = (edit.note ?? '').trim().isNotEmpty;
      _receiptPath = edit.effectiveReceiptPath;
      _loadReceiptPreview();
    } else {
      _selectedType = widget.initialType;
      _selectedDateTime = DateTime.now();
      _noteController = TextEditingController();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final accounts = ref.read(accountsProvider).accounts;
        if (accounts.isNotEmpty && mounted) {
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
    final cats = ref
        .read(transactionsProvider)
        .categories
        .where((c) => c.type.name == _selectedType.name)
        .toList();
    if (cats.isNotEmpty && mounted) {
      setState(() {
        _selectedCategoryId = cats.first.id;
        _selectedSubCategory = null;
      });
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
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _pickReceipt(ImageSource source) async {
    final savedRelativePath =
        await ReceiptService.instance.pickAndSaveReceipt(source);
    if (savedRelativePath == null) return;
    setState(() => _receiptPath = savedRelativePath);
    await _loadReceiptPreview();
  }

  void _showReceiptSourceSheet() {
    final p = context.palette;
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: p.accent),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickReceipt(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: p.accent),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickReceipt(ImageSource.gallery);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateTime() async {
    FocusScope.of(context).unfocus();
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
      colorValue: AppColors.income.toARGB32(),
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
    if (_saving) return;
    final amount = double.tryParse(_amountString);
    if (amount == null || amount <= 0) {
      setState(() => _inlineError = 'Enter an amount greater than 0.');
      return;
    }

    final accounts = ref.read(accountsProvider).accounts;
    if (accounts.isEmpty || _selectedAccountId == null) {
      setState(() => _inlineError = 'Create an account to save this entry.');
      return;
    }

    if (_selectedType == TransactionType.transfer &&
        (_selectedToAccountId == null ||
            _selectedToAccountId == _selectedAccountId)) {
      setState(() => _inlineError = 'Choose two different accounts for transfer.');
      return;
    }

    setState(() {
      _inlineError = null;
      _saving = true;
    });
    try {
      final now = DateTime.now();
      final edit = _isEditing ? widget.transactionToEdit : null;
      final noteText = _noteController.text.trim();
      final tx = TransactionModel(
        id: edit?.id ?? const Uuid().v4(),
        type: _selectedType,
        amount: amount,
        dateTime: _selectedDateTime,
        accountId: _selectedAccountId!,
        toAccountId:
            _selectedType == TransactionType.transfer ? _selectedToAccountId : null,
        categoryId:
            _selectedType == TransactionType.transfer ? null : _selectedCategoryId,
        subCategory:
            _selectedType == TransactionType.transfer ? null : _selectedSubCategory,
        note: noteText.isEmpty ? null : noteText,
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
    } catch (e) {
      if (mounted) {
        setState(() => _inlineError = 'Could not save transaction. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_saving) return;
    final edit = widget.transactionToEdit;
    if (edit == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text('This removes the entry and updates your account balance.'),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await AppDatabase.instance.deleteTransaction(edit.id);
      await ref.read(transactionsProvider.notifier).loadTransactions();
      await ref.read(accountsProvider.notifier).loadAccounts();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _copyAsNew() {
    if (_saving) return;
    HapticFeedback.selectionClick();
    setState(() {
      _copiedAsNew = true;
      _selectedDateTime = DateTime.now();
      _inlineError = null;
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Copied as a new entry — tap Save to record.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Color _accentForType(TransactionType t, AppPalette p) {
    switch (t) {
      case TransactionType.income:
        return p.income;
      case TransactionType.expense:
        return p.expense;
      case TransactionType.transfer:
        return p.transfer;
    }
  }

  String _dateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    if (d == today) return 'Today, ${DateFormat('h:mm a').format(dt)}';
    if (d == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${DateFormat('h:mm a').format(dt)}';
    }
    return DateFormat('d MMM, h:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final symbol = ref.watch(currencySymbolProvider);
    final accounts = ref.watch(accountsProvider).accounts;
    final allCats = ref.watch(transactionsProvider).categories;
    final cats = _selectedType == TransactionType.transfer
        ? const <CategoryModel>[]
        : allCats.where((c) => c.type.name == _selectedType.name).toList();
    final typeColor = _accentForType(_selectedType, p);

    final prefix = _selectedType == TransactionType.income
        ? '+'
        : (_selectedType == TransactionType.expense ? '−' : '');

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isEditing ? 'Edit transaction' : 'Add transaction'),
        actions: [
          if (_isEditing) ...[
            IconButton(
              tooltip: 'Copy as new',
              icon: const Icon(Icons.copy_outlined, size: 20),
              onPressed: _saving ? null : _copyAsNew,
            ),
            IconButton(
              tooltip: 'Delete transaction',
              icon: Icon(Icons.delete_outline_rounded, color: p.expense, size: 22),
              onPressed: _saving ? null : _delete,
            ),
          ] else
            IconButton(
              tooltip: 'Recurring bills',
              icon: const Icon(Icons.event_repeat_outlined, size: 20),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RecurringScreen()),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.side,
                  AppSpacing.sm,
                  AppSpacing.side,
                  AppSpacing.md,
                ),
                children: [
                  // Segmented control: Expense / Income / Transfer
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                      border: Border.all(color: p.border, width: 1),
                    ),
                    child: Row(
                      children: [
                        TransactionType.expense,
                        TransactionType.income,
                        TransactionType.transfer,
                      ].map((t) {
                        final selected = _selectedType == t;
                        final label = switch (t) {
                          TransactionType.expense => 'Expense',
                          TransactionType.income => 'Income',
                          TransactionType.transfer => 'Transfer',
                        };
                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedType = t;
                                _selectedCategoryId = null;
                                _selectedSubCategory = null;
                                _inlineError = null;
                              });
                              _selectDefaultCategory();
                            },
                            child: AnimatedContainer(
                              duration: AppSpacing.motionDuration,
                              constraints: const BoxConstraints(minHeight: 40),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected ? p.card : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                                border: selected
                                    ? Border.all(color: p.border, width: 1)
                                    : null,
                              ),
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption(
                                  selected ? _accentForType(t, p) : p.textSecondary,
                                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Large amount display
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$prefix$symbol$_amountString',
                        style: AppTypography.display(
                          typeColor,
                          weight: FontWeight.w600,
                          tabular: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Category chips (for Expense/Income)
                  if (_selectedType != TransactionType.transfer) ...[
                    Text(
                      'Category',
                      style: AppTypography.caption(p.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: cats.map((cat) {
                          final selected = cat.id == _selectedCategoryId;
                          return Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: ChoiceChip(
                              avatar: Icon(
                                IconResolver.resolve(cat.iconCodePoint),
                                size: 16,
                                color: selected ? p.onAccent : p.textSecondary,
                              ),
                              label: Text(
                                cat.name,
                                style: AppTypography.caption(
                                  selected ? p.onAccent : p.textPrimary,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: p.accent,
                              backgroundColor: p.card,
                              side: BorderSide(
                                color: selected ? p.accent : p.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _selectedCategoryId = cat.id;
                                  _selectedSubCategory = null;
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // Account chips
                  Text(
                    _selectedType == TransactionType.transfer
                        ? 'From account'
                        : 'Account',
                    style: AppTypography.caption(p.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (accounts.isEmpty)
                    OutlinedButton.icon(
                      onPressed: _createDefaultCashAccount,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Create Cash account'),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: accounts.map((acc) {
                          final selected = acc.id == _selectedAccountId;
                          return Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: ChoiceChip(
                              label: Text(
                                acc.name,
                                style: AppTypography.caption(
                                  selected ? p.onAccent : p.textPrimary,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: p.accent,
                              backgroundColor: p.card,
                              side: BorderSide(
                                color: selected ? p.accent : p.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _selectedAccountId = acc.id;
                                  _inlineError = null;
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                  // To account chips (Transfer only)
                  if (_selectedType == TransactionType.transfer &&
                      accounts.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'To account',
                      style: AppTypography.caption(p.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: accounts.map((acc) {
                          final selected = acc.id == _selectedToAccountId;
                          return Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: ChoiceChip(
                              label: Text(
                                acc.name,
                                style: AppTypography.caption(
                                  selected ? p.onAccent : p.textPrimary,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: p.accent,
                              backgroundColor: p.card,
                              side: BorderSide(
                                color: selected ? p.accent : p.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _selectedToAccountId = acc.id;
                                  _inlineError = null;
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),

                  // Compact metadata strip: Date, Note, Receipt
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      ActionChip(
                        avatar: Icon(Icons.calendar_today_outlined, size: 15, color: p.textSecondary),
                        label: Text(
                          _dateLabel(_selectedDateTime),
                          style: AppTypography.caption(p.textPrimary),
                        ),
                        backgroundColor: p.card,
                        side: BorderSide(color: p.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        onPressed: _pickDateTime,
                      ),
                      ActionChip(
                        avatar: Icon(
                          _showNoteField ? Icons.notes_rounded : Icons.edit_note_rounded,
                          size: 16,
                          color: p.textSecondary,
                        ),
                        label: Text(
                          _noteController.text.trim().isNotEmpty ? 'Edit note' : 'Note',
                          style: AppTypography.caption(p.textPrimary),
                        ),
                        backgroundColor: p.card,
                        side: BorderSide(color: p.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        onPressed: () {
                          setState(() => _showNoteField = !_showNoteField);
                          if (_showNoteField) {
                            WidgetsBinding.instance.addPostFrameCallback(
                              (_) => _noteFocus.requestFocus(),
                            );
                          } else {
                            FocusScope.of(context).unfocus();
                          }
                        },
                      ),
                      ActionChip(
                        avatar: Icon(
                          _receiptPath != null
                              ? Icons.receipt_rounded
                              : Icons.camera_alt_outlined,
                          size: 15,
                          color: _receiptPath != null ? p.accent : p.textSecondary,
                        ),
                        label: Text(
                          _receiptPath != null ? 'Receipt attached' : 'Receipt',
                          style: AppTypography.caption(
                            _receiptPath != null ? p.accent : p.textPrimary,
                          ),
                        ),
                        backgroundColor: p.card,
                        side: BorderSide(
                          color: _receiptPath != null ? p.accent : p.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                      ),
                    ],
                  ),

                  if (_showNoteField) ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _noteController,
                      focusNode: _noteFocus,
                      style: AppTypography.body(p.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Add a short note (optional)',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],

                  if (_receiptPreviewFile != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            _receiptPreviewFile!,
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Receipt stored privately on device',
                            style: AppTypography.caption(p.textSecondary),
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

                  if (_inlineError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _inlineError!,
                      style: AppTypography.caption(p.expense, weight: FontWeight.w500),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),

            // Docked keypad + single Save button
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.side,
                AppSpacing.sm,
                AppSpacing.side,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AmountCalculatorKeypad(
                    initialValue: _amountString,
                    onChanged: (val) => setState(() {
                      _amountString = val;
                      _inlineError = null;
                    }),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.onAccent,
                            ),
                          )
                        : Text(_isEditing ? 'Save changes' : 'Save'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
