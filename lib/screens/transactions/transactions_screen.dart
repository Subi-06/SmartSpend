import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../models/expense_model.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filteredExpenses = ref.watch(filteredExpensesProvider);
    final expensesState = ref.watch(expenseProvider);
    
    // Read search, filter and sort state
    final searchQuery = ref.watch(expenseSearchQueryProvider);
    final selectedCategory = ref.watch(expenseCategoryFilterProvider);
    final currentSort = ref.watch(expenseSortProvider);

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
        title: const Text('Transactions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cleaning_services_rounded),
            tooltip: 'Reset Filters',
            onPressed: () {
              ref.read(expenseSearchQueryProvider.notifier).state = '';
              ref.read(expenseCategoryFilterProvider.notifier).state = null;
              ref.read(expenseMonthFilterProvider.notifier).state = null;
              ref.read(expenseSortProvider.notifier).state = 'Date (Newest)';
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Search Bar & Sort Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (val) {
                        ref.read(expenseSearchQueryProvider.notifier).state = val;
                      },
                      decoration: InputDecoration(
                        hintText: 'Search merchant, notes...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        fillColor: theme.brightness == Brightness.dark
                            ? AppColors.darkSurface
                            : AppColors.lightSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Sort Trigger Dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: theme.brightness == Brightness.dark
                          ? AppColors.darkSurface
                          : AppColors.lightSurfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: currentSort,
                        icon: Icon(Icons.sort_rounded, color: theme.colorScheme.primary),
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(expenseSortProvider.notifier).state = val;
                          }
                        },
                        items: ['Date (Newest)', 'Date (Oldest)', 'Amount (Highest)', 'Amount (Lowest)']
                            .map((opt) => DropdownMenuItem(
                                  value: opt,
                                  child: Text(opt, style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Horizontally Scrolling Category Chips
            Container(
              height: 48,
              margin: const EdgeInsets.symmetric(vertical: 8.0),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.defaultCategories.length + 1,
                itemBuilder: (context, index) {
                  final bool isAll = index == 0;
                  final String? catName = isAll ? null : AppConstants.defaultCategories[index - 1];
                  final bool isSelected = isAll 
                      ? selectedCategory == null 
                      : selectedCategory == catName;

                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: ChoiceChip(
                      label: Text(isAll ? 'All' : catName!),
                      selected: isSelected,
                      selectedColor: theme.colorScheme.primary.withOpacity(0.2),
                      checkmarkColor: theme.colorScheme.primary,
                      labelStyle: TextStyle(
                        color: isSelected 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.onSurface.withOpacity(0.8),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (val) {
                        ref.read(expenseCategoryFilterProvider.notifier).state = val ? catName : null;
                      },
                    ),
                  );
                },
              ),
            ),

            // 3. Transactions List
            Expanded(
              child: expensesState.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Error loading transactions: $err')),
                data: (_) {
                  if (filteredExpenses.isEmpty) {
                    return const Center(
                      child: Text(
                        'No transactions match filters.',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    itemCount: filteredExpenses.length,
                    itemBuilder: (context, index) {
                      final exp = filteredExpenses[index];

                      return Dismissible(
                        key: Key(exp.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 28),
                        ),
                        confirmDismiss: (dir) async {
                          return await showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Expense?'),
                              content: Text('Are you sure you want to delete "${exp.merchantName}"?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
                                ),
                              ],
                            ),
                          );
                        },
                        onDismissed: (_) {
                          ref.read(expenseProvider.notifier).deleteExpense(exp.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('"${exp.merchantName}" deleted.'),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () {
                                  ref.read(expenseProvider.notifier).addExpense(exp);
                                },
                              ),
                            ),
                          );
                        },
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onDoubleTap: () => _showEditExpenseModal(context, ref, exp, currencySymbol),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: theme.colorScheme.secondary.withOpacity(0.1),
                                    child: Icon(_getCategoryIcon(exp.category), color: theme.colorScheme.secondary),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          exp.merchantName,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${DateFormat('MMM d, yyyy • h:mm a').format(exp.date)} • ${exp.paymentMethod}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                                          ),
                                        ),
                                        if (exp.notes.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            exp.notes,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontStyle: FontStyle.italic,
                                              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '-$currencySymbol${exp.amount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.danger,
                                      fontSize: 17,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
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

  void _showEditExpenseModal(BuildContext context, WidgetRef ref, ExpenseModel expense, String currencySymbol) {
    final merchantController = TextEditingController(text: expense.merchantName);
    final amountController = TextEditingController(text: expense.amount.toStringAsFixed(2));
    final notesController = TextEditingController(text: expense.notes);
    String selectedCategory = expense.category;
    DateTime selectedDate = expense.date;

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
                        Text('Edit Transaction', style: theme.textTheme.titleMedium),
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
                        prefixIcon: Icon(Icons.store_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount',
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
                    
                    // Date picker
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

                        final updated = expense.copyWith(
                          merchantName: merchant,
                          amount: amount,
                          category: selectedCategory,
                          date: selectedDate,
                          notes: notesController.text.trim(),
                        );

                        ref.read(expenseProvider.notifier).updateExpense(updated);
                        Navigator.pop(context);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Transaction updated!'),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                      child: const Text('Save Changes'),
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
