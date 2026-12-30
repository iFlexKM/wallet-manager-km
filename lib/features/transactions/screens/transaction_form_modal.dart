import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/currency_provider.dart';
import '../../../core/services/receipt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/neo_widgets.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/icon_resolver.dart';
import '../../accounts/models/account_model.dart';
import '../../accounts/providers/account_provider.dart';
import '../../recurring/screens/recurring_screen.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../widgets/amount_calculator_keypad.dart';
import 'receipt_preview_screen.dart';

enum _DockedPanel {
  none,
  amount,
  category,
  account,
  toAccount,
}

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
  static const String _prefBookmarkedIds = 'pref_bookmarked_tx_ids';

  late TransactionType _selectedType;
  late DateTime _selectedDateTime;
  String? _selectedAccountId;
  String? _selectedToAccountId;
  String? _selectedCategoryId;
  String? _selectedSubCategory;
  String _amountString = '0';
  int _keypadSeed = 0;

  late final TextEditingController _noteController;
  late final TextEditingController _descriptionController;
  final FocusNode _noteFocus = FocusNode();
  final FocusNode _descriptionFocus = FocusNode();

  String? _receiptPath;
  File? _receiptPreviewFile;
  _DockedPanel _activePanel = _DockedPanel.amount;
  bool _saving = false;
  bool _isBookmarked = false;
  bool _copiedAsNew = false;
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

      final parts = (edit.note ?? '').split('\n');
      _noteController = TextEditingController(
        text: parts.isNotEmpty ? parts.first : '',
      );
      _descriptionController = TextEditingController(
        text: parts.length > 1 ? parts.sublist(1).join('\n') : '',
      );

      _receiptPath = edit.effectiveReceiptPath;
      _activePanel = _DockedPanel.none;
      _loadReceiptPreview();
      _loadBookmarkState(edit.id);
    } else {
      _selectedType = widget.initialType;
      _selectedDateTime = DateTime.now();
      _noteController = TextEditingController();
      _descriptionController = TextEditingController();
      _activePanel = _DockedPanel.amount;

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

  Future<void> _loadBookmarkState(String txId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_prefBookmarkedIds) ?? const [];
    if (!mounted) return;
    setState(() => _isBookmarked = list.contains(txId));
  }

  Future<void> _toggleBookmark({String? targetId}) async {
    HapticFeedback.selectionClick();
    final id = targetId ?? widget.transactionToEdit?.id;
    if (id == null) {
      setState(() => _isBookmarked = !_isBookmarked);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.from(prefs.getStringList(_prefBookmarkedIds) ?? const []);
    final nextState = !list.contains(id);
    if (nextState) {
      list.add(id);
    } else {
      list.remove(id);
    }
    await prefs.setStringList(_prefBookmarkedIds, list);
    if (!mounted) return;
    setState(() => _isBookmarked = nextState);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(nextState ? 'Bookmarked transaction' : 'Removed bookmark'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _selectDefaultCategory() {
    if (_selectedType == TransactionType.transfer) return;
    final cats = ref.read(transactionsProvider).categories;
    final matched =
        cats.where((c) => c.type.name == _selectedType.name).toList();
    if (matched.isNotEmpty && mounted) {
      final first = matched.first;
      final subs = CategoryModel.subcategoriesFor(first);
      setState(() {
        _selectedCategoryId = first.id;
        _selectedSubCategory = subs.isNotEmpty ? subs.first : null;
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
    _descriptionController.dispose();
    _noteFocus.dispose();
    _descriptionFocus.dispose();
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
    _dismissKeyboard();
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
                title: Text('Choose from Gallery',
                    style: TextStyle(color: p.textPrimary)),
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
    _dismissKeyboard();
    setState(() => _activePanel = _DockedPanel.none);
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

  String? _composeNoteText() {
    final n = _noteController.text.trim();
    final d = _descriptionController.text.trim();
    if (n.isEmpty && d.isEmpty) return null;
    if (d.isEmpty) return n;
    return '$n\n$d';
  }

  Future<void> _save({bool keepOpen = false}) async {
    final amount = double.tryParse(_amountString);
    if (amount == null || amount <= 0) {
      setState(() {
        _inlineError = 'Please enter an amount greater than 0.';
        _activePanel = _DockedPanel.amount;
      });
      return;
    }

    final accounts = ref.read(accountsProvider).accounts;
    if (accounts.isEmpty || _selectedAccountId == null) {
      setState(() {
        _inlineError = 'No account selected. Create a Cash account to save.';
      });
      return;
    }

    if (_selectedType == TransactionType.transfer) {
      if (_selectedToAccountId == null ||
          _selectedToAccountId == _selectedAccountId) {
        setState(() {
          _inlineError = 'Choose two different accounts for transfer.';
        });
        return;
      }
    }

    setState(() {
      _inlineError = null;
      _saving = true;
    });
    try {
      final now = DateTime.now();
      final edit = _isEditing ? widget.transactionToEdit : null;
      final newId = edit?.id ?? const Uuid().v4();
      final tx = TransactionModel(
        id: newId,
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
        note: _composeNoteText(),
        photoPath: null,
        receiptPath: _receiptPath,
        recurringId: edit?.recurringId,
        isModifiedBalanceAdjustment: edit?.isModifiedBalanceAdjustment ?? false,
        createdAt: edit?.createdAt ?? now,
        updatedAt: now,
      );

      if (edit == null) {
        await AppDatabase.instance.insertTransaction(tx);
        if (_isBookmarked) {
          final prefs = await SharedPreferences.getInstance();
          final list = List<String>.from(
              prefs.getStringList(_prefBookmarkedIds) ?? const []);
          if (!list.contains(newId)) {
            list.add(newId);
            await prefs.setStringList(_prefBookmarkedIds, list);
          }
        }
      } else {
        await AppDatabase.instance.updateTransaction(edit, tx);
      }

      HapticFeedback.mediumImpact();
      await ref.read(transactionsProvider.notifier).loadTransactions();
      await ref.read(accountsProvider.notifier).loadAccounts();

      if (!mounted) return;
      if (keepOpen) {
        setState(() {
          _amountString = '0';
          _keypadSeed++;
          _noteController.clear();
          _descriptionController.clear();
          _receiptPath = null;
          _receiptPreviewFile = null;
          _isBookmarked = false;
          _copiedAsNew = false;
          _activePanel = _DockedPanel.amount;
        });
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Saved — ready for next entry'),
              duration: Duration(seconds: 2),
            ),
          );
      } else {
        Navigator.pop(context);
      }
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

  void _copyAsNew() {
    HapticFeedback.selectionClick();
    setState(() {
      _copiedAsNew = true;
      _selectedDateTime = DateTime.now();
      _activePanel = _DockedPanel.amount;
      _inlineError = null;
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Copied as new entry — tap Save to record'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  void _dismissKeyboard() {
    _noteFocus.unfocus();
    _descriptionFocus.unfocus();
    FocusScope.of(context).unfocus();
  }

  void _openPanel(_DockedPanel panel) {
    HapticFeedback.selectionClick();
    _dismissKeyboard();
    setState(() {
      _activePanel = panel;
    });
  }

  Color _toneForType(TransactionType t, AppPalette p) {
    switch (t) {
      case TransactionType.income:
        return p.income; // #10B981
      case TransactionType.expense:
        return p.expense; // #EF4444
      case TransactionType.transfer:
        return p.accent; // #D99B26
    }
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

    final accentTone = _toneForType(_selectedType, p);

    final selectedAccount = accounts.cast<AccountModel?>().firstWhere(
          (a) => a?.id == _selectedAccountId,
          orElse: () => accounts.isNotEmpty ? accounts.first : null,
        );
    final selectedToAccount = accounts.cast<AccountModel?>().firstWhere(
          (a) => a?.id == _selectedToAccountId,
          orElse: () => null,
        );
    final selectedCategory = cats.cast<CategoryModel?>().firstWhere(
          (c) => c?.id == _selectedCategoryId,
          orElse: () => cats.isNotEmpty ? cats.first : null,
        );

    final categoryValue = selectedCategory == null
        ? 'Select category'
        : (_selectedSubCategory != null && _selectedSubCategory!.isNotEmpty)
            ? '${selectedCategory.name} / $_selectedSubCategory'
            : selectedCategory.name;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _selectedType.displayName,
          style: AppTypography.title(p.textPrimary),
        ),
        actions: [
          IconButton(
            tooltip: _isBookmarked ? 'Bookmarked' : 'Bookmark',
            icon: Icon(
              _isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: _isBookmarked ? p.accent : p.textSecondary,
            ),
            onPressed: () => _toggleBookmark(),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // 3 Rounded Outlined Segmented Tabs: Income | Expense | Transfer
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  TransactionType.income,
                  TransactionType.expense,
                  TransactionType.transfer,
                ].map((t) {
                  final selected = _selectedType == t;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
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
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? switch (t) {
                                    TransactionType.income => NeoColors.cardFor(
                                        context,
                                        NeoColors.mint,
                                        NeoColors.darkMint,
                                      ),
                                    TransactionType.expense => NeoColors.cardFor(
                                        context,
                                        NeoColors.coral,
                                        NeoColors.darkCoral,
                                      ),
                                    TransactionType.transfer => NeoColors.cardFor(
                                        context,
                                        NeoColors.mustard,
                                        NeoColors.darkMustard,
                                      ),
                                  }
                                : p.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: NeoColors.inkFor(context),
                              width: selected ? 2 : 1.5,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: NeoColors.shadowFor(context),
                                      offset: const Offset(2, 2),
                                      blurRadius: 0,
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            t.displayName,
                            style: AppTypography.body(
                              selected
                                  ? (p.isDark && t != TransactionType.transfer
                                      ? p.textPrimary
                                      : NeoColors.inkBlack)
                                  : p.textSecondary,
                              weight:
                                  selected ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Scrollable Compact Form Rows
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Primary Form Card
                    Container(
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.border),
                      ),
                      child: Column(
                        children: [
                          // Date Row + Recurring shortcut
                          _FormRow(
                            label: 'Date',
                            value: DateFormat('dd/MM/yyyy (E) h:mm a')
                                .format(_selectedDateTime),
                            isActive: false,
                            accentTone: accentTone,
                            onTap: _pickDateTime,
                            trailing: IconButton(
                              tooltip: 'Recurring',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              icon: Icon(
                                Icons.repeat_rounded,
                                size: 18,
                                color: p.accent,
                              ),
                              onPressed: () {
                                _dismissKeyboard();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const RecurringScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          Divider(height: 1, thickness: 1, color: p.border),

                          // Amount Row
                          _FormRow(
                            label: 'Amount',
                            value: '$symbol $_amountString',
                            valueColor: accentTone,
                            valueFontWeight: FontWeight.w800,
                            isActive: _activePanel == _DockedPanel.amount,
                            accentTone: accentTone,
                            onTap: () => _openPanel(_DockedPanel.amount),
                          ),

                          // Category Row (hidden for Transfer)
                          if (_selectedType != TransactionType.transfer) ...[
                            Divider(height: 1, thickness: 1, color: p.border),
                            _FormRow(
                              label: 'Category',
                              value: categoryValue,
                              isActive: _activePanel == _DockedPanel.category,
                              accentTone: accentTone,
                              onTap: () => _openPanel(_DockedPanel.category),
                            ),
                          ],

                          Divider(height: 1, thickness: 1, color: p.border),

                          // Account / From Row
                          _FormRow(
                            label: _selectedType == TransactionType.transfer
                                ? 'From'
                                : 'Account',
                            value: selectedAccount?.name ?? 'Create Cash account',
                            isActive: _activePanel == _DockedPanel.account,
                            accentTone: accentTone,
                            onTap: () => _openPanel(_DockedPanel.account),
                          ),

                          // To Account Row (Transfer only)
                          if (_selectedType == TransactionType.transfer) ...[
                            Divider(height: 1, thickness: 1, color: p.border),
                            _FormRow(
                              label: 'To',
                              value: selectedToAccount?.name ?? 'Select account',
                              isActive: _activePanel == _DockedPanel.toAccount,
                              accentTone: accentTone,
                              onTap: () => _openPanel(_DockedPanel.toAccount),
                            ),
                          ],

                          Divider(height: 1, thickness: 1, color: p.border),

                          // Note Row (system keyboard)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 88,
                                  child: Text(
                                    'Note',
                                    style: TextStyle(
                                      color: p.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _noteController,
                                    focusNode: _noteFocus,
                                    textAlign: TextAlign.right,
                                    onTap: () => setState(
                                        () => _activePanel = _DockedPanel.none),
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Add note',
                                      hintStyle: TextStyle(
                                        color: p.textMuted,
                                        fontWeight: FontWeight.w400,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Secondary Section: Description + Camera / Receipt icon
                    Container(
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.border),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 88,
                                child: Text(
                                  'Description',
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _descriptionController,
                                  focusNode: _descriptionFocus,
                                  textAlign: TextAlign.right,
                                  maxLines: 2,
                                  minLines: 1,
                                  onTap: () => setState(
                                      () => _activePanel = _DockedPanel.none),
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 13.5,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Optional details',
                                    hintStyle: TextStyle(color: p.textMuted),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: _receiptPath != null
                                    ? 'View Receipt'
                                    : 'Attach Receipt',
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  _receiptPath != null
                                      ? Icons.receipt_long_rounded
                                      : Icons.camera_alt_outlined,
                                  size: 20,
                                  color: _receiptPath != null
                                      ? p.accent
                                      : p.textSecondary,
                                ),
                                onPressed: _receiptPath != null
                                    ? () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ReceiptPreviewScreen(
                                              storedPath: _receiptPath!,
                                              onReplace: (newPath) async {
                                                setState(() =>
                                                    _receiptPath = newPath);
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
                          if (_receiptPreviewFile != null) ...[
                            Divider(height: 1, thickness: 1, color: p.border),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      _receiptPreviewFile!,
                                      width: 40,
                                      height: 40,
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
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      foregroundColor: p.expense,
                                    ),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (_inlineError != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: p.expenseSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: p.expense.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline_rounded,
                                color: p.expense, size: 17),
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
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8),
                                ),
                                child: const Text(
                                  'Create Cash',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Action Buttons Row
                    if (_isEditing) ...[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _saving ? null : () => _save(),
                          style: FilledButton.styleFrom(
                            backgroundColor: accentTone,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Save',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _delete,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.expense,
                                side: BorderSide(
                                    color: p.expense.withValues(alpha: 0.45)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.delete_outline_rounded,
                                  size: 17),
                              label: const Text('Delete',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _copyAsNew,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.textPrimary,
                                side: BorderSide(color: p.border),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 17),
                              label: const Text('Copy',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _toggleBookmark(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor:
                                    _isBookmarked ? p.accent : p.textPrimary,
                                side: BorderSide(
                                  color: _isBookmarked ? p.accent : p.border,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: Icon(
                                _isBookmarked
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                size: 17,
                              ),
                              label: const Text('Bookmark',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: FilledButton(
                              onPressed: _saving ? null : () => _save(),
                              style: FilledButton.styleFrom(
                                backgroundColor: accentTone,
                                foregroundColor:
                                    _selectedType == TransactionType.transfer
                                        ? NeoColors.inkBlack
                                        : Colors.white,
                                side: BorderSide(
                                  color: NeoColors.inkFor(context),
                                  width: 2,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _saving
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _selectedType ==
                                                TransactionType.transfer
                                            ? NeoColors.inkBlack
                                            : Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Save',
                                      style: AppTypography.body(
                                        _selectedType ==
                                                TransactionType.transfer
                                            ? NeoColors.inkBlack
                                            : Colors.white,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _save(keepOpen: true),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.textPrimary,
                                side: BorderSide(color: p.border),
                                backgroundColor: p.card,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Continue',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Docked Bottom Picker Panel (In-Place Swap)
            if (_activePanel != _DockedPanel.none)
              _buildDockedPanel(
                p: p,
                accentTone: accentTone,
                symbol: symbol,
                cats: cats,
                accounts: accounts,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDockedPanel({
    required AppPalette p,
    required Color accentTone,
    required String symbol,
    required List<CategoryModel> cats,
    required List<AccountModel> accounts,
  }) {
    final title = switch (_activePanel) {
      _DockedPanel.amount => 'Amount',
      _DockedPanel.category => 'Category',
      _DockedPanel.account =>
        _selectedType == TransactionType.transfer ? 'From Account' : 'Account',
      _DockedPanel.toAccount => 'To Account',
      _DockedPanel.none => '',
    };

    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Layered Glass Header Bar (Title + Close)
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: p.surfaceSubtle.withValues(alpha: p.isDark ? 0.86 : 0.90),
                  border: Border(bottom: BorderSide(color: p.border, width: 1)),
                ),
                child: Row(
                  children: [
                    Text(
                      title,
                      style: AppTypography.body(
                        p.textPrimary,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.close_rounded,
                          size: 20, color: p.textSecondary),
                      onPressed: () =>
                          setState(() => _activePanel = _DockedPanel.none),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (_activePanel == _DockedPanel.amount)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: AmountCalculatorKeypad(
                key: ValueKey(_keypadSeed),
                initialValue: _amountString,
                onChanged: (val) => setState(() {
                  _amountString = val;
                  _inlineError = null;
                }),
              ),
            )
          else if (_activePanel == _DockedPanel.category)
            _buildCategorySplitPicker(p: p, accentTone: accentTone, cats: cats)
          else if (_activePanel == _DockedPanel.account ||
              _activePanel == _DockedPanel.toAccount)
            _buildAccountDockedPicker(
              p: p,
              accentTone: accentTone,
              symbol: symbol,
              accounts: accounts,
              isToAccount: _activePanel == _DockedPanel.toAccount,
            ),
        ],
      ),
    );
  }

  Widget _buildCategorySplitPicker({
    required AppPalette p,
    required Color accentTone,
    required List<CategoryModel> cats,
  }) {
    if (cats.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No categories available.',
          style: TextStyle(color: p.textSecondary, fontSize: 13),
        ),
      );
    }

    final activeCat = cats.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => cats.first,
    );
    final subs = CategoryModel.subcategoriesFor(activeCat);

    return SizedBox(
      height: 245,
      child: Row(
        children: [
          // Left Column: Main Categories
          Expanded(
            flex: 5,
            child: ListView.separated(
              itemCount: cats.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, thickness: 1, color: p.border),
              itemBuilder: (_, idx) {
                final cat = cats[idx];
                final isSelected = cat.id == activeCat.id;
                final catColor = Color(cat.colorValue);
                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    final nextSubs = CategoryModel.subcategoriesFor(cat);
                    setState(() {
                      _selectedCategoryId = cat.id;
                      _selectedSubCategory =
                          nextSubs.isNotEmpty ? nextSubs.first : null;
                    });
                  },
                  child: Container(
                    color: isSelected
                        ? accentTone.withValues(alpha: 0.10)
                        : Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          IconResolver.resolve(cat.iconCodePoint),
                          size: 17,
                          color: isSelected ? accentTone : catColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            cat.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected ? accentTone : p.textPrimary,
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          VerticalDivider(width: 1, thickness: 1, color: p.border),

          // Right Column: Subcategories
          Expanded(
            flex: 5,
            child: Container(
              color: p.surfaceSubtle.withValues(alpha: 0.45),
              child: ListView.separated(
                itemCount: subs.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, thickness: 1, color: p.border),
                itemBuilder: (_, idx) {
                  final sub = subs[idx];
                  final isSelected = _selectedSubCategory == sub;
                  return InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedCategoryId = activeCat.id;
                        _selectedSubCategory = sub;
                      });
                    },
                    child: Container(
                      color: isSelected
                          ? accentTone.withValues(alpha: 0.10)
                          : Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isSelected ? accentTone : p.textPrimary,
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check_rounded,
                                size: 16, color: accentTone),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountDockedPicker({
    required AppPalette p,
    required Color accentTone,
    required String symbol,
    required List<AccountModel> accounts,
    required bool isToAccount,
  }) {
    if (accounts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No accounts yet.',
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _createDefaultCashAccount,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create Cash Account'),
            ),
          ],
        ),
      );
    }

    final selectedId = isToAccount ? _selectedToAccountId : _selectedAccountId;

    return SizedBox(
      height: 235,
      child: ListView.separated(
        itemCount: accounts.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, thickness: 1, color: p.border),
        itemBuilder: (_, idx) {
          final acc = accounts[idx];
          final isSelected = acc.id == selectedId;
          final accColor = Color(acc.colorValue);
          return InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (isToAccount) {
                  _selectedToAccountId = acc.id;
                } else {
                  _selectedAccountId = acc.id;
                }
                _inlineError = null;
              });
            },
            child: Container(
              color: isSelected
                  ? accentTone.withValues(alpha: 0.08)
                  : Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      IconResolver.resolve(acc.iconCodePoint),
                      color: accColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          acc.name,
                          style: TextStyle(
                            color: isSelected ? accentTone : p.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          acc.group.displayName,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(acc.balance, symbol: symbol),
                    style: TextStyle(
                      color: acc.balance < 0 ? p.expense : p.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check_rounded, size: 17, color: accentTone),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FormRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final FontWeight valueFontWeight;
  final bool isActive;
  final Color accentTone;
  final VoidCallback onTap;
  final Widget? trailing;

  const _FormRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueFontWeight = FontWeight.w600,
    required this.isActive,
    required this.accentTone,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: isActive
              ? Border(bottom: BorderSide(color: accentTone, width: 1.5))
              : null,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 88,
              child: Text(
                label,
                style: AppTypography.caption(
                  isActive ? accentTone : p.textSecondary,
                  weight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(
                  valueColor ?? p.textPrimary,
                  weight: valueFontWeight,
                  tabular: true,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
