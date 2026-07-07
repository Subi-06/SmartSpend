import 'package:uuid/uuid.dart';

class SavingsGoalModel {
  final String id;
  final String name;
  final double targetAmount;
  final DateTime targetDate;
  final double currentProgress;

  SavingsGoalModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.targetDate,
    required this.currentProgress,
  });

  SavingsGoalModel copyWith({
    String? id,
    String? name,
    double? targetAmount,
    DateTime? targetDate,
    double? currentProgress,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      targetDate: targetDate ?? this.targetDate,
      currentProgress: currentProgress ?? this.currentProgress,
    );
  }

  double get percentComplete {
    if (targetAmount <= 0) return 0.0;
    final pct = currentProgress / targetAmount;
    return pct > 1.0 ? 1.0 : pct;
  }

  int get daysRemaining {
    final diff = targetDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'targetAmount': targetAmount,
      'targetDate': targetDate.toIso8601String(),
      'currentProgress': currentProgress,
    };
  }

  factory SavingsGoalModel.fromJson(Map<String, dynamic> json) {
    return SavingsGoalModel(
      id: json['id'] ?? const Uuid().v4(),
      name: json['name'] ?? '',
      targetAmount: (json['targetAmount'] as num? ?? 0.0).toDouble(),
      targetDate: json['targetDate'] != null ? DateTime.parse(json['targetDate']) : DateTime.now(),
      currentProgress: (json['currentProgress'] as num? ?? 0.0).toDouble(),
    );
  }
}
