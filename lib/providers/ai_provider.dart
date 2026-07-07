import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chat_message.dart';
import '../models/prediction_model.dart';
import '../models/budget_model.dart';
import 'app_providers.dart';
import 'expense_provider.dart';
import 'budget_provider.dart';
import 'package:uuid/uuid.dart';

// Chat state management
final aiChatProvider = StateNotifierProvider<AiChatNotifier, List<ChatMessage>>((ref) {
  final repo = ref.watch(aiRepositoryProvider);
  return AiChatNotifier(repo, ref);
});

class AiChatNotifier extends StateNotifier<List<ChatMessage>> {
  final _repository;
  final Ref _ref;

  AiChatNotifier(this._repository, this._ref)
      : super([
          ChatMessage(
            id: 'system_welcome',
            text: 'Hello! I am your SmartSpend AI finance assistant. How can I help you manage your money today?\n\nYou can ask me things like:\n• "Where am I overspending?"\n• "Can I buy a laptop for \$800?"\n• "What is my daily limit?"\n• "Give me saving tips."',
            isUser: false,
            timestamp: DateTime.now(),
          )
        ]);

  Future<void> sendChatMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    // Add user message
    state = [...state, userMsg];

    // Read expenses and budget to provide context to the AI helper
    final expenses = _ref.read(expenseProvider).value ?? [];
    final budget = _ref.read(budgetProvider).value ?? _ref.read(budgetProvider.notifier).defaultBudget;

    // Show loading dummy message from AI
    final loadingMsgId = const Uuid().v4();
    state = [
      ...state,
      ChatMessage(
        id: loadingMsgId,
        text: 'Thinking...',
        isUser: false,
        timestamp: DateTime.now(),
      )
    ];

    try {
      final reply = await _repository.askAiAssistant(text, expenses: expenses, budget: budget);
      
      // Replace loading message with actual response
      state = state.map((m) {
        if (m.id == loadingMsgId) {
          return ChatMessage(
            id: loadingMsgId,
            text: reply,
            isUser: false,
            timestamp: DateTime.now(),
          );
        }
        return m;
      }).toList();
    } catch (e) {
      state = state.map((m) {
        if (m.id == loadingMsgId) {
          return ChatMessage(
            id: loadingMsgId,
            text: 'Sorry, I encountered an error. Please try again. Error: $e',
            isUser: false,
            timestamp: DateTime.now(),
          );
        }
        return m;
      }).toList();
    }
  }

  void clearChat() {
    state = [
      ChatMessage(
        id: 'system_welcome',
        text: 'Chat history cleared. How can I help you save money today?',
        isUser: false,
        timestamp: DateTime.now(),
      )
    ];
  }
}

// Prediction screen state provider
final aiPredictionsProvider = FutureProvider<PredictionModel>((ref) async {
  final repo = ref.watch(aiRepositoryProvider);
  final expenses = ref.watch(expenseProvider).value ?? [];
  final budget = ref.watch(budgetProvider).value ?? _refBudgetStub(ref);

  final double totalSpent = expenses.fold(0.0, (s, e) => s + e.amount);
  final double remaining = budget.monthlySalary - totalSpent;

  return await repo.getPredictions(
    totalExpenses: totalSpent,
    remainingBalance: remaining,
    salary: budget.monthlySalary,
    expenses: expenses,
  );
});

BudgetModel _refBudgetStub(Ref ref) {
  // Safe default fallback
  return BudgetModel(
    monthlySalary: 5000.0,
    categoryLimits: {},
  );
}
