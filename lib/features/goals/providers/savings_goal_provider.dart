import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../models/savings_goal_model.dart';

class SavingsGoalsState {
  final List<SavingsGoalModel> goals;
  final bool isLoading;

  const SavingsGoalsState({
    this.goals = const [],
    this.isLoading = false,
  });

  double get totalSaved =>
      goals.fold(0.0, (sum, g) => sum + g.currentAmount);

  double get totalTarget =>
      goals.fold(0.0, (sum, g) => sum + g.targetAmount);

  double get overallProgress =>
      totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;

  int get completedCount => goals.where((g) => g.isCompleted).length;

  SavingsGoalsState copyWith({
    List<SavingsGoalModel>? goals,
    bool? isLoading,
  }) {
    return SavingsGoalsState(
      goals: goals ?? this.goals,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class SavingsGoalsNotifier extends StateNotifier<SavingsGoalsState> {
  SavingsGoalsNotifier() : super(const SavingsGoalsState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    final list = await AppDatabase.instance.getSavingsGoals();
    state = state.copyWith(goals: list, isLoading: false);
  }

  Future<void> addGoal(SavingsGoalModel goal) async {
    await AppDatabase.instance.insertSavingsGoal(goal);
    await load();
  }

  Future<void> updateGoal(SavingsGoalModel goal) async {
    await AppDatabase.instance.updateSavingsGoal(goal);
    await load();
  }

  Future<void> addContribution(String goalId, double amount) async {
    if (amount <= 0) return;
    await AppDatabase.instance.addGoalContribution(goalId, amount);
    await load();
  }

  Future<void> deleteGoal(String goalId) async {
    await AppDatabase.instance.deleteSavingsGoal(goalId);
    await load();
  }
}

final savingsGoalsProvider =
    StateNotifierProvider<SavingsGoalsNotifier, SavingsGoalsState>((ref) {
  return SavingsGoalsNotifier();
});
