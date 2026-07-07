import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../models/expense_model.dart';
import '../services/local_storage_service.dart';
import '../services/api_service.dart';
import '../constants/app_constants.dart';

abstract class ExpenseRepository {
  Future<List<ExpenseModel>> getExpenses();
  Future<void> addExpense(ExpenseModel expense);
  Future<void> updateExpense(ExpenseModel expense);
  Future<void> deleteExpense(String id);
}

class RestExpenseRepositoryImpl implements ExpenseRepository {
  final ApiService _apiService;

  RestExpenseRepositoryImpl(this._apiService);

  @override
  Future<List<ExpenseModel>> getExpenses() async {
    try {
      final response = await _apiService.get(AppConstants.apiExpenses);
      if (response.statusCode == 200 && response.data != null) {
        final List list = response.data;
        return list.map((item) => ExpenseModel.fromJson(item)).toList();
      }
    } catch (e) {
      // Log error
    }
    return [];
  }

  @override
  Future<void> addExpense(ExpenseModel expense) async {
    await _apiService.post(AppConstants.apiExpenses, data: expense.toJson());
  }

  @override
  Future<void> updateExpense(ExpenseModel expense) async {
    await _apiService.put('${AppConstants.apiExpenses}/${expense.id}', data: expense.toJson());
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _apiService.delete('${AppConstants.apiExpenses}/$id');
  }
}

class MockExpenseRepositoryImpl implements ExpenseRepository {
  final LocalStorageService _storageService;
  List<ExpenseModel> _cachedExpenses = [];

  MockExpenseRepositoryImpl(this._storageService);

  @override
  Future<List<ExpenseModel>> getExpenses() async {
    if (_cachedExpenses.isNotEmpty) return _cachedExpenses;

    final cached = _storageService.getString(AppConstants.keyTransactions);
    if (cached != null) {
      try {
        final List list = jsonDecode(cached);
        _cachedExpenses = list.map((item) => ExpenseModel.fromJson(item)).toList();
        return _cachedExpenses;
      } catch (_) {
        _cachedExpenses = _generateSampleExpenses();
        await _saveLocally();
        return _cachedExpenses;
      }
    } else {
      _cachedExpenses = _generateSampleExpenses();
      await _saveLocally();
      return _cachedExpenses;
    }
  }

  @override
  Future<void> addExpense(ExpenseModel expense) async {
    _cachedExpenses.insert(0, expense);
    await _saveLocally();
  }

  @override
  Future<void> updateExpense(ExpenseModel expense) async {
    final idx = _cachedExpenses.indexWhere((item) => item.id == expense.id);
    if (idx != -1) {
      _cachedExpenses[idx] = expense;
      await _saveLocally();
    }
  }

  @override
  Future<void> deleteExpense(String id) async {
    _cachedExpenses.removeWhere((item) => item.id == id);
    await _saveLocally();
  }

  Future<void> _saveLocally() async {
    final listJson = _cachedExpenses.map((e) => e.toJson()).toList();
    await _storageService.setString(AppConstants.keyTransactions, jsonEncode(listJson));
  }

  List<ExpenseModel> _generateSampleExpenses() {
    return [];
  }
}
