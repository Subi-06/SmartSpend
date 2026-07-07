import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/budget_model.dart';
import '../models/expense_model.dart';
import '../services/notification_service.dart';
import '../constants/app_constants.dart';
import 'app_providers.dart';
import 'expense_provider.dart';

final budgetProvider = StateNotifierProvider<BudgetNotifier, AsyncValue<BudgetModel>>((ref) {
  final repo = ref.watch(budgetRepositoryProvider);
  final notifications = ref.watch(notificationServiceProvider);
  return BudgetNotifier(repo, notifications, ref);
});

class BudgetNotifier extends StateNotifier<AsyncValue<BudgetModel>> {
  final _repository;
  final NotificationService _notificationService;
  final Ref _ref;

  BudgetModel get defaultBudget => BudgetModel(
        monthlySalary: 5000.0,
        categoryLimits: {
          AppConstants.catShopping: 500.0,
          AppConstants.catFood: 400.0,
          AppConstants.catTravel: 300.0,
          AppConstants.catEntertainment: 200.0,
          AppConstants.catBills: 1000.0,
          AppConstants.catHealthcare: 200.0,
          AppConstants.catEducation: 500.0,
          AppConstants.catGroceries: 600.0,
          AppConstants.catOthers: 300.0,
        },
      );

  BudgetNotifier(this._repository, this._notificationService, this._ref)
      : super(const AsyncValue.loading()) {
    loadBudget();
  }

  Future<void> loadBudget() async {
    state = const AsyncValue.loading();
    try {
      final budget = await _repository.getBudget();
      state = AsyncValue.data(budget);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> setSalary(double salary) async {
    if (state.value != null) {
      final updated = state.value!.copyWith(monthlySalary: salary);
      state = AsyncValue.data(updated);
      await _repository.saveBudget(updated);
      _checkSalaryOverdraft();
    }
  }

  Future<void> setCategoryLimit(String category, double limit) async {
    if (state.value != null) {
      final newLimits = Map<String, double>.from(state.value!.categoryLimits);
      newLimits[category] = limit;
      final updated = state.value!.copyWith(categoryLimits: newLimits);
      state = AsyncValue.data(updated);
      await _repository.saveBudget(updated);
    }
  }

  Future<void> setMerchantLimit(String merchant, double limit) async {
    if (state.value != null) {
      final newLimits = Map<String, double>.from(state.value!.merchantLimits);
      if (limit <= 0) {
        newLimits.remove(merchant);
      } else {
        newLimits[merchant] = limit;
      }
      final updated = state.value!.copyWith(merchantLimits: newLimits);
      state = AsyncValue.data(updated);
      await _repository.saveBudget(updated);
    }
  }

  /// Checks and dispatches notifications if spending thresholds are crossed.
  void checkAlertsAfterExpense(ExpenseModel expense) {
    if (state.value == null) return;
    
    final budget = state.value!;
    
    // Get all expenses
    final expensesAsync = _ref.read(expenseProvider);
    expensesAsync.whenData((allExpenses) {
      final now = DateTime.now();

      // 1. Check Category Limit Alert
      final limit = budget.categoryLimits[expense.category] ?? 0.0;
      if (limit > 0) {
        final currentMonthExpenses = allExpenses.where(
          (e) => e.category == expense.category && e.date.year == now.year && e.date.month == now.month,
        );

        final double totalSpentInCategory = currentMonthExpenses.fold(0.0, (s, e) => s + e.amount);
        final double totalSpentBefore = totalSpentInCategory - expense.amount;

        final double pctBefore = totalSpentBefore / limit;
        final double pctAfter = totalSpentInCategory / limit;

        final thresholds = [0.50, 0.75, 0.90, 1.00];
        for (final t in thresholds) {
          if (pctBefore < t && pctAfter >= t) {
            final int pctInt = (t * 100).toInt();
            _notificationService.triggerNotification(
              title: 'Budget Alert: ${expense.category}',
              body: 'You have used $pctInt% of your \$${limit.toStringAsFixed(0)} budget for ${expense.category}. Spent: \$${totalSpentInCategory.toStringAsFixed(2)}',
              type: NotificationType.budgetAlert,
            );
          }
        }
      }

      // 2. Check Specific Merchant/App Limit Alert
      final String merchantKey = expense.merchantName.trim();
      double merchantLimit = 0.0;
      
      // Match case-insensitively
      String matchedMerchant = merchantKey;
      budget.merchantLimits.forEach((m, limitVal) {
        if (m.trim().toLowerCase() == merchantKey.toLowerCase()) {
          merchantLimit = limitVal;
          matchedMerchant = m;
        }
      });

      if (merchantLimit > 0) {
        final currentMonthMerchantExpenses = allExpenses.where(
          (e) => e.merchantName.trim().toLowerCase() == merchantKey.toLowerCase() && e.date.year == now.year && e.date.month == now.month,
        );

        final double totalSpentOnMerchant = currentMonthMerchantExpenses.fold(0.0, (s, e) => s + e.amount);
        final double totalSpentBeforeMerchant = totalSpentOnMerchant - expense.amount;

        if (totalSpentBeforeMerchant < merchantLimit && totalSpentOnMerchant >= merchantLimit) {
          _notificationService.triggerNotification(
            title: '⚠️ App Limit Exceeded: $matchedMerchant',
            body: 'You have spent \$${totalSpentOnMerchant.toStringAsFixed(2)} on $matchedMerchant, exceeding your budget of \$${merchantLimit.toStringAsFixed(0)}!',
            type: NotificationType.budgetWarning,
          );
        }
      }

      // Check overall salary budget limit
      _checkSalaryOverdraft();
    });
  }

  void _checkSalaryOverdraft() {
    if (state.value == null) return;
    final salary = state.value!.monthlySalary;
    if (salary <= 0) return;

    final expensesAsync = _ref.read(expenseProvider);
    expensesAsync.whenData((allExpenses) {
      final now = DateTime.now();
      final double totalSpentThisMonth = allExpenses
          .where((e) => e.date.year == now.year && e.date.month == now.month)
          .fold(0.0, (s, e) => s + e.amount);

      if (totalSpentThisMonth > salary) {
        _notificationService.triggerNotification(
          title: '⚠️ Salary Budget Exceeded!',
          body: 'Your total monthly expenses (\$${totalSpentThisMonth.toStringAsFixed(2)}) have exceeded your monthly salary (\$${salary.toStringAsFixed(2)})!',
          type: NotificationType.budgetWarning,
        );
      }
    });
  }
}
