import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/expense_model.dart';
import 'app_providers.dart';
import 'budget_provider.dart';

// StateNotifier for expenses list
final expenseProvider = StateNotifierProvider<ExpenseNotifier, AsyncValue<List<ExpenseModel>>>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return ExpenseNotifier(repo, ref);
});

class ExpenseNotifier extends StateNotifier<AsyncValue<List<ExpenseModel>>> {
  final _repository;
  final Ref _ref;

  ExpenseNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    state = const AsyncValue.loading();
    try {
      final list = await _repository.getExpenses();
      state = AsyncValue.data(list);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addExpense(ExpenseModel expense) async {
    try {
      await _repository.addExpense(expense);
      if (state.value != null) {
        state = AsyncValue.data([expense, ...state.value!]);
      } else {
        state = AsyncValue.data([expense]);
      }
      
      // Notify budget changes
      _ref.read(budgetProvider.notifier).checkAlertsAfterExpense(expense);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    try {
      await _repository.updateExpense(expense);
      if (state.value != null) {
        state = AsyncValue.data(
          state.value!.map((item) => item.id == expense.id ? expense : item).toList(),
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteExpense(String id) async {
    try {
      await _repository.deleteExpense(id);
      if (state.value != null) {
        state = AsyncValue.data(
          state.value!.where((item) => item.id != id).toList(),
        );
      }
    } catch (e) {
      rethrow;
    }
  }
}

// Filter State Providers
final expenseSearchQueryProvider = StateProvider<String>((ref) => '');
final expenseCategoryFilterProvider = StateProvider<String?>((ref) => null);
final expenseMonthFilterProvider = StateProvider<DateTime?>((ref) => null);
final expenseSortProvider = StateProvider<String>((ref) => 'Date (Newest)'); // 'Date (Newest)', 'Date (Oldest)', 'Amount (Highest)', 'Amount (Lowest)'

// Reactive Computed Filtered Expenses Provider
final filteredExpensesProvider = Provider<List<ExpenseModel>>((ref) {
  final expensesAsync = ref.watch(expenseProvider);
  final query = ref.watch(expenseSearchQueryProvider).toLowerCase();
  final catFilter = ref.watch(expenseCategoryFilterProvider);
  final monthFilter = ref.watch(expenseMonthFilterProvider);
  final sortOption = ref.watch(expenseSortProvider);

  return expensesAsync.maybeWhen(
    data: (list) {
      Iterable<ExpenseModel> filtered = list;

      // 1. Search Query filter (merchant name or notes)
      if (query.isNotEmpty) {
        filtered = filtered.where(
          (e) => e.merchantName.toLowerCase().contains(query) || e.notes.toLowerCase().contains(query),
        );
      }

      // 2. Category filter
      if (catFilter != null) {
        filtered = filtered.where((e) => e.category == catFilter);
      }

      // 3. Month filter
      if (monthFilter != null) {
        filtered = filtered.where(
          (e) => e.date.year == monthFilter.year && e.date.month == monthFilter.month,
        );
      }

      // 4. Sorting
      final sortedList = filtered.toList();
      if (sortOption == 'Date (Newest)') {
        sortedList.sort((a, b) => b.date.compareTo(a.date));
      } else if (sortOption == 'Date (Oldest)') {
        sortedList.sort((a, b) => a.date.compareTo(b.date));
      } else if (sortOption == 'Amount (Highest)') {
        sortedList.sort((a, b) => b.amount.compareTo(a.amount));
      } else if (sortOption == 'Amount (Lowest)') {
        sortedList.sort((a, b) => a.amount.compareTo(b.amount));
      }

      return sortedList;
    },
    orElse: () => [],
  );
});
