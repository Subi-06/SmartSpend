import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/savings_goal_model.dart';
import '../services/notification_service.dart';
import 'app_providers.dart';

final savingsProvider = StateNotifierProvider<SavingsNotifier, AsyncValue<List<SavingsGoalModel>>>((ref) {
  final repo = ref.watch(savingsRepositoryProvider);
  final notification = ref.watch(notificationServiceProvider);
  return SavingsNotifier(repo, notification);
});

class SavingsNotifier extends StateNotifier<AsyncValue<List<SavingsGoalModel>>> {
  final _repository;
  final NotificationService _notificationService;

  SavingsNotifier(this._repository, this._notificationService) : super(const AsyncValue.loading()) {
    loadGoals();
  }

  Future<void> loadGoals() async {
    state = const AsyncValue.loading();
    try {
      final list = await _repository.getGoals();
      state = AsyncValue.data(list);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addGoal(SavingsGoalModel goal) async {
    try {
      await _repository.addGoal(goal);
      if (state.value != null) {
        state = AsyncValue.data([...state.value!, goal]);
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateGoal(SavingsGoalModel goal) async {
    try {
      await _repository.updateGoal(goal);
      if (state.value != null) {
        state = AsyncValue.data(
          state.value!.map((item) => item.id == goal.id ? goal : item).toList(),
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteGoal(String id) async {
    try {
      await _repository.deleteGoal(id);
      if (state.value != null) {
        state = AsyncValue.data(
          state.value!.where((item) => item.id != id).toList(),
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addSavings(String goalId, double amount) async {
    if (state.value == null) return;
    
    final goals = state.value!;
    final idx = goals.indexWhere((g) => g.id == goalId);
    if (idx != -1) {
      final goal = goals[idx];
      final double newProgress = goal.currentProgress + amount;
      final updatedGoal = goal.copyWith(currentProgress: newProgress);
      
      await updateGoal(updatedGoal);

      // Trigger achievement notification if completed
      if (goal.currentProgress < goal.targetAmount && newProgress >= goal.targetAmount) {
        _notificationService.triggerNotification(
          title: '🎉 Savings Goal Achieved!',
          body: 'Congratulations! You reached your savings target of \$${goal.targetAmount.toStringAsFixed(0)} for "${goal.name}"!',
          type: NotificationType.savingsGoal,
        );
      }
    }
  }
}
