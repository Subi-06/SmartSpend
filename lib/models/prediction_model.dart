class PredictionModel {
  final double averageDailySpending;
  final double remainingBalance;
  final int estimatedRemainingDays;
  final double expectedMonthEndBalance;
  final String budgetRiskLevel; // 'Low', 'Medium', 'High', 'Critical'
  final double predictionConfidence; // e.g. 0.85 (85%)

  PredictionModel({
    required this.averageDailySpending,
    required this.remainingBalance,
    required this.estimatedRemainingDays,
    required this.expectedMonthEndBalance,
    required this.budgetRiskLevel,
    required this.predictionConfidence,
  });

  Map<String, dynamic> toJson() {
    return {
      'averageDailySpending': averageDailySpending,
      'remainingBalance': remainingBalance,
      'estimatedRemainingDays': estimatedRemainingDays,
      'expectedMonthEndBalance': expectedMonthEndBalance,
      'budgetRiskLevel': budgetRiskLevel,
      'predictionConfidence': predictionConfidence,
    };
  }

  factory PredictionModel.fromJson(Map<String, dynamic> json) {
    return PredictionModel(
      averageDailySpending: (json['averageDailySpending'] as num? ?? 0.0).toDouble(),
      remainingBalance: (json['remainingBalance'] as num? ?? 0.0).toDouble(),
      estimatedRemainingDays: (json['estimatedRemainingDays'] as num? ?? 0).toInt(),
      expectedMonthEndBalance: (json['expectedMonthEndBalance'] as num? ?? 0.0).toDouble(),
      budgetRiskLevel: json['budgetRiskLevel'] ?? 'Low',
      predictionConfidence: (json['predictionConfidence'] as num? ?? 0.0).toDouble(),
    );
  }
}
