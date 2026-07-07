import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/savings_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/savings_goal_model.dart';
import '../../constants/app_colors.dart';

class SavingsGoalsScreen extends ConsumerWidget {
  const SavingsGoalsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final goalsState = ref.watch(savingsProvider);
    final user = ref.watch(authProvider).value;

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
      appBar: AppBar(
        title: const Text('Savings Goals'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.colorScheme.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: goalsState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading goals: $err')),
          data: (goals) {
            if (goals.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(28.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.savings_outlined, size: 64, color: theme.colorScheme.primary.withOpacity(0.5)),
                      const SizedBox(height: 16),
                      Text('No Savings Goals', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      const Text(
                        'Set aside funds for a new car, a laptop, or an emergency fund to secure your financial future!',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () => _showAddGoalModal(context, ref),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Create New Goal'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: goals.length,
              itemBuilder: (context, index) {
                final goal = goals[index];
                final double pct = goal.percentComplete;
                final bool isCompleted = pct >= 1.0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isCompleted
                          ? AppColors.success.withOpacity(0.4)
                          : theme.brightness == Brightness.dark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Title row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    goal.name,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      decoration: isCompleted ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Target Date: ${DateFormat('MMM d, yyyy').format(goal.targetDate)} • ${goal.daysRemaining} days left',
                                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                              onPressed: () => _confirmDelete(context, ref, goal),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Progress row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$currencySymbol${goal.currentProgress.toStringAsFixed(0)} Saved',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCompleted ? AppColors.success : theme.colorScheme.primary,
                              ),
                            ),
                            Text(
                              'Goal: $currencySymbol${goal.targetAmount.toStringAsFixed(0)}',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Linear progress indicator
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 8,
                            backgroundColor: theme.brightness == Brightness.dark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                            color: isCompleted ? AppColors.success : theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Action Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isCompleted ? 'Goal Completed! 🎉' : '${(pct * 100).toStringAsFixed(0)}% reached',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isCompleted ? AppColors.success : theme.colorScheme.secondary,
                              ),
                            ),
                            if (!isCompleted)
                              OutlinedButton.icon(
                                onPressed: () => _showAddSavingsDialog(context, ref, goal, currencySymbol),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text('Add Savings', style: TextStyle(fontSize: 13)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: ref.watch(savingsProvider).maybeWhen(
            data: (goals) => goals.isNotEmpty
                ? FloatingActionButton(
                    onPressed: () => _showAddGoalModal(context, ref),
                    child: const Icon(Icons.add),
                  )
                : null,
            orElse: () => null,
          ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, SavingsGoalModel goal) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Savings Goal?'),
        content: Text('Are you sure you want to delete your goal for "${goal.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(savingsProvider.notifier).deleteGoal(goal.id);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  void _showAddSavingsDialog(BuildContext context, WidgetRef ref, SavingsGoalModel goal, String currencySymbol) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add Savings: ${goal.name}'),
        content: TextField(
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Deposit Amount',
            prefixText: '$currencySymbol ',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final amt = double.tryParse(amountController.text) ?? 0.0;
              if (amt > 0) {
                ref.read(savingsProvider.notifier).addSavings(goal.id, amt);
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showAddGoalModal(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 30));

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
                        Text('Create Savings Goal', style: theme.textTheme.titleMedium),
                        IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Goal Name',
                        hintText: 'e.g. Vacation, House Downpayment',
                        prefixIcon: Icon(Icons.star_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Target Amount',
                        hintText: '0.00',
                        prefixIcon: Icon(Icons.savings_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Target Date picker
                    InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now().add(const Duration(days: 1)),
                          lastDate: DateTime(2035),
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
                                  'Target Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ],
                            ),
                            Icon(Icons.arrow_drop_down, color: theme.colorScheme.onSurface),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        final name = nameController.text.trim();
                        final amount = double.tryParse(amountController.text) ?? 0.0;
                        if (name.isEmpty || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a valid goal name and target amount')),
                          );
                          return;
                        }

                        final newGoal = SavingsGoalModel(
                          id: '', // Generated in repository
                          name: name,
                          targetAmount: amount,
                          targetDate: selectedDate,
                          currentProgress: 0.0,
                        );

                        ref.read(savingsProvider.notifier).addGoal(newGoal);
                        Navigator.pop(context);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Savings goal created! Start saving now.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      },
                      child: const Text('Create Goal'),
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
