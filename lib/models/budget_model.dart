class BudgetModel {
  final double monthlySalary;
  final Map<String, double> categoryLimits;
  final Map<String, double> merchantLimits;

  BudgetModel({
    required this.monthlySalary,
    required this.categoryLimits,
    this.merchantLimits = const {},
  });

  BudgetModel copyWith({
    double? monthlySalary,
    Map<String, double>? categoryLimits,
    Map<String, double>? merchantLimits,
  }) {
    return BudgetModel(
      monthlySalary: monthlySalary ?? this.monthlySalary,
      categoryLimits: categoryLimits ?? this.categoryLimits,
      merchantLimits: merchantLimits ?? this.merchantLimits,
    );
  }

  double get totalBudgeted {
    // Total budgeted is the sum of category limits
    return categoryLimits.values.fold(0.0, (sum, limit) => sum + limit);
  }

  Map<String, dynamic> toJson() {
    return {
      'monthlySalary': monthlySalary,
      'categoryLimits': categoryLimits,
      'merchantLimits': merchantLimits,
    };
  }

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    final rawLimits = json['categoryLimits'] as Map<String, dynamic>? ?? {};
    final limits = rawLimits.map((key, value) => MapEntry(key, (value as num).toDouble()));

    final rawMerchantLimits = json['merchantLimits'] as Map<String, dynamic>? ?? {};
    final mLimits = rawMerchantLimits.map((key, value) => MapEntry(key, (value as num).toDouble()));

    return BudgetModel(
      monthlySalary: (json['monthlySalary'] as num? ?? 0.0).toDouble(),
      categoryLimits: limits,
      merchantLimits: mLimits,
    );
  }

  factory BudgetModel.empty() {
    return BudgetModel(
      monthlySalary: 0.0,
      categoryLimits: {},
      merchantLimits: {},
    );
  }
}
