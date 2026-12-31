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
  final Set<String> loggingIds;

  const RecurringState({
    this.items = const [],
    this.isLoading = false,
    this.loggingIds = const {},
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
    Set<String>? loggingIds,
  }) {
    return RecurringState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      loggingIds: loggingIds ?? this.loggingIds,
    );
  }
}

/// Coordinates recurring auto-log execution so concurrent calls from app
/// startup, resume, or manual refresh never run simultaneously.
class RecurringAutoLogCoordinator {
  bool _running = false;
  bool get isRunning => _running;

  Future<int> run(Future<int> Function() task) async {
    if (_running) return 0;
    _running = true;
    try {
      return await task();
    } finally {
      _running = false;
    }
  }
}

/// Pure helper returning the list of due occurrences (and the resulting next
/// due date) preserving the original `startDate` anchor day/month.
({List<DateTime> dueDates, DateTime nextDueDate}) computePendingOccurrences(
  RecurringModel item,
  DateTime now, {
  int maxCatchUp = 12,
}) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime cursor = item.nextDueDate;
  DateTime cursorDay = DateTime(cursor.year, cursor.month, cursor.day);
  final dueDates = <DateTime>[];

  while (!cursorDay.isAfter(today) && dueDates.length < maxCatchUp) {
    dueDates.add(cursor);
    cursor = RecurringModel.computeNextDueDate(
      cursor,
      item.frequency,
      startDate: item.startDate,
    );
    cursorDay = DateTime(cursor.year, cursor.month, cursor.day);
  }

  return (dueDates: dueDates, nextDueDate: cursor);
}

class RecurringNotifier extends StateNotifier<RecurringState> {
  final Ref ref;
  final RecurringAutoLogCoordinator _coordinator = RecurringAutoLogCoordinator();
  final Set<String> _inFlightLogNow = {};

  RecurringNotifier(this.ref) : super(const RecurringState()) {
    loadAndProcess();
  }

  Future<void> loadAndProcess() async {
    await load();
    await processDueAutoLogs();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    try {
      final list = await AppDatabase.instance.getRecurringTransactions();
      state = state.copyWith(items: list, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Processes all active auto-log rules that are due on or before today.
  /// Guarded by a single-flight mutex and atomic DB duplicate check.
  Future<int> processDueAutoLogs() {
    return _coordinator.run(() async {
      final list = await AppDatabase.instance.getRecurringTransactions();
      int loggedCount = 0;
      final now = DateTime.now();

      for (final item in list) {
        if (!item.isActive || !item.autoLog) continue;
        final plan = computePendingOccurrences(item, now);
        if (plan.dueDates.isEmpty) continue;

        DateTime lastNextDue = item.nextDueDate;
        for (final occurrence in plan.dueDates) {
          final nextAfter = RecurringModel.computeNextDueDate(
            occurrence,
            item.frequency,
            startDate: item.startDate,
          );
          final inserted = await AppDatabase.instance.logRecurringOccurrenceAtomic(
            item: item,
            occurrenceDate: occurrence,
            nextDueDate: nextAfter,
            loggedAt: now,
          );
          lastNextDue = nextAfter;
          if (inserted) loggedCount++;
        }

        final updated = item.copyWith(nextDueDate: lastNextDue, updatedAt: now);
        await NotificationService.instance.scheduleRecurringReminder(updated);
      }

      if (loggedCount > 0) {
        await load();
        ref.read(transactionsProvider.notifier).loadTransactions();
        ref.read(accountsProvider.notifier).loadAccounts();
      }
      return loggedCount;
    });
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

  /// Logs a single occurrence of a recurring bill/EMI immediately and advances
  /// its next due date (preserving `startDate` anchor day). Guarded against
  /// duplicate taps while saving.
  Future<bool> logNow(RecurringModel item) async {
    if (_inFlightLogNow.contains(item.id)) return false;
    _inFlightLogNow.add(item.id);
    state = state.copyWith(loggingIds: Set<String>.from(_inFlightLogNow));

    try {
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

      final nextDue = RecurringModel.computeNextDueDate(
        item.nextDueDate,
        item.frequency,
        startDate: item.startDate,
      );
      final updated = item.copyWith(nextDueDate: nextDue, updatedAt: now);
      await AppDatabase.instance.updateRecurringTransaction(updated);
      if (updated.isActive) {
        await NotificationService.instance.scheduleRecurringReminder(updated);
      }

      await load();
      ref.read(transactionsProvider.notifier).loadTransactions();
      ref.read(accountsProvider.notifier).loadAccounts();
      return true;
    } finally {
      _inFlightLogNow.remove(item.id);
      if (mounted) {
        state = state.copyWith(loggingIds: Set<String>.from(_inFlightLogNow));
      }
    }
  }
}

final recurringProvider =
    StateNotifierProvider<RecurringNotifier, RecurringState>((ref) {
  return RecurringNotifier(ref);
});
