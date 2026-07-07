import 'dart:convert';
import '../models/budget_model.dart';
import '../services/local_storage_service.dart';
import '../services/api_service.dart';
import '../constants/app_constants.dart';

abstract class BudgetRepository {
  Future<BudgetModel> getBudget();
  Future<void> saveBudget(BudgetModel budget);
}

class RestBudgetRepositoryImpl implements BudgetRepository {
  final ApiService _apiService;

  RestBudgetRepositoryImpl(this._apiService);

  @override
  Future<BudgetModel> getBudget() async {
    try {
      final response = await _apiService.get(AppConstants.apiBudget);
      if (response.statusCode == 200 && response.data != null) {
        return BudgetModel.fromJson(response.data);
      }
    } catch (e) {
      // Handle or log error
    }
    return BudgetModel.empty();
  }

  @override
  Future<void> saveBudget(BudgetModel budget) async {
    try {
      await _apiService.post(AppConstants.apiBudget, data: budget.toJson());
    } catch (e) {
      rethrow;
    }
  }
}

class MockBudgetRepositoryImpl implements BudgetRepository {
  final LocalStorageService _storageService;

  MockBudgetRepositoryImpl(this._storageService);

  @override
  Future<BudgetModel> getBudget() async {
    final cached = _storageService.getString(AppConstants.keyCategoryBudgets);
    if (cached != null) {
      try {
        final Map<String, dynamic> json = jsonDecode(cached);
        return BudgetModel.fromJson(json);
      } catch (_) {
        return _defaultBudget();
      }
    }
    return _defaultBudget();
  }

  @override
  Future<void> saveBudget(BudgetModel budget) async {
    await _storageService.setString(AppConstants.keyCategoryBudgets, jsonEncode(budget.toJson()));
  }

  BudgetModel _defaultBudget() {
    return BudgetModel(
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
  }
}
