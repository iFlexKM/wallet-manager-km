import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/notification_service.dart';
import '../../accounts/providers/account_provider.dart';
import '../../transactions/models/transaction_model.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../models/recurring_model.dart';

class RecurringState {
  final List<RecurringModel> items;
  final bool isLoading;

  const RecurringState({
    this.items = const [],
    this.isLoading = false,
  });

  List<RecurringModel> get activeItems =>
      items.where((e) => e.isActive).toList();

  List<RecurringModel> get pausedItems =>
      items.where((e) => !e.isActive).toList();

  List<RecurringModel> get upcomingItems {
    final active = activeItems..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return active;
  }

  List<RecurringModel> get dueItems =>
      activeItems.where((e) => e.isDueTodayOrOverdue).toList();

  double get monthlyCommitment {
    double total = 0;
    for (final item in activeItems) {
      if (item.type != TransactionType.expense) continue;
      switch (item.frequency) {
        case RecurringFrequency.weekly:
          total += item.amount * 4.33;
          break;
        case RecurringFrequency.monthly:
          total += item.amount;
          break;
        case RecurringFrequency.yearly:
          total += item.amount / 12.0;
          break;
      }
    }
    return total;
  }

  RecurringState copyWith({
    List<RecurringModel>? items,
    bool? isLoading,
  }) {
    return RecurringState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class RecurringNotifier extends StateNotifier<RecurringState> {
  final Ref ref;

  RecurringNotifier(this.ref) : super(const RecurringState()) {
    loadAndProcess();
  }

  Future<void> loadAndProcess() async {
    await load();
    await processDueAutoLogs();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    final list = await AppDatabase.instance.getRecurringTransactions();
    state = state.copyWith(items: list, isLoading: false);
  }

  Future<int> processDueAutoLogs() async {
    final list = await AppDatabase.instance.getRecurringTransactions();
    int loggedCount = 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final item in list) {
      if (!item.isActive || !item.autoLog) continue;
      DateTime due = DateTime(
        item.nextDueDate.year,
        item.nextDueDate.month,
        item.nextDueDate.day,
      );
      if (due.isAfter(today)) continue;

      // Cap catch-up iterations to avoid runaway loops on very old dates
      int guard = 0;
      DateTime nextDue = item.nextDueDate;
      while (!due.isAfter(today) && guard < 12) {
        final tr = TransactionModel(
          id: const Uuid().v4(),
          type: item.type,
          amount: item.amount,
          dateTime: nextDue,
          accountId: item.accountId,
          categoryId: item.categoryId,
          recurringId: item.id,
          note: (item.note != null && item.note!.trim().isNotEmpty)
              ? '${item.title} • ${item.note}'
              : item.title,
          createdAt: now,
          updatedAt: now,
        );
        await AppDatabase.instance.insertTransaction(tr);
        nextDue = RecurringModel.computeNextDueDate(nextDue, item.frequency);
        due = DateTime(nextDue.year, nextDue.month, nextDue.day);
        loggedCount++;
        guard++;
      }

      final updated = item.copyWith(nextDueDate: nextDue, updatedAt: now);
      await AppDatabase.instance.updateRecurringTransaction(updated);
      await NotificationService.instance.scheduleRecurringReminder(updated);
    }

    if (loggedCount > 0) {
      await load();
      ref.read(transactionsProvider.notifier).loadTransactions();
      ref.read(accountsProvider.notifier).loadAccounts();
    }
    return loggedCount;
  }

  Future<void> addItem(RecurringModel item) async {
    await AppDatabase.instance.insertRecurringTransaction(item);
    if (item.isActive) {
      await NotificationService.instance.scheduleRecurringReminder(item);
    }
    await load();
  }

  Future<void> updateItem(RecurringModel item) async {
    await AppDatabase.instance.updateRecurringTransaction(item);
    if (item.isActive) {
      await NotificationService.instance.scheduleRecurringReminder(item);
    } else {
      await NotificationService.instance.cancelRecurringReminder(item.id);
    }
    await load();
  }

  Future<void> toggleActive(RecurringModel item, bool active) async {
    final updated = item.copyWith(isActive: active, updatedAt: DateTime.now());
    await updateItem(updated);
  }

  Future<void> deleteItem(String id) async {
    await NotificationService.instance.cancelRecurringReminder(id);
    await AppDatabase.instance.deleteRecurringTransaction(id);
    await load();
  }

  /// Logs a single occurrence of a recurring bill/EMI immediately and advances its next due date.
  Future<void> logNow(RecurringModel item) async {
    final now = DateTime.now();
    final tr = TransactionModel(
      id: const Uuid().v4(),
      type: item.type,
      amount: item.amount,
      dateTime: now,
      accountId: item.accountId,
      categoryId: item.categoryId,
      recurringId: item.id,
      note: (item.note != null && item.note!.trim().isNotEmpty)
          ? '${item.title} • ${item.note}'
          : item.title,
      createdAt: now,
      updatedAt: now,
    );
    await AppDatabase.instance.insertTransaction(tr);

    final nextDue = RecurringModel.computeNextDueDate(item.nextDueDate, item.frequency);
    final updated = item.copyWith(nextDueDate: nextDue, updatedAt: now);
    await AppDatabase.instance.updateRecurringTransaction(updated);
    if (updated.isActive) {
      await NotificationService.instance.scheduleRecurringReminder(updated);
    }

    await load();
    ref.read(transactionsProvider.notifier).loadTransactions();
    ref.read(accountsProvider.notifier).loadAccounts();
  }
}

final recurringProvider =
    StateNotifierProvider<RecurringNotifier, RecurringState>((ref) {
  return RecurringNotifier(ref);
});
