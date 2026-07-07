import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../models/savings_goal_model.dart';
import '../services/local_storage_service.dart';
import '../services/api_service.dart';
import '../constants/app_constants.dart';

abstract class SavingsRepository {
  Future<List<SavingsGoalModel>> getGoals();
  Future<void> addGoal(SavingsGoalModel goal);
  Future<void> updateGoal(SavingsGoalModel goal);
  Future<void> deleteGoal(String id);
}

class RestSavingsRepositoryImpl implements SavingsRepository {
  final ApiService _apiService;

  RestSavingsRepositoryImpl(this._apiService);

  @override
  Future<List<SavingsGoalModel>> getGoals() async {
    try {
      final response = await _apiService.get(AppConstants.apiSavings);
      if (response.statusCode == 200 && response.data != null) {
        final List list = response.data;
        return list.map((item) => SavingsGoalModel.fromJson(item)).toList();
      }
    } catch (e) {
      // Log error
    }
    return [];
  }

  @override
  Future<void> addGoal(SavingsGoalModel goal) async {
    await _apiService.post(AppConstants.apiSavings, data: goal.toJson());
  }

  @override
  Future<void> updateGoal(SavingsGoalModel goal) async {
    await _apiService.put('${AppConstants.apiSavings}/${goal.id}', data: goal.toJson());
  }

  @override
  Future<void> deleteGoal(String id) async {
    await _apiService.delete('${AppConstants.apiSavings}/$id');
  }
}

class MockSavingsRepositoryImpl implements SavingsRepository {
  final LocalStorageService _storageService;
  List<SavingsGoalModel> _cachedGoals = [];

  MockSavingsRepositoryImpl(this._storageService);

  @override
  Future<List<SavingsGoalModel>> getGoals() async {
    if (_cachedGoals.isNotEmpty) return _cachedGoals;

    final cached = _storageService.getString(AppConstants.keySavingsGoals);
    if (cached != null) {
      try {
        final List list = jsonDecode(cached);
        _cachedGoals = list.map((item) => SavingsGoalModel.fromJson(item)).toList();
        return _cachedGoals;
      } catch (_) {
        _cachedGoals = _generateSampleGoals();
        await _saveLocally();
        return _cachedGoals;
      }
    } else {
      _cachedGoals = _generateSampleGoals();
      await _saveLocally();
      return _cachedGoals;
    }
  }

  @override
  Future<void> addGoal(SavingsGoalModel goal) async {
    _cachedGoals.add(goal);
    await _saveLocally();
  }

  @override
  Future<void> updateGoal(SavingsGoalModel goal) async {
    final idx = _cachedGoals.indexWhere((item) => item.id == goal.id);
    if (idx != -1) {
      _cachedGoals[idx] = goal;
      await _saveLocally();
    }
  }

  @override
  Future<void> deleteGoal(String id) async {
    _cachedGoals.removeWhere((item) => item.id == id);
    await _saveLocally();
  }

  Future<void> _saveLocally() async {
    final listJson = _cachedGoals.map((e) => e.toJson()).toList();
    await _storageService.setString(AppConstants.keySavingsGoals, jsonEncode(listJson));
  }

  List<SavingsGoalModel> _generateSampleGoals() {
    final uuid = const Uuid();
    final now = DateTime.now();

    return [
      SavingsGoalModel(
        id: uuid.v4(),
        name: 'MacBook Pro 16"',
        targetAmount: 2500.0,
        targetDate: now.add(const Duration(days: 90)),
        currentProgress: 1200.0,
      ),
      SavingsGoalModel(
        id: uuid.v4(),
        name: 'Summer Trip to Japan',
        targetAmount: 5000.0,
        targetDate: now.add(const Duration(days: 180)),
        currentProgress: 2100.0,
      ),
      SavingsGoalModel(
        id: uuid.v4(),
        name: 'Emergency Fund',
        targetAmount: 10000.0,
        targetDate: now.add(const Duration(days: 365)),
        currentProgress: 6000.0,
      ),
    ];
  }
}
