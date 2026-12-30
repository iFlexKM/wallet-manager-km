import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../accounts/providers/account_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../models/udhaar_model.dart';

class UdhaarState {
  final List<UdhaarModel> entries;
  final bool isLoading;

  const UdhaarState({
    this.entries = const [],
    this.isLoading = false,
  });

  UdhaarSummary get summary => UdhaarSummary.fromEntries(entries);

  List<UdhaarModel> get lentEntries =>
      entries.where((e) => e.type == UdhaarType.lent).toList();

  List<UdhaarModel> get borrowedEntries =>
      entries.where((e) => e.type == UdhaarType.borrowed).toList();

  UdhaarState copyWith({
    List<UdhaarModel>? entries,
    bool? isLoading,
  }) {
    return UdhaarState(
      entries: entries ?? this.entries,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class UdhaarNotifier extends StateNotifier<UdhaarState> {
  final Ref ref;

  UdhaarNotifier(this.ref) : super(const UdhaarState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    final list = await AppDatabase.instance.getUdhaarEntries();
    state = state.copyWith(entries: list, isLoading: false);
  }

  Future<void> addEntry(UdhaarModel entry) async {
    await AppDatabase.instance.insertUdhaarEntry(entry);
    await load();
  }

  Future<void> updateEntry(UdhaarModel entry) async {
    await AppDatabase.instance.updateUdhaarEntry(entry);
    await load();
  }

  Future<void> deleteEntry(String id) async {
    await AppDatabase.instance.deleteUdhaarEntry(id);
    await load();
  }

  Future<void> markSettled({
    required UdhaarModel entry,
    required bool recordInLedger,
    String? accountId,
  }) async {
    await AppDatabase.instance.markUdhaarSettled(
      entry: entry,
      recordInLedger: recordInLedger,
      accountId: accountId,
    );
    await load();
    if (recordInLedger && accountId != null) {
      ref.read(transactionsProvider.notifier).loadTransactions();
      ref.read(accountsProvider.notifier).loadAccounts();
    }
  }
}

final udhaarProvider =
    StateNotifierProvider<UdhaarNotifier, UdhaarState>((ref) {
  return UdhaarNotifier(ref);
});
