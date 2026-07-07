import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/local_storage_service.dart';
import '../services/sms_parser_service.dart';
import '../services/notification_service.dart';
import '../services/api_service.dart';
import '../repositories/auth_repository.dart';
import '../repositories/budget_repository.dart';
import '../repositories/expense_repository.dart';
import '../repositories/savings_repository.dart';
import '../repositories/ai_repository.dart';

// SharedPreferences instance provider (must be overridden in main.dart)
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences was not initialized in main');
});

// LocalStorageService provider
final localStorageProvider = Provider<LocalStorageService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalStorageService(prefs);
});

// SMS Parser provider
final smsParserServiceProvider = Provider<SmsParserService>((ref) {
  return SmsParserService();
});

// NotificationService provider
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  service.initialize();
  return service;
});

// Global Mock Mode Toggle (Switch between Mock and Real Firebase/Spring Boot endpoints)
final useMockModeProvider = StateProvider<bool>((ref) => true);

// AuthRepository Provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final useMock = ref.watch(useMockModeProvider);
  final storage = ref.watch(localStorageProvider);
  if (useMock) {
    return MockAuthRepositoryImpl(storage);
  } else {
    return FirebaseAuthRepositoryImpl(FirebaseAuth.instance, storage);
  }
});

// BudgetRepository Provider
final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final useMock = ref.watch(useMockModeProvider);
  if (useMock) {
    final storage = ref.watch(localStorageProvider);
    return MockBudgetRepositoryImpl(storage);
  } else {
    final apiService = ApiService();
    return RestBudgetRepositoryImpl(apiService);
  }
});

// ExpenseRepository Provider
final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final useMock = ref.watch(useMockModeProvider);
  if (useMock) {
    final storage = ref.watch(localStorageProvider);
    return MockExpenseRepositoryImpl(storage);
  } else {
    final apiService = ApiService();
    return RestExpenseRepositoryImpl(apiService);
  }
});

// SavingsRepository Provider
final savingsRepositoryProvider = Provider<SavingsRepository>((ref) {
  final useMock = ref.watch(useMockModeProvider);
  if (useMock) {
    final storage = ref.watch(localStorageProvider);
    return MockSavingsRepositoryImpl(storage);
  } else {
    final apiService = ApiService();
    return RestSavingsRepositoryImpl(apiService);
  }
});

// AiRepository Provider
final aiRepositoryProvider = Provider<AiRepository>((ref) {
  final useMock = ref.watch(useMockModeProvider);
  if (useMock) {
    return MockAiRepositoryImpl();
  } else {
    final apiService = ApiService();
    return RestAiRepositoryImpl(apiService);
  }
});
