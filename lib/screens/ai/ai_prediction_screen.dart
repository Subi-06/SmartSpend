import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/ai_provider.dart';
import '../../providers/auth_provider.dart';
import '../../constants/app_colors.dart';

class AiPredictionScreen extends ConsumerWidget {
  const AiPredictionScreen({Key? key}) : super(key: key);

  Color _getRiskColor(String risk) {
    switch (risk.toLowerCase()) {
      case 'critical':
        return AppColors.danger;
      case 'high':
        return AppColors.warning;
      case 'medium':
        return AppColors.info;
      default:
        return AppColors.success;
    }
  }

  String _getRiskAdvice(String risk) {
    switch (risk.toLowerCase()) {
      case 'critical':
        return '🚨 CRITICAL RISK: You are on track to significantly overspend. Cut all non-essential outflows immediately. Consider creating automated category constraints.';
      case 'high':
        return '⚠️ HIGH RISK: Current trends indicate you will exceed your salary budget. Postpone major shopping lists and dine out less.';
      case 'medium':
        return '🔔 MODERATE RISK: You are close to your safety limits. A few minor adjustments in entertainment or shopping can ensure a positive monthly saving.';
      default:
        return '✅ LOW RISK: Splendid! You are managing your budget very well. Keep up this discipline to hit your savings goals early.';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final predictionsAsync = ref.watch(aiPredictionsProvider);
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
        title: const Text('AI Spending Forecast'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.colorScheme.onBackground),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: predictionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Failed to calculate forecasts: $err')),
          data: (pred) {
            final riskColor = _getRiskColor(pred.budgetRiskLevel);
            final advice = _getRiskAdvice(pred.budgetRiskLevel);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Summary card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          const Icon(Icons.psychology_alt_rounded, size: 56, color: AppColors.info),
                          const SizedBox(height: 12),
                          Text(
                            'SmartSpend Predictive Forecast',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Based on your actual spending behavior this month, our AI engine has projected your month-end statistics.',
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Forecast Details Grid
                  Row(
                    children: [
                      // Average daily
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Avg Daily Spend', style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 8),
                                Text(
                                  '$currencySymbol${pred.averageDailySpending.toStringAsFixed(2)}',
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Est days left
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Forecast Period', style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 8),
                                Text(
                                  '${pred.estimatedRemainingDays} Days left',
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      // Remaining balance
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Remaining Funds', style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 8),
                                Text(
                                  '$currencySymbol${pred.remainingBalance.toStringAsFixed(2)}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold, 
                                    fontSize: 18,
                                    color: pred.remainingBalance < 0 ? AppColors.danger : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Expected EOM Balance
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Projected EOM Bal', style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 8),
                                Text(
                                  '$currencySymbol${pred.expectedMonthEndBalance.toStringAsFixed(2)}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold, 
                                    fontSize: 18,
                                    color: pred.expectedMonthEndBalance < 0 ? AppColors.danger : AppColors.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Risk Level Card
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: riskColor.withOpacity(0.4), width: 1.5),
                    ),
                    color: riskColor.withOpacity(0.05),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'BUDGET RISK LEVEL',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: riskColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  pred.budgetRiskLevel.toUpperCase(),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            advice,
                            style: const TextStyle(fontWeight: FontWeight.w500, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Confidence Score Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          // Radial progress representation
                          SizedBox(
                            width: 60,
                            height: 60,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CircularProgressIndicator(
                                  value: pred.predictionConfidence,
                                  strokeWidth: 6,
                                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                                  backgroundColor: theme.brightness == Brightness.dark 
                                      ? AppColors.darkBorder 
                                      : AppColors.lightBorder,
                                  strokeCap: StrokeCap.round,
                                ),
                                Text(
                                  '${(pred.predictionConfidence * 100).toStringAsFixed(0)}%',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Prediction Confidence',
                                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Calculated using historical spending consistency and remaining days in the cycle.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
