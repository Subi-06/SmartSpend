import 'dart:math';
import '../models/prediction_model.dart';
import '../models/expense_model.dart';
import '../models/budget_model.dart';
import '../services/api_service.dart';
import '../constants/app_constants.dart';

abstract class AiRepository {
  Future<PredictionModel> getPredictions({
    required double totalExpenses,
    required double remainingBalance,
    required double salary,
    required List<ExpenseModel> expenses,
  });

  Future<String> askAiAssistant(
    String userMessage, {
    required List<ExpenseModel> expenses,
    required BudgetModel budget,
  });
}

class RestAiRepositoryImpl implements AiRepository {
  final ApiService _apiService;

  RestAiRepositoryImpl(this._apiService);

  @override
  Future<PredictionModel> getPredictions({
    required double totalExpenses,
    required double remainingBalance,
    required double salary,
    required List<ExpenseModel> expenses,
  }) async {
    try {
      final response = await _apiService.post(
        AppConstants.apiAiPredict,
        data: {
          'totalExpenses': totalExpenses,
          'remainingBalance': remainingBalance,
          'salary': salary,
          'expenses': expenses.map((e) => e.toJson()).toList(),
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        return PredictionModel.fromJson(response.data);
      }
    } catch (_) {
      // Fallback or rethrow
    }
    return _calculateLocalPrediction(totalExpenses, remainingBalance, salary, expenses);
  }

  @override
  Future<String> askAiAssistant(
    String userMessage, {
    required List<ExpenseModel> expenses,
    required BudgetModel budget,
  }) async {
    try {
      final response = await _apiService.post(
        AppConstants.apiAiChat,
        data: {
          'message': userMessage,
          'expenses': expenses.map((e) => e.toJson()).toList(),
          'budget': budget.toJson(),
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        return response.data['reply'] ?? '';
      }
    } catch (_) {}
    return _generateLocalAiReply(userMessage, expenses, budget);
  }

  // Fallback prediction calculation
  PredictionModel _calculateLocalPrediction(
    double totalExpenses,
    double remainingBalance,
    double salary,
    List<ExpenseModel> expenses,
  ) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final currentDay = now.day;
    final remainingDays = max(1, daysInMonth - currentDay);

    double averageDaily = 0.0;
    if (currentDay > 1) {
      averageDaily = totalExpenses / currentDay;
    } else if (expenses.isNotEmpty) {
      averageDaily = totalExpenses;
    } else {
      averageDaily = 50.0; // Default fallback
    }

    final expectedEndBalance = salary - (averageDaily * daysInMonth);
    
    // Risk evaluation
    String risk = 'Low';
    double utilization = (averageDaily * daysInMonth) / (salary > 0 ? salary : 1.0);
    if (utilization > 1.1) {
      risk = 'Critical';
    } else if (utilization > 0.95) {
      risk = 'High';
    } else if (utilization > 0.75) {
      risk = 'Medium';
    }

    return PredictionModel(
      averageDailySpending: averageDaily,
      remainingBalance: remainingBalance,
      estimatedRemainingDays: remainingDays,
      expectedMonthEndBalance: expectedEndBalance,
      budgetRiskLevel: risk,
      predictionConfidence: 0.88,
    );
  }

  // Fallback local AI response generator
  String _generateLocalAiReply(String msg, List<ExpenseModel> expenses, BudgetModel budget) {
    final m = msg.toLowerCase();

    // Check 1: "how much did i spend on [category]"
    for (final category in AppConstants.defaultCategories) {
      if (m.contains(category.toLowerCase())) {
        final double sum = expenses
            .where((e) => e.category.toLowerCase() == category.toLowerCase())
            .fold(0.0, (s, e) => s + e.amount);
        return 'You have spent \$${sum.toStringAsFixed(2)} on **$category** this month.';
      }
    }

    // Check 2: "how much did i spend this month" / "total spent"
    if (m.contains('spend this month') || m.contains('total spending') || m.contains('how much did i spend')) {
      final double sum = expenses.fold(0.0, (s, e) => s + e.amount);
      return 'Your total spending recorded for this month is **\$${sum.toStringAsFixed(2)}**.';
    }

    // Check 3: "can i buy this" / "can i buy"
    if (m.contains('can i buy')) {
      final numbers = RegExp(r'\d+').allMatches(m);
      if (numbers.isNotEmpty) {
        final amountStr = numbers.first.group(0)!;
        final double price = double.tryParse(amountStr) ?? 0.0;
        final double totalExpenses = expenses.fold(0.0, (s, e) => s + e.amount);
        final double balance = budget.monthlySalary - totalExpenses;

        if (price > balance) {
          return 'Based on your current remaining balance of **\$${balance.toStringAsFixed(2)}**, buying something for **\$${price.toStringAsFixed(2)}** is **not recommended** as it will put you in debt by \$${(price - balance).toStringAsFixed(2)} before the end of the month.';
        } else if (price > (balance * 0.5)) {
          return 'You have **\$${balance.toStringAsFixed(2)}** left. Buying this item for **\$${price.toStringAsFixed(2)}** will consume over 50% of your remaining funds. I suggest postponing this purchase if possible.';
        } else {
          return 'Yes, you can safely buy this! The purchase of **\$${price.toStringAsFixed(2)}** represents only ${(price / balance * 100).toStringAsFixed(0)}% of your remaining balance of **\$${balance.toStringAsFixed(2)}**.';
        }
      }
      return 'To check if you can buy an item, please include its price. For example: "Can I buy a laptop for \$800?"';
    }

    // Check 4: "where am i overspending" / "biggest expense"
    if (m.contains('overspending') || m.contains('overspend') || m.contains('limit')) {
      // Find categories exceeding or nearing budget
      final categorySpent = <String, double>{};
      for (final cat in AppConstants.defaultCategories) {
        categorySpent[cat] = expenses.where((e) => e.category == cat).fold(0.0, (s, e) => s + e.amount);
      }

      final overspent = <String>[];
      final nearLimit = <String>[];

      categorySpent.forEach((cat, spent) {
        final limit = budget.categoryLimits[cat] ?? 0.0;
        if (limit > 0) {
          if (spent >= limit) {
            overspent.add('$cat (Spent \$${spent.toStringAsFixed(0)} / Limit \$${limit.toStringAsFixed(0)})');
          } else if (spent >= limit * 0.8) {
            nearLimit.add('$cat (Spent \$${spent.toStringAsFixed(0)} / Limit \$${limit.toStringAsFixed(0)})');
          }
        }
      });

      if (overspent.isEmpty && nearLimit.isEmpty) {
        return 'Great news! You are currently within limits on all budgeted categories.';
      }

      String reply = '';
      if (overspent.isNotEmpty) {
        reply += '⚠️ **Overspent Categories:**\n' + overspent.map((s) => '• $s').join('\n') + '\n\n';
      }
      if (nearLimit.isNotEmpty) {
        reply += '🔔 **Approaching Limits (>80%):**\n' + nearLimit.map((s) => '• $s').join('\n');
      }
      return reply;
    }

    // Check 5: "how much can i safely spend today" / "daily limit"
    if (m.contains('safely spend today') || m.contains('spend today') || m.contains('daily limit')) {
      final now = DateTime.now();
      final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      final remainingDays = max(1, daysInMonth - now.day);
      final double totalExpenses = expenses.fold(0.0, (s, e) => s + e.amount);
      final double balance = budget.monthlySalary - totalExpenses;
      final double dailyAllowance = balance > 0 ? balance / remainingDays : 0.0;

      return 'With **\$${balance.toStringAsFixed(2)}** remaining in your budget for the next **$remainingDays days**, your safe daily spending limit is **\$${dailyAllowance.toStringAsFixed(2)}** per day.';
    }

    // Check 6: "what are my biggest expenses" / "biggest spending"
    if (m.contains('biggest expense') || m.contains('highest spending') || m.contains('top expense')) {
      if (expenses.isEmpty) return 'No expenses recorded yet.';
      final sorted = List<ExpenseModel>.from(expenses)..sort((a, b) => b.amount.compareTo(a.amount));
      final top = sorted.take(3).toList();
      
      String reply = 'Here are your top 3 largest transactions:\n';
      for (int i = 0; i < top.length; i++) {
        reply += '${i + 1}. **${top[i].merchantName}** - \$${top[i].amount.toStringAsFixed(2)} (${top[i].category})\n';
      }
      return reply;
    }

    // Check 7: "how much money should i save" / "saving rules"
    if (m.contains('should i save') || m.contains('how much to save') || m.contains('savings advice')) {
      final double salary = budget.monthlySalary;
      final targetSavings = salary * 0.20; // 50/30/20 rule
      return 'According to the popular **50/30/20 budget rule**, you should aim to save at least **20% of your income**.\n\nBased on your monthly salary of **\$${salary.toStringAsFixed(2)}**, your recommended monthly savings target is **\$${targetSavings.toStringAsFixed(2)}**.';
    }

    // Check 8: "saving tips" / "give me tips"
    if (m.contains('saving tips') || m.contains('tips') || m.contains('advice')) {
      return 'Here are a few expert financial tips for you:\n\n'
          '1. **Track Subscriptions**: Review monthly auto-renewals. Cancel apps/services you haven\'t used in the last 30 days.\n'
          '2. **The 24-Hour Rule**: Wait 24 hours before making a non-essential purchase to avoid impulse buying.\n'
          '3. **Automate Savings**: Set up an automatic transfer on salary day directly into a savings goal account so you don\'t spend it.\n'
          '4. **Cook at Home**: Dining out or ordering delivery is often 3-4x more expensive than home-cooked meals.';
    }

    // Default Fallback
    return 'I\'m SmartSpend AI, your personal finance bot. You can ask me questions like:\n'
        '• "How much did I spend on Food?"\n'
        '• "Can I buy a tablet for \$400?"\n'
        '• "What is my safe daily limit?"\n'
        '• "Where am I overspending?"\n'
        '• "What are my biggest expenses?"\n'
        '• "Give me saving tips."';
  }
}

class MockAiRepositoryImpl implements AiRepository {
  final RestAiRepositoryImpl _fallback;

  MockAiRepositoryImpl() : _fallback = RestAiRepositoryImpl(ApiService());

  @override
  Future<PredictionModel> getPredictions({
    required double totalExpenses,
    required double remainingBalance,
    required double salary,
    required List<ExpenseModel> expenses,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    return _fallback._calculateLocalPrediction(totalExpenses, remainingBalance, salary, expenses);
  }

  @override
  Future<String> askAiAssistant(
    String userMessage, {
    required List<ExpenseModel> expenses,
    required BudgetModel budget,
  }) async {
    await Future.delayed(const Duration(milliseconds: 1000));
    return _fallback._generateLocalAiReply(userMessage, expenses, budget);
  }
}
