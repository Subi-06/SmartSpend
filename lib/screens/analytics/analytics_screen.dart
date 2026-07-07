import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../models/expense_model.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String _timeFrame = 'Monthly'; // 'Weekly', 'Monthly', 'Yearly'

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expensesState = ref.watch(expenseProvider);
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
        title: const Text('Analytics'),
      ),
      body: SafeArea(
        child: expensesState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading analytics: $err')),
          data: (expenses) {
            if (expenses.isEmpty) {
              return const Center(child: Text('Add transactions to view analytics charts!'));
            }

            // Filter expenses based on selected timeframe
            final now = DateTime.now();
            List<ExpenseModel> periodExpenses = [];
            if (_timeFrame == 'Weekly') {
              // Last 7 days
              final weekAgo = now.subtract(const Duration(days: 7));
              periodExpenses = expenses.where((e) => e.date.isAfter(weekAgo)).toList();
            } else if (_timeFrame == 'Monthly') {
              // Current month
              periodExpenses = expenses.where((e) => e.date.year == now.year && e.date.month == now.month).toList();
            } else {
              // Current year
              periodExpenses = expenses.where((e) => e.date.year == now.year).toList();
            }

            if (periodExpenses.isEmpty) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildTimeframeSelector(theme),
                    const SizedBox(height: 80),
                    const Center(child: Text('No expenses recorded for this period.')),
                  ],
                ),
              );
            }

            // Calculations
            final double totalSpent = periodExpenses.fold(0.0, (s, e) => s + e.amount);
            
            // Category-wise totals
            final Map<String, double> categoryTotals = {};
            for (final cat in AppConstants.defaultCategories) {
              final sum = periodExpenses.where((e) => e.category == cat).fold(0.0, (s, e) => s + e.amount);
              if (sum > 0) {
                categoryTotals[cat] = sum;
              }
            }

            // Highest category
            String highestCategory = 'None';
            double highestCategoryAmount = 0.0;
            categoryTotals.forEach((cat, amt) {
              if (amt > highestCategoryAmount) {
                highestCategoryAmount = amt;
                highestCategory = cat;
              }
            });

            // Daily averages
            final daysCount = _timeFrame == 'Weekly' ? 7 : (_timeFrame == 'Monthly' ? now.day : 30);
            final double avgDaily = totalSpent / max(1, daysCount);
            final double avgWeekly = avgDaily * 7;

            // Highest spending day in current list
            final Map<String, double> dayTotals = {};
            for (final exp in periodExpenses) {
              final dayKey = DateFormat('EEEE, MMM d').format(exp.date);
              dayTotals[dayKey] = (dayTotals[dayKey] ?? 0.0) + exp.amount;
            }
            String highestDay = 'None';
            double highestDayAmount = 0.0;
            dayTotals.forEach((day, amt) {
              if (amt > highestDayAmount) {
                highestDayAmount = amt;
                highestDay = day;
              }
            });

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTimeframeSelector(theme),
                  const SizedBox(height: 20),

                  // Total Spent Metrics Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Text('TOTAL SPENDING', style: theme.textTheme.bodyMedium?.copyWith(letterSpacing: 1)),
                          const SizedBox(height: 4),
                          Text(
                            '$currencySymbol${totalSpent.toStringAsFixed(2)}',
                            style: theme.textTheme.titleLarge?.copyWith(fontSize: 28, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Chart 1: Category Breakdown (Pie Chart)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Category Breakdown', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 200,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 4,
                                centerSpaceRadius: 40,
                                sections: _buildPieChartSections(categoryTotals, theme),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildLegendList(categoryTotals, totalSpent, theme, currencySymbol),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Chart 2: Daily Spending Volume (Bar Chart)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Daily Spending Volume', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 200,
                            child: BarChart(
                              BarChartData(
                                barGroups: _buildBarChartGroups(periodExpenses, theme),
                                borderData: FlBorderData(show: false),
                                gridData: const FlGridData(show: false),
                                titlesData: FlTitlesData(
                                  show: true,
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        // Display weekday or date
                                        final dayIdx = value.toInt();
                                        if (dayIdx >= 0 && dayIdx < 7) {
                                          final date = now.subtract(Duration(days: 6 - dayIdx));
                                          return Padding(
                                            padding: const EdgeInsets.only(top: 6.0),
                                            child: Text(
                                              DateFormat('E').format(date),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: theme.colorScheme.onSurface.withOpacity(0.6),
                                              ),
                                            ),
                                          );
                                        }
                                        return const Text('');
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Chart 3: Cumulative Spending Trend (Line Chart)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cumulative Spending Trend', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 180,
                            child: LineChart(
                              LineChartData(
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: _buildCumulativeSpots(periodExpenses),
                                    isCurved: true,
                                    color: theme.colorScheme.primary,
                                    barWidth: 4,
                                    isStrokeCapRound: true,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: theme.colorScheme.primary.withOpacity(0.1),
                                    ),
                                  ),
                                ],
                                borderData: FlBorderData(show: false),
                                gridData: const FlGridData(show: false),
                                titlesData: const FlTitlesData(
                                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Detailed Financial Statistics
                  Text('Detailed Metrics', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  _buildStatRow(theme, 'Highest Expense Category', '$highestCategory ($currencySymbol${highestCategoryAmount.toStringAsFixed(0)})'),
                  _buildStatRow(theme, 'Highest Expense Day', '$highestDay ($currencySymbol${highestDayAmount.toStringAsFixed(0)})'),
                  _buildStatRow(theme, 'Average Daily Spending', '$currencySymbol${avgDaily.toStringAsFixed(2)}'),
                  _buildStatRow(theme, 'Average Weekly Spending', '$currencySymbol${avgWeekly.toStringAsFixed(2)}'),
                  
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTimeframeSelector(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.inputDecorationTheme.fillColor,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: ['Weekly', 'Monthly', 'Yearly'].map((tf) {
          final isSelected = _timeFrame == tf;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _timeFrame = tf;
                });
              },
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? theme.brightness == Brightness.dark
                          ? theme.colorScheme.surface
                          : Colors.white
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          )
                        ]
                      : null,
                ),
                child: Text(
                  tf,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  List<PieChartSectionData> _buildPieChartSections(Map<String, double> categoryTotals, ThemeData theme) {
    final colors = [
      theme.colorScheme.primary,
      theme.colorScheme.secondary,
      theme.colorScheme.tertiary,
      AppColors.success,
      AppColors.warning,
      AppColors.danger,
      AppColors.info,
      Colors.indigoAccent,
      Colors.amberAccent,
    ];

    int i = 0;
    return categoryTotals.entries.map((entry) {
      final color = colors[i % colors.length];
      i++;
      return PieChartSectionData(
        value: entry.value,
        title: '', // Don't show text on slices to keep it clean, show in legend list below
        color: color,
        radius: 35,
      );
    }).toList();
  }

  Widget _buildLegendList(Map<String, double> categoryTotals, double totalSpent, ThemeData theme, String currencySymbol) {
    final colors = [
      theme.colorScheme.primary,
      theme.colorScheme.secondary,
      theme.colorScheme.tertiary,
      AppColors.success,
      AppColors.warning,
      AppColors.danger,
      AppColors.info,
      Colors.indigoAccent,
      Colors.amberAccent,
    ];

    int i = 0;
    return Column(
      children: categoryTotals.entries.map((entry) {
        final color = colors[i % colors.length];
        i++;
        final double pct = (entry.value / totalSpent) * 100;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(
                '$currencySymbol${entry.value.toStringAsFixed(0)} (${pct.toStringAsFixed(0)}%)',
                style: TextStyle(color: theme.textTheme.bodyMedium?.color),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  List<BarChartGroupData> _buildBarChartGroups(List<ExpenseModel> periodExpenses, ThemeData theme) {
    final now = DateTime.now();
    // Group expenses of last 7 calendar days
    final Map<int, double> dailySum = {};
    for (int i = 0; i < 7; i++) {
      dailySum[i] = 0.0;
    }

    for (final exp in periodExpenses) {
      final diff = now.difference(exp.date).inDays;
      if (diff >= 0 && diff < 7) {
        final dayIdx = 6 - diff; // 0 = 6 days ago, 6 = today
        dailySum[dayIdx] = (dailySum[dayIdx] ?? 0.0) + exp.amount;
      }
    }

    return dailySum.entries.map((entry) {
      return BarChartGroupData(
        x: entry.key,
        barRods: [
          BarChartRodData(
            toY: entry.value,
            color: theme.colorScheme.secondary,
            width: 14,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    }).toList();
  }

  List<FlSpot> _buildCumulativeSpots(List<ExpenseModel> periodExpenses) {
    // Cumulative monthly spending line
    // Sort expenses chronologically
    final sorted = List<ExpenseModel>.from(periodExpenses)..sort((a, b) => a.date.compareTo(b.date));
    
    final List<FlSpot> spots = [];
    double cumulative = 0.0;
    spots.add(const FlSpot(0, 0)); // Starting spot

    for (int i = 0; i < sorted.length; i++) {
      cumulative += sorted[i].amount;
      spots.add(FlSpot((i + 1).toDouble(), cumulative));
    }

    return spots;
  }

  Widget _buildStatRow(ThemeData theme, String label, String value) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
            Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
          ],
        ),
      ),
    );
  }
}
