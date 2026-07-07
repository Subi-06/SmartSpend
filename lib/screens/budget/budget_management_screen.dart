import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/budget_provider.dart';
import '../../providers/auth_provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';

class BudgetManagementScreen extends ConsumerStatefulWidget {
  const BudgetManagementScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<BudgetManagementScreen> createState() => _BudgetManagementScreenState();
}

class _BudgetManagementScreenState extends ConsumerState<BudgetManagementScreen> {
  final _salaryController = TextEditingController();
  final Map<String, TextEditingController> _limitControllers = {};
  final Map<String, TextEditingController> _merchantControllers = {};
  
  // Inputs for adding a new merchant limit
  final _newMerchantNameController = TextEditingController();
  final _newMerchantLimitController = TextEditingController();

  bool _initialized = false;

  @override
  void dispose() {
    _salaryController.dispose();
    _limitControllers.values.forEach((c) => c.dispose());
    _merchantControllers.values.forEach((c) => c.dispose());
    _newMerchantNameController.dispose();
    _newMerchantLimitController.dispose();
    super.dispose();
  }

  void _initializeFields(double salary, Map<String, double> categoryLimits, Map<String, double> merchantLimits) {
    if (_initialized) return;
    _salaryController.text = salary.toStringAsFixed(0);
    
    // Category limits
    for (final cat in AppConstants.defaultCategories) {
      final val = categoryLimits[cat] ?? 0.0;
      _limitControllers[cat] = TextEditingController(text: val.toStringAsFixed(0));
    }
    
    // Merchant limits
    merchantLimits.forEach((merchant, val) {
      _merchantControllers[merchant] = TextEditingController(text: val.toStringAsFixed(0));
    });
    
    _initialized = true;
  }

  void _saveBudget(double currentSalary, Map<String, double> currentCategoryLimits, Map<String, double> currentMerchantLimits) {
    final double salary = double.tryParse(_salaryController.text) ?? 0.0;
    
    // Save salary
    if (salary != currentSalary) {
      ref.read(budgetProvider.notifier).setSalary(salary);
    }

    // Save individual category limits
    for (final cat in AppConstants.defaultCategories) {
      final double limitVal = double.tryParse(_limitControllers[cat]?.text ?? '0') ?? 0.0;
      if (limitVal != (currentCategoryLimits[cat] ?? 0.0)) {
        ref.read(budgetProvider.notifier).setCategoryLimit(cat, limitVal);
      }
    }

    // Save merchant limits
    // 1. Delete removed ones
    currentMerchantLimits.forEach((m, _) {
      if (!_merchantControllers.containsKey(m)) {
        ref.read(budgetProvider.notifier).setMerchantLimit(m, 0.0);
      }
    });
    // 2. Add or update active ones
    _merchantControllers.forEach((m, controller) {
      final double limitVal = double.tryParse(controller.text) ?? 0.0;
      if (limitVal != (currentMerchantLimits[m] ?? 0.0)) {
        ref.read(budgetProvider.notifier).setMerchantLimit(m, limitVal);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Budget limits updated successfully!'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    context.pop();
  }

  void _addNewMerchantLimit() {
    final name = _newMerchantNameController.text.trim();
    final double limit = double.tryParse(_newMerchantLimitController.text) ?? 0.0;

    if (name.isEmpty || limit <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid app name and limit'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_merchantControllers.containsKey(name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A limit for this app already exists!'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() {
      _merchantControllers[name] = TextEditingController(text: limit.toStringAsFixed(0));
      _newMerchantNameController.clear();
      _newMerchantLimitController.clear();
    });
  }

  void _removeMerchantLimit(String name) {
    setState(() {
      final controller = _merchantControllers.remove(name);
      controller?.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final budgetState = ref.watch(budgetProvider);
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
        title: const Text('Budget Limits'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.colorScheme.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: budgetState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading budget: $err')),
        data: (budget) {
          _initializeFields(budget.monthlySalary, budget.categoryLimits, budget.merchantLimits);

          // Calculate current total allocated budget
          double totalAllocated = 0.0;
          for (final cat in AppConstants.defaultCategories) {
            totalAllocated += double.tryParse(_limitControllers[cat]?.text ?? '0') ?? 0.0;
          }
          _merchantControllers.forEach((_, controller) {
            totalAllocated += double.tryParse(controller.text) ?? 0.0;
          });

          final bool isOverAllocation = totalAllocated > budget.monthlySalary;

          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Salary Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Monthly Income',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Set your monthly salary to calculate savings ratios.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _salaryController,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: 'Monthly Salary',
                                    prefixText: '$currencySymbol ',
                                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Allocation Warning or Summary
                        Card(
                          color: isOverAllocation
                              ? AppColors.danger.withOpacity(0.08)
                              : theme.colorScheme.primary.withOpacity(0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isOverAllocation ? AppColors.danger : theme.colorScheme.primary,
                              width: 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                Icon(
                                  isOverAllocation ? Icons.warning_amber_rounded : Icons.info_outline,
                                  color: isOverAllocation ? AppColors.danger : theme.colorScheme.primary,
                                  size: 28,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Budget Allocation Summary',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isOverAllocation ? AppColors.danger : theme.colorScheme.primary,
                                        ),
                                      ),
                                      Text(
                                        'Allocated: $currencySymbol${totalAllocated.toStringAsFixed(0)} / $currencySymbol${budget.monthlySalary.toStringAsFixed(0)}',
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                      if (isOverAllocation)
                                        const Text(
                                          'Warning: App & Category budgets exceed salary!',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.danger,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        Text(
                          'Category Limits',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),

                        // Categories List
                        ListView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          itemCount: AppConstants.defaultCategories.length,
                          itemBuilder: (context, index) {
                            final cat = AppConstants.defaultCategories[index];
                            final controller = _limitControllers[cat];

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                                      child: Icon(_getCategoryIcon(cat), color: theme.colorScheme.primary),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        cat,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 100,
                                      child: TextField(
                                        controller: controller,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setState(() {}),
                                        textAlign: TextAlign.right,
                                        decoration: InputDecoration(
                                          prefixText: currencySymbol,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // App & Merchant Limits Section
                        Text(
                          'App & Merchant Specific Limits',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Set specific limits for online apps (e.g., Amazon, Flipkart, Netflix, Uber).',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),

                        // Form to add a new merchant limit
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Add Custom App Limit',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _newMerchantNameController,
                                        decoration: const InputDecoration(
                                          labelText: 'App Name',
                                          hintText: 'e.g. Amazon',
                                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextField(
                                        controller: _newMerchantLimitController,
                                        keyboardType: TextInputType.number,
                                        decoration: InputDecoration(
                                          labelText: 'Limit',
                                          prefixText: '$currencySymbol ',
                                          hintText: '100',
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _addNewMerchantLimit,
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Add Limit'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Active Merchant Limits List
                        _merchantControllers.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16.0),
                                child: Text(
                                  'No custom app limits set yet.',
                                  style: TextStyle(fontStyle: FontStyle.italic),
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                itemCount: _merchantControllers.length,
                                itemBuilder: (context, index) {
                                  final String merchantName = _merchantControllers.keys.elementAt(index);
                                  final controller = _merchantControllers[merchantName]!;

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: theme.colorScheme.secondary.withOpacity(0.1),
                                            child: Icon(Icons.smartphone_rounded, color: theme.colorScheme.secondary),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Text(
                                              merchantName,
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 80,
                                            child: TextField(
                                              controller: controller,
                                              keyboardType: TextInputType.number,
                                              onChanged: (_) => setState(() {}),
                                              textAlign: TextAlign.right,
                                              decoration: InputDecoration(
                                                prefixText: currencySymbol,
                                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                                            onPressed: () => _removeMerchantLimit(merchantName),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
                
                // Bottom Save Button
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: ElevatedButton(
                    onPressed: () => _saveBudget(budget.monthlySalary, budget.categoryLimits, budget.merchantLimits),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      backgroundColor: theme.brightness == Brightness.dark 
                          ? theme.colorScheme.primary 
                          : null,
                      foregroundColor: theme.brightness == Brightness.dark 
                          ? Colors.black 
                          : null,
                    ),
                    child: const Text('Save All Budget Limits'),
                  ),
                ),
              ],
            ),
          );
        },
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
}
