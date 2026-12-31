import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';
import '../services/backup_service.dart';
import '../services/receipt_service.dart';
import '../../features/accounts/models/account_model.dart';
import '../../features/budgets/models/budget_model.dart';
import '../../features/goals/models/savings_goal_model.dart';
import '../../features/recurring/models/recurring_model.dart';
import '../../features/transactions/models/category_model.dart';
import '../../features/transactions/models/transaction_model.dart';
import '../../features/udhaar/models/udhaar_model.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  AppDatabase._internal();

  Database? _db;

  @visibleForTesting
  void setDatabaseForTesting(Database? db) {
    _db = db;
  }

  /// Creates the full schema on any `Database` instance (used in `_onCreate` and unit tests).
  @visibleForTesting
  Future<void> createSchemaForTesting(Database db) => _onCreate(db, AppConstants.databaseVersion);

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<Database> reopen() async {
    await close();
    return await database;
  }

  Future<String> getDatabasePath() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return p.join(docsDir.path, AppConstants.databaseName);
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasePath();
    return await openDatabase(
      dbPath,
      version: AppConstants.databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Version 2 ensures all indexes exist and schema integrity
      await db.execute('CREATE INDEX IF NOT EXISTS idx_trans_datetime ON transactions (date_time)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_trans_account ON transactions (account_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_trans_category ON transactions (category_id)');
    }
    if (oldVersion < 3) {
      // Version 3 adds monthly category budgets table safely without modifying existing tables
      await _createBudgetsTable(db);
    }
    if (oldVersion < 4) {
      // Version 4 adds offline receipt_path, recurring_id link, recurring transactions,
      // savings goals, and udhaar tracker tables safely without touching existing user data.
      await _ensureColumnExists(db, 'transactions', 'receipt_path', 'TEXT');
      await _ensureColumnExists(db, 'transactions', 'recurring_id', 'TEXT');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_trans_recurring ON transactions (recurring_id)',
      );
      await _createV4Tables(db);
    }
  }

  Future<void> _ensureColumnExists(
    DatabaseExecutor db,
    String table,
    String column,
    String definition,
  ) async {
    final cols = await db.rawQuery('PRAGMA table_info($table)');
    final exists = cols.any((c) => c['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  Future<void> _createBudgetsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        monthly_limit REAL NOT NULL,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_budget_cat_month
      ON budgets (category_id, year, month)
    ''');
  }

  Future<void> _createV4Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_transactions (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        account_id TEXT NOT NULL,
        category_id TEXT,
        frequency TEXT NOT NULL,
        start_date TEXT NOT NULL,
        next_due_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        auto_log INTEGER NOT NULL DEFAULT 0,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_recurring_next_due
      ON recurring_transactions (next_due_date)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_goals (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        target_amount REAL NOT NULL,
        current_amount REAL NOT NULL DEFAULT 0.0,
        target_date TEXT,
        icon_code_point INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS udhaar_entries (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        person_name TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        due_date TEXT,
        note TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        settled_at TEXT,
        linked_transaction_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_udhaar_status
      ON udhaar_entries (status, type)
    ''');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        account_group TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0.0,
        currency TEXT NOT NULL DEFAULT '₹',
        icon_code_point INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        include_in_net_worth INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_code_point INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        date_time TEXT NOT NULL,
        account_id TEXT NOT NULL,
        to_account_id TEXT,
        category_id TEXT,
        sub_category TEXT,
        note TEXT,
        photo_path TEXT,
        receipt_path TEXT,
        recurring_id TEXT,
        is_modified_adjustment INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE RESTRICT,
        FOREIGN KEY (to_account_id) REFERENCES accounts (id) ON DELETE RESTRICT,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    // Create indexes for fast date queries
    await db.execute('CREATE INDEX idx_trans_datetime ON transactions (date_time)');
    await db.execute('CREATE INDEX idx_trans_account ON transactions (account_id)');
    await db.execute('CREATE INDEX idx_trans_category ON transactions (category_id)');
    await db.execute('CREATE INDEX idx_trans_recurring ON transactions (recurring_id)');

    await _createBudgetsTable(db);
    await _createV4Tables(db);

    // Seed default categories for expense and income
    for (final cat in CategoryModel.defaultExpenseCategories) {
      await db.insert('categories', cat.toMap());
    }
    for (final cat in CategoryModel.defaultIncomeCategories) {
      await db.insert('categories', cat.toMap());
    }

    // Seed a default Cash account (₹0 balance) on first launch so Quick Add works immediately
    final now = DateTime.now();
    await db.insert(
      'accounts',
      AccountModel(
        id: 'default_cash',
        name: 'Cash',
        group: AccountGroup.cash,
        balance: 0.0,
        iconCodePoint: AccountGroup.cash.iconData.codePoint,
        colorValue: 0xFF10B981,
        includeInNetWorth: true,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      ).toMap(),
    );
  }

  // Double-Entry Ledger Insert
  Future<void> insertTransaction(TransactionModel tr) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('transactions', tr.toMap());

      if (tr.type == TransactionType.expense) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.accountId],
        );
      } else if (tr.type == TransactionType.income) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.accountId],
        );
      } else if (tr.type == TransactionType.transfer && tr.toAccountId != null) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.accountId],
        );
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.toAccountId],
        );
      }
    });
  }

  // Safely delete a receipt file if no other transaction references it
  Future<void> _safeDeleteReceiptFile(
    DatabaseExecutor db,
    String? storedPath, {
    String? excludeTransactionId,
  }) async {
    if (storedPath == null || storedPath.trim().isEmpty) return;
    try {
      final whereClause = excludeTransactionId != null
          ? '(photo_path = ? OR receipt_path = ?) AND id != ?'
          : '(photo_path = ? OR receipt_path = ?)';
      final whereArgs = excludeTransactionId != null
          ? [storedPath, storedPath, excludeTransactionId]
          : [storedPath, storedPath];

      final countResult = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM transactions WHERE $whereClause',
        whereArgs,
      ));

      if ((countResult ?? 0) == 0) {
        await ReceiptService.instance.deleteReceiptFile(storedPath);
      }
    } catch (e) {
      debugPrint('Error safely deleting receipt file: $e');
    }
  }

  // Update existing transaction with atomic account balance recalculation
  Future<void> updateTransaction(TransactionModel oldTr, TransactionModel newTr) async {
    final db = await database;
    await db.transaction((txn) async {
      // 1. Revert previous transaction impacts on accounts
      if (oldTr.type == TransactionType.expense) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [oldTr.amount, DateTime.now().toIso8601String(), oldTr.accountId],
        );
      } else if (oldTr.type == TransactionType.income) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [oldTr.amount, DateTime.now().toIso8601String(), oldTr.accountId],
        );
      } else if (oldTr.type == TransactionType.transfer && oldTr.toAccountId != null) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [oldTr.amount, DateTime.now().toIso8601String(), oldTr.accountId],
        );
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [oldTr.amount, DateTime.now().toIso8601String(), oldTr.toAccountId],
        );
      }

      // 2. Apply new transaction impacts on accounts
      final nowStr = DateTime.now().toIso8601String();
      if (newTr.type == TransactionType.expense) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [newTr.amount, nowStr, newTr.accountId],
        );
      } else if (newTr.type == TransactionType.income) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [newTr.amount, nowStr, newTr.accountId],
        );
      } else if (newTr.type == TransactionType.transfer && newTr.toAccountId != null) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [newTr.amount, nowStr, newTr.accountId],
        );
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [newTr.amount, nowStr, newTr.toAccountId],
        );
      }

      // 3. Update the transaction row itself
      await txn.update(
        'transactions',
        newTr.toMap(),
        where: 'id = ?',
        whereArgs: [newTr.id],
      );

      // 4. Clean up old receipt if photo/receipt changed or was removed
      final oldReceipt = oldTr.effectiveReceiptPath;
      final newReceipt = newTr.effectiveReceiptPath;
      if (oldReceipt != null && oldReceipt != newReceipt) {
        await _safeDeleteReceiptFile(txn, oldReceipt, excludeTransactionId: newTr.id);
      }
    });
  }

  // Reversible Transaction Delete with receipt file cleanup
  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query('transactions', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) return;
      final tr = TransactionModel.fromMap(rows.first);

      // Reverse account balances
      if (tr.type == TransactionType.expense) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.accountId],
        );
      } else if (tr.type == TransactionType.income) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.accountId],
        );
      } else if (tr.type == TransactionType.transfer && tr.toAccountId != null) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.accountId],
        );
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [tr.amount, DateTime.now().toIso8601String(), tr.toAccountId],
        );
      }

      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);

      // Safe receipt cleanup
      await _safeDeleteReceiptFile(txn, tr.effectiveReceiptPath, excludeTransactionId: id);
    });
  }

  // Balance Adjustment (Modified Bal. auto-entry)
  Future<void> adjustAccountBalance({
    required String accountId,
    required double newBalance,
    String? note,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final accRows = await txn.query('accounts', where: 'id = ?', whereArgs: [accountId]);
      if (accRows.isEmpty) return;
      final currentBalance = (accRows.first['balance'] as num).toDouble();
      final diff = newBalance - currentBalance;
      if (diff.abs() < 0.001) return;

      final now = DateTime.now();
      // Determine if adjustment is positive (income-like) or negative (expense-like)
      final adjType = diff > 0 ? TransactionType.income : TransactionType.expense;
      final adjAmount = diff.abs();

      final adjTrans = TransactionModel(
        id: const Uuid().v4(),
        type: adjType,
        amount: adjAmount,
        dateTime: now,
        accountId: accountId,
        note: note ?? 'Modified Bal. adjustment',
        isModifiedBalanceAdjustment: true,
        createdAt: now,
        updatedAt: now,
      );

      await txn.insert('transactions', adjTrans.toMap());
      await txn.rawUpdate(
        'UPDATE accounts SET balance = ?, updated_at = ? WHERE id = ?',
        [newBalance, now.toIso8601String(), accountId],
      );
    });
  }

  // Query Transactions joined with Accounts and Categories
  Future<List<TransactionModel>> getTransactionsForMonth(int year, int month) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return getTransactionsBetween(start, end);
  }

  // Query Transactions between dates
  Future<List<TransactionModel>> getTransactionsBetween(DateTime start, DateTime end) async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT t.*,
             a.name AS account_name,
             ta.name AS to_account_name,
             c.name AS category_name,
             c.icon_code_point AS category_icon_code_point,
             c.color_value AS category_color_value
      FROM transactions t
      LEFT JOIN accounts a ON t.account_id = a.id
      LEFT JOIN accounts ta ON t.to_account_id = ta.id
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE t.date_time >= ? AND t.date_time < ?
      ORDER BY t.date_time DESC, t.created_at DESC
    ''', [start.toIso8601String(), end.toIso8601String()]);

    return results.map((row) => TransactionModel.fromMap(row)).toList();
  }

  // Global Transaction Search across full database history
  Future<List<TransactionModel>> searchTransactions({
    String query = '',
    String? accountId,
    String? categoryId,
    TransactionType? type,
    DateTime? startDate,
    DateTime? endDate,
    bool recurringOnly = false,
    double? minAmount,
    double? maxAmount,
  }) async {
    final db = await database;
    final StringBuffer where = StringBuffer('1=1');
    final List<dynamic> args = [];

    if (accountId != null && accountId.isNotEmpty) {
      where.write(' AND (t.account_id = ? OR t.to_account_id = ?)');
      args.add(accountId);
      args.add(accountId);
    }

    if (categoryId != null && categoryId.isNotEmpty) {
      where.write(' AND t.category_id = ?');
      args.add(categoryId);
    }

    if (type != null) {
      where.write(' AND t.type = ?');
      args.add(type.name);
    }

    if (recurringOnly) {
      where.write(" AND t.recurring_id IS NOT NULL AND t.recurring_id != ''");
    }

    if (minAmount != null) {
      where.write(' AND t.amount >= ?');
      args.add(minAmount);
    }

    if (maxAmount != null) {
      where.write(' AND t.amount <= ?');
      args.add(maxAmount);
    }

    if (startDate != null) {
      where.write(' AND t.date_time >= ?');
      args.add(DateTime(startDate.year, startDate.month, startDate.day).toIso8601String());
    }

    if (endDate != null) {
      final exclusiveEnd = DateTime(endDate.year, endDate.month, endDate.day).add(const Duration(days: 1));
      where.write(' AND t.date_time < ?');
      args.add(exclusiveEnd.toIso8601String());
    }

    if (query.trim().isNotEmpty) {
      where.write(' AND (t.note LIKE ? OR c.name LIKE ? OR a.name LIKE ? OR ta.name LIKE ?)');
      final searchPattern = '%${query.trim()}%';
      args.addAll([searchPattern, searchPattern, searchPattern, searchPattern]);
    }

    final results = await db.rawQuery('''
      SELECT t.*,
             a.name AS account_name,
             ta.name AS to_account_name,
             c.name AS category_name,
             c.icon_code_point AS category_icon_code_point,
             c.color_value AS category_color_value
      FROM transactions t
      LEFT JOIN accounts a ON t.account_id = a.id
      LEFT JOIN accounts ta ON t.to_account_id = ta.id
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE $where
      ORDER BY t.date_time DESC, t.created_at DESC
    ''', args);

    return results.map((row) => TransactionModel.fromMap(row)).toList();
  }

  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT t.*,
             a.name AS account_name,
             ta.name AS to_account_name,
             c.name AS category_name,
             c.icon_code_point AS category_icon_code_point,
             c.color_value AS category_color_value
      FROM transactions t
      LEFT JOIN accounts a ON t.account_id = a.id
      LEFT JOIN accounts ta ON t.to_account_id = ta.id
      LEFT JOIN categories c ON t.category_id = c.id
      ORDER BY t.date_time DESC, t.created_at DESC
    ''');
    return results.map((row) => TransactionModel.fromMap(row)).toList();
  }

  Future<List<AccountModel>> getAccounts() async {
    final db = await database;
    final results = await db.query('accounts', orderBy: 'sort_order ASC, name ASC');
    return results.map((row) => AccountModel.fromMap(row)).toList();
  }

  Future<void> insertAccount(AccountModel account) async {
    final db = await database;
    await db.insert('accounts', account.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateAccount(AccountModel account) async {
    final db = await database;
    await db.update('accounts', account.toMap(), where: 'id = ?', whereArgs: [account.id]);
  }

  Future<void> deleteAccount(String accountId) async {
    final db = await database;
    // Check if account has dependent transactions before deleting
    final count = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM transactions WHERE account_id = ? OR to_account_id = ?',
      [accountId, accountId],
    ));

    if ((count ?? 0) > 0) {
      throw AccountHasTransactionsException(
        'Cannot delete account because it contains $count transaction(s). Please delete or reassign them first.',
      );
    }

    await db.delete('accounts', where: 'id = ?', whereArgs: [accountId]);
  }

  Future<List<CategoryModel>> getCategories() async {
    final db = await database;
    final results = await db.query('categories', orderBy: 'sort_order ASC, name ASC');
    return results.map((row) => CategoryModel.fromMap(row)).toList();
  }

  Future<void> insertCategory(CategoryModel category) async {
    final db = await database;
    await db.insert('categories', category.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Monthly Category Budgets
  Future<List<BudgetModel>> getBudgetsForMonth(int year, int month) async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT b.*,
             c.name AS category_name,
             c.icon_code_point AS category_icon_code_point,
             c.color_value AS category_color_value
      FROM budgets b
      LEFT JOIN categories c ON b.category_id = c.id
      WHERE b.year = ? AND b.month = ?
      ORDER BY b.monthly_limit DESC, c.name ASC
    ''', [year, month]);
    return results.map((row) => BudgetModel.fromMap(row)).toList();
  }

  Future<void> upsertBudget(BudgetModel budget) async {
    final db = await database;
    final existing = await db.query(
      'budgets',
      where: 'category_id = ? AND year = ? AND month = ?',
      whereArgs: [budget.categoryId, budget.year, budget.month],
    );
    if (existing.isNotEmpty) {
      final existingId = existing.first['id'] as String;
      await db.update(
        'budgets',
        {
          'monthly_limit': budget.monthlyLimit,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [existingId],
      );
    } else {
      await db.insert('budgets', budget.toMap());
    }
  }

  Future<void> deleteBudget(String id) async {
    final db = await database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  // Recurring Transactions & EMI Reminders
  Future<List<RecurringModel>> getRecurringTransactions() async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT r.*,
             a.name AS account_name,
             c.name AS category_name,
             c.icon_code_point AS category_icon_code_point,
             c.color_value AS category_color_value
      FROM recurring_transactions r
      LEFT JOIN accounts a ON r.account_id = a.id
      LEFT JOIN categories c ON r.category_id = c.id
      ORDER BY r.is_active DESC, r.next_due_date ASC
    ''');
    return results.map((row) => RecurringModel.fromMap(row)).toList();
  }

  Future<void> insertRecurringTransaction(RecurringModel item) async {
    final db = await database;
    await db.insert(
      'recurring_transactions',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateRecurringTransaction(RecurringModel item) async {
    final db = await database;
    await db.update(
      'recurring_transactions',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<void> deleteRecurringTransaction(String id) async {
    final db = await database;
    await db.delete('recurring_transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Atomically logs a recurring occurrence if not already recorded for that
  /// exact calendar day and recurring rule, and advances `next_due_date`.
  /// Returns `true` if a new transaction was inserted, `false` if skipped as duplicate.
  Future<bool> logRecurringOccurrenceAtomic({
    required RecurringModel item,
    required DateTime occurrenceDate,
    required DateTime nextDueDate,
    required DateTime loggedAt,
  }) async {
    final db = await database;
    return await db.transaction((txn) async {
      final dayStart = DateTime(
        occurrenceDate.year,
        occurrenceDate.month,
        occurrenceDate.day,
      );
      final dayEnd = dayStart.add(const Duration(days: 1));

      final existingCount = Sqflite.firstIntValue(await txn.rawQuery(
        'SELECT COUNT(*) FROM transactions WHERE recurring_id = ? AND date_time >= ? AND date_time < ?',
        [item.id, dayStart.toIso8601String(), dayEnd.toIso8601String()],
      ));

      bool inserted = false;
      if ((existingCount ?? 0) == 0) {
        final tr = TransactionModel(
          id: const Uuid().v4(),
          type: item.type,
          amount: item.amount,
          dateTime: occurrenceDate,
          accountId: item.accountId,
          categoryId: item.categoryId,
          recurringId: item.id,
          note: (item.note != null && item.note!.trim().isNotEmpty)
              ? '${item.title} • ${item.note}'
              : item.title,
          createdAt: loggedAt,
          updatedAt: loggedAt,
        );
        await txn.insert('transactions', tr.toMap());
        if (tr.type == TransactionType.expense) {
          await txn.rawUpdate(
            'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
            [tr.amount, loggedAt.toIso8601String(), tr.accountId],
          );
        } else if (tr.type == TransactionType.income) {
          await txn.rawUpdate(
            'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?',
            [tr.amount, loggedAt.toIso8601String(), tr.accountId],
          );
        }
        inserted = true;
      }

      await txn.update(
        'recurring_transactions',
        {
          'next_due_date': nextDueDate.toIso8601String(),
          'updated_at': loggedAt.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [item.id],
      );

      return inserted;
    });
  }

  /// Flushes SQLite WAL pages before creating a raw file copy backup.
  Future<void> checkpointWal() async {
    try {
      final db = await database;
      await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
    } catch (e) {
      debugPrint('WAL checkpoint skipped: $e');
    }
  }

  // Savings Goals
  Future<List<SavingsGoalModel>> getSavingsGoals() async {
    final db = await database;
    final results = await db.query(
      'savings_goals',
      orderBy: 'created_at DESC',
    );
    return results.map((row) => SavingsGoalModel.fromMap(row)).toList();
  }

  Future<void> insertSavingsGoal(SavingsGoalModel goal) async {
    final db = await database;
    await db.insert(
      'savings_goals',
      goal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateSavingsGoal(SavingsGoalModel goal) async {
    final db = await database;
    await db.update(
      'savings_goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<void> addGoalContribution(String goalId, double amount) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE savings_goals SET current_amount = current_amount + ?, updated_at = ? WHERE id = ?',
      [amount, DateTime.now().toIso8601String(), goalId],
    );
  }

  Future<void> deleteSavingsGoal(String goalId) async {
    final db = await database;
    await db.delete('savings_goals', where: 'id = ?', whereArgs: [goalId]);
  }

  // Udhaar (Lent & Borrowed) Tracker
  Future<List<UdhaarModel>> getUdhaarEntries() async {
    final db = await database;
    final results = await db.query(
      'udhaar_entries',
      orderBy: "CASE status WHEN 'pending' THEN 0 ELSE 1 END, date DESC, created_at DESC",
    );
    return results.map((row) => UdhaarModel.fromMap(row)).toList();
  }

  Future<void> insertUdhaarEntry(UdhaarModel entry) async {
    final db = await database;
    await db.insert(
      'udhaar_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateUdhaarEntry(UdhaarModel entry) async {
    final db = await database;
    await db.update(
      'udhaar_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteUdhaarEntry(String id) async {
    final db = await database;
    await db.delete('udhaar_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markUdhaarSettled({
    required UdhaarModel entry,
    required bool recordInLedger,
    String? accountId,
  }) async {
    final db = await database;
    final now = DateTime.now();
    await db.transaction((txn) async {
      String? linkedTxId = entry.linkedTransactionId;
      if (recordInLedger && accountId != null && accountId.isNotEmpty) {
        final txId = const Uuid().v4();
        final isReceiving = entry.type == UdhaarType.lent;
        final txType = isReceiving ? TransactionType.income : TransactionType.expense;
        final tr = TransactionModel(
          id: txId,
          type: txType,
          amount: entry.amount,
          dateTime: now,
          accountId: accountId,
          note: isReceiving
              ? 'Udhaar received from ${entry.personName}'
              : 'Udhaar repaid to ${entry.personName}',
          createdAt: now,
          updatedAt: now,
        );
        await txn.insert('transactions', tr.toMap());
        await txn.rawUpdate(
          isReceiving
              ? 'UPDATE accounts SET balance = balance + ?, updated_at = ? WHERE id = ?'
              : 'UPDATE accounts SET balance = balance - ?, updated_at = ? WHERE id = ?',
          [entry.amount, now.toIso8601String(), accountId],
        );
        linkedTxId = txId;
      }

      await txn.update(
        'udhaar_entries',
        {
          'status': UdhaarStatus.settled.name,
          'settled_at': now.toIso8601String(),
          'linked_transaction_id': linkedTxId,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [entry.id],
      );
    });
  }

  /// Safely replaces the SQLite database file from a source file (e.g. from local import or cloud download).
  /// Ensures validation of SQLite format, graceful rollback on failure, connection closing and reopening.
  Future<void> replaceDatabaseFileSafely(File sourceFile) async {
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Source backup file does not exist');
    }

    // Verify SQLite magic header bytes before opening
    final header = <int>[];
    await for (final chunk in sourceFile.openRead(0, 16)) {
      header.addAll(chunk);
    }
    if (!BackupService.isSqliteBytes(header)) {
      throw const BackupValidationException(
        'Selected file is not a valid SQLite database backup.',
      );
    }

    // Verify it is a valid SQLite file, schema version is compatible, integrity passes,
    // and required Wallet Manager tables exist.
    Database? testDb;
    try {
      testDb = await openReadOnlyDatabase(sourceFile.path);
      final versionRows = await testDb.rawQuery('PRAGMA user_version');
      final dbVersion = versionRows.isNotEmpty
          ? (versionRows.first.values.first as num?)?.toInt() ?? 0
          : 0;
      BackupService.validateSchemaVersion(
        dbVersion,
        currentVersion: AppConstants.databaseVersion,
      );

      final integrityRows = await testDb.rawQuery('PRAGMA integrity_check');
      final integrity = integrityRows.isNotEmpty
          ? (integrityRows.first.values.first?.toString().toLowerCase() ?? '')
          : '';
      if (integrity != 'ok') {
        throw const BackupValidationException(
          'Backup database failed integrity verification and was rejected.',
        );
      }

      final tables = await testDb.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('accounts', 'transactions')",
      );
      if (tables.length < 2) {
        throw const BackupValidationException(
          'Selected file is not a valid Wallet Manager database backup.',
        );
      }
    } finally {
      if (testDb != null && testDb.isOpen) {
        await testDb.close();
      }
    }

    final dbPath = await getDatabasePath();
    final currentDbFile = File(dbPath);
    final backupCopyPath = '$dbPath.bak';
    final backupCopyFile = File(backupCopyPath);

    // Close active DB connection
    await close();

    bool backupCreated = false;
    try {
      if (await currentDbFile.exists()) {
        await currentDbFile.copy(backupCopyPath);
        backupCreated = true;
      }

      // Copy new file over active db path
      await sourceFile.copy(dbPath);

      // Try reopening to verify integrity
      await reopen();

      // If successful, remove the temporary backup file
      if (backupCreated && await backupCopyFile.exists()) {
        await backupCopyFile.delete();
      }
    } catch (e) {
      // Rollback if anything failed
      if (backupCreated && await backupCopyFile.exists()) {
        try {
          await backupCopyFile.copy(dbPath);
          await backupCopyFile.delete();
          await reopen();
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Permanently deletes the local SQLite database files and offline receipts folder.
  Future<void> deleteAllLocalData() async {
    await close();
    final dbPath = await getDatabasePath();
    for (final path in [dbPath, '$dbPath-wal', '$dbPath-shm', '$dbPath.bak']) {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    }
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final receiptsDir = Directory(p.join(docsDir.path, ReceiptService.receiptsFolder));
      if (await receiptsDir.exists()) {
        await receiptsDir.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('Error deleting receipts directory: $e');
    }
  }
}

class AccountHasTransactionsException implements Exception {
  final String message;
  const AccountHasTransactionsException(this.message);

  @override
  String toString() => message;
}
