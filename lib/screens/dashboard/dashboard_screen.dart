import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/app_providers.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../models/expense_model.dart';
import '../../models/budget_model.dart';
import '../../widgets/gradient_card.dart';
import '../../widgets/circular_score_indicator.dart';
import '../../widgets/permission_dialog.dart';
import '../../services/notification_service.dart';
import '../../utils/formatters.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  double _calculateMonthlyExpenses(List<ExpenseModel> expenses) {
    final now = DateTime.now();
    return expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double _calculateHealthScore(List<ExpenseModel> expenses, BudgetModel budget) {
    if (budget.monthlySalary <= 0) return 50.0;
    
    final now = DateTime.now();
    final currentMonthExpenses = expenses.where((e) => e.date.year == now.year && e.date.month == now.month).toList();
    final double totalSpent = currentMonthExpenses.fold(0.0, (sum, e) => sum + e.amount);
    
    double baseScore = 75.0;

    // 1. Savings rate factor (Ideal: >= 20% of salary saved)
    final savingsRate = (budget.monthlySalary - totalSpent) / budget.monthlySalary;
    if (savingsRate >= 0.25) {
      baseScore += 15;
    } else if (savingsRate >= 0.10) {
      baseScore += 5;
    } else if (savingsRate < 0) {
      baseScore -= 25; // Debt
    } else {
      baseScore -= 5; // Low savings rate
    }

    // 2. Overspent categories factor
    int overspentCount = 0;
    for (final cat in AppConstants.defaultCategories) {
      final limit = budget.categoryLimits[cat] ?? 0.0;
      if (limit > 0) {
        final spent = currentMonthExpenses.where((e) => e.category == cat).fold(0.0, (sum, e) => sum + e.amount);
        if (spent > limit) {
          overspentCount++;
        }
      }
    }
    baseScore -= (overspentCount * 6);

    // 3. Over budget overall factor
    if (budget.totalBudgeted > 0 && totalSpent > budget.totalBudgeted) {
      baseScore -= 10;
    }

    return max(0.0, min(100.0, baseScore));
  }

  List<String> _getHealthSuggestions(double score, double totalSpent, BudgetModel budget, List<ExpenseModel> expenses) {
    List<String> suggestions = [];
    if (score >= 85) {
      suggestions.add('Excellent job! You are maintaining a healthy savings rate. Consider allocating extra cash to your Savings Goals.');
    } else {
      final now = DateTime.now();
      final currentMonthExpenses = expenses.where((e) => e.date.year == now.year && e.date.month == now.month).toList();

      // Check if salary exceeded
      if (totalSpent > budget.monthlySalary) {
        suggestions.add('Urgent: Your expenses have exceeded your salary. Freeze non-essential purchases immediately.');
      }
      
      // Check individual categories
      for (final cat in AppConstants.defaultCategories) {
        final limit = budget.categoryLimits[cat] ?? 0.0;
        if (limit > 0) {
          final spent = currentMonthExpenses.where((e) => e.category == cat).fold(0.0, (sum, e) => sum + e.amount);
          if (spent > limit) {
            suggestions.add('Reduce spending in "$cat" which has exceeded its limit of \$${limit.toStringAsFixed(0)}.');
          }
        }
      }
      
      if (suggestions.isEmpty) {
        suggestions.add('Try to save at least 20% of your salary. Small reductions in Groceries or Dining Out can help.');
        suggestions.add('Review and cancel unused monthly recurring bills or subscriptions.');
      }
    }
    return suggestions;
  }

  int _getRemainingDaysInMonth() {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return lastDay - now.day;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check and request SMS permission if not decided yet
    final prefs = ref.watch(sharedPreferencesProvider);
    final decided = prefs.getBool('sms_permission_decided') ?? false;
    if (!decided) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final granted = await PermissionDialog.show(context);
        await prefs.setBool('sms_permission_decided', true);

        if (granted) {
          ref.read(notificationServiceProvider).triggerNotification(
            title: 'SMS Tracking Active',
            body: 'Automatic banking transaction tracking has been successfully enabled.',
            type: NotificationType.budgetAlert,
          );
        }
      });
    }

    final theme = Theme.of(context);
    final userState = ref.watch(authProvider);
    final budgetState = ref.watch(budgetProvider);
    final expensesState = ref.watch(expenseProvider);

    final user = userState.value;
    final currencySymbol = user?.currency.contains('INR') == true
        ? '₹'
        : user?.currency.contains('EUR') == true
            ? '€'
            : user?.currency.contains('GBP') == true
                ? '£'
                : user?.currency.contains('JPY') == true
                    ? '¥'
                    : '\$';

    return Scaffold(
      body: SafeArea(
        child: expensesState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading dashboard: $err')),
          data: (expenses) {
            return budgetState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading budget: $err')),
              data: (budget) {
                final double monthlyExpenses = _calculateMonthlyExpenses(expenses);
                final double remainingBalance = budget.monthlySalary - monthlyExpenses;
                final double totalBudget = budget.totalBudgeted;
                final double utilization = totalBudget > 0 
                    ? (monthlyExpenses / totalBudget)
                    : 0.0;
                final double healthScore = _calculateHealthScore(expenses, budget);
                final int remainingDays = _getRemainingDaysInMonth();
                final int totalDays = DateTime(DateTime.now().year, DateTime.now().month + 1, 0).day;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Profile Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome back,',
                                style: theme.textTheme.bodyMedium,
                              ),
                              Text(
                                user?.displayName ?? 'SmartSpender',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: Icon(
                              theme.brightness == Brightness.dark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              color: theme.colorScheme.primary,
                            ),
                            onPressed: () {
                              ref.read(themeProvider.notifier).toggleTheme();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Balance Gradient Card
                      GradientCard(
                        gradient: theme.brightness == Brightness.dark
                            ? AppColors.cardGradient1
                            : AppColors.primaryGradient,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'REMAINING BALANCE',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withOpacity(0.8),
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$currencySymbol${remainingBalance.toStringAsFixed(2)}',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Salary Income',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.7),
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      '$currencySymbol${budget.monthlySalary.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Spent This Month',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.7),
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      '$currencySymbol${monthlyExpenses.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Health Score & Budget Utilization Side-by-Side
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Financial Health Score Card
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  children: [
                                    Text(
                                      'Financial Health',
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontSize: 15,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 12),
                                    CircularScoreIndicator(score: healthScore),
                                    const SizedBox(height: 8),
                                    Text(
                                      healthScore >= 80
                                          ? 'Excellent'
                                          : healthScore >= 60
                                              ? 'Good'
                                              : healthScore >= 40
                                                  ? 'Needs Work'
                                                  : 'Critical',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: healthScore >= 80
                                            ? AppColors.success
                                            : healthScore >= 60
                                                ? AppColors.info
                                                : healthScore >= 40
                                                    ? AppColors.warning
                                                    : AppColors.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Budget Utilization Card
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Budget Utilization',
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontSize: 15,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    Center(
                                      child: Text(
                                        '${(utilization * 100).toStringAsFixed(0)}%',
                                        style: theme.textTheme.titleLarge?.copyWith(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w900,
                                          color: utilization > 1.0
                                              ? AppColors.danger
                                              : utilization > 0.8
                                                  ? AppColors.warning
                                                  : theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    LinearProgressIndicator(
                                      value: min(1.0, utilization),
                                      backgroundColor: theme.brightness == Brightness.dark
                                          ? AppColors.darkBorder
                                          : AppColors.lightBorder,
                                      color: utilization > 1.0
                                          ? AppColors.danger
                                          : utilization > 0.8
                                              ? AppColors.warning
                                              : theme.colorScheme.primary,
                                      minHeight: 8,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Budget: $currencySymbol${totalBudget.toStringAsFixed(0)}',
                                      style: theme.textTheme.bodyMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Month Completion Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Month Progress',
                                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
                                  ),
                                  Text(
                                    '$remainingDays days left',
                                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: (totalDays - remainingDays) / totalDays,
                                backgroundColor: theme.brightness == Brightness.dark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder,
                                color: theme.colorScheme.secondary,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Quick Actions Section
                      Text(
                        'Quick Actions',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildActionButton(
                            context,
                            icon: Icons.add_circle_outline_rounded,
                            label: 'Add Cost',
                            onTap: () => _showAddExpenseModal(context, ref, currencySymbol),
                          ),
                          _buildActionButton(
                            context,
                            icon: Icons.track_changes_rounded,
                            label: 'Set Limits',
                            onTap: () => _showBudgetSettings(context),
                          ),
                          _buildActionButton(
                            context,
                            icon: Icons.online_prediction_rounded,
                            label: 'AI Forecast',
                            onTap: () => context.push('/ai-predictions'),
                          ),
                          _buildActionButton(
                            context,
                            icon: Icons.ads_click_rounded,
                            label: 'Savings',
                            onTap: () => context.push('/savings-goals'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Financial Health Suggestions Card
                      Card(
                        color: theme.colorScheme.primary.withOpacity(0.05),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: theme.colorScheme.primary.withOpacity(0.15),
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.tips_and_updates_rounded, color: theme.colorScheme.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'AI Health Insights',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ..._getHealthSuggestions(healthScore, monthlyExpenses, budget, expenses)
                                  .map((s) => Padding(
                                        padding: const EdgeInsets.only(bottom: 6.0),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                                            Expanded(
                                              child: Text(
                                                s,
                                                style: theme.textTheme.bodyMedium?.copyWith(
                                                  color: theme.brightness == Brightness.dark
                                                      ? AppColors.darkTextPrimary
                                                      : AppColors.lightTextPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ))
                                  .toList(),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Recent Transactions Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Transactions',
                            style: theme.textTheme.titleMedium,
                          ),
                          TextButton(
                            onPressed: () => context.go('/transactions'),
                            child: const Text('See All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Render up to 3 recent expenses
                      expenses.isEmpty
                          ? const Card(
                              child: Padding(
                                padding: EdgeInsets.all(20.0),
                                child: Center(child: Text('No expenses recorded yet. Click Add Cost!')),
                              ),
                            )
                          : ListView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: min(3, expenses.length),
                              itemBuilder: (context, index) {
                                final exp = expenses[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: theme.colorScheme.secondary.withOpacity(0.1),
                                      child: Icon(_getCategoryIcon(exp.category), color: theme.colorScheme.secondary),
                                    ),
                                    title: Text(
                                      exp.merchantName,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(
                                      '${DateFormat('MMM d, h:mm a').format(exp.date)} • ${exp.paymentMethod}',
                                      style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color),
                                    ),
                                    trailing: Text(
                                      '-$currencySymbol${exp.amount.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.danger,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddExpenseModal(context, ref, currencySymbol),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 28),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case AppConstants.catShopping:
        return Icons.shopping_bag_outlined;
      case AppConstants.catFood:
        return Icons.restaurant_rounded;
      case AppConstants.catTravel:
        return Icons.directions_car_rounded;
      case AppConstants.catEntertainment:
        return Icons.confirmation_number_outlined;
      case AppConstants.catBills:
        return Icons.receipt_outlined;
      case AppConstants.catHealthcare:
        return Icons.medication_rounded;
      case AppConstants.catEducation:
        return Icons.school_rounded;
      case AppConstants.catGroceries:
        return Icons.local_grocery_store_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  void _showBudgetSettings(BuildContext context) {
    context.push('/budget-management');
  }

  void _showAddExpenseModal(BuildContext context, WidgetRef ref, String currencySymbol) {
    final merchantController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    String selectedCategory = AppConstants.defaultCategories.first;
    DateTime selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final theme = Theme.of(context);
            return Container(
              padding: EdgeInsets.only(
                top: 24,
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Add New Expense', style: theme.textTheme.titleMedium),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        )
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: merchantController,
                      decoration: const InputDecoration(
                        labelText: 'Merchant Name',
                        hintText: 'e.g. Amazon, Starbucks',
                        prefixIcon: Icon(Icons.store_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        hintText: '0.00',
                        prefixText: '$currencySymbol ',
                        prefixIcon: const Icon(Icons.attach_money_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_rounded),
                      ),
                      items: AppConstants.defaultCategories
                          .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            selectedCategory = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Date Selector
                    InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2025),
                          lastDate: DateTime(2028),
                        );
                        if (date != null) {
                          setState(() {
                            selectedDate = date;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                        decoration: BoxDecoration(
                          color: theme.inputDecorationTheme.fillColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.calendar_today_rounded, color: theme.colorScheme.primary),
                                const SizedBox(width: 12),
                                Text(
                                  'Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ],
                            ),
                            Icon(Icons.arrow_drop_down, color: theme.colorScheme.onSurface),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Notes',
                        hintText: 'Extra details...',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        final merchant = merchantController.text.trim();
                        final amount = double.tryParse(amountController.text) ?? 0.0;
                        if (merchant.isEmpty || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please fill all fields with valid data')),
                          );
                          return;
                        }

                        final newExpense = ExpenseModel(
                          id: '', // Generated in repository
                          merchantName: merchant,
                          amount: amount,
                          category: selectedCategory,
                          date: selectedDate,
                          notes: notesController.text.trim(),
                          paymentMethod: 'Manual',
                          timestamp: DateTime.now(),
                        );

                        ref.read(expenseProvider.notifier).addExpense(newExpense);
                        Navigator.pop(context);
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Expense added successfully!'),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                      child: const Text('Save Expense'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
