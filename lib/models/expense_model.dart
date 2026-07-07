import 'package:uuid/uuid.dart';

class ExpenseModel {
  final String id;
  final String merchantName;
  final double amount;
  final String category;
  final DateTime date;
  final String notes;
  final String paymentMethod; // 'Manual' or 'SMS Auto'
  final DateTime timestamp;

  ExpenseModel({
    required this.id,
    required this.merchantName,
    required this.amount,
    required this.category,
    required this.date,
    required this.notes,
    required this.paymentMethod,
    required this.timestamp,
  });

  ExpenseModel copyWith({
    String? id,
    String? merchantName,
    double? amount,
    String? category,
    DateTime? date,
    String? notes,
    String? paymentMethod,
    DateTime? timestamp,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      merchantName: merchantName ?? this.merchantName,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'merchantName': merchantName,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'notes': notes,
      'paymentMethod': paymentMethod,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] ?? const Uuid().v4(),
      merchantName: json['merchantName'] ?? '',
      amount: (json['amount'] as num? ?? 0.0).toDouble(),
      category: json['category'] ?? 'Others',
      date: json['date'] != null ? DateTime.parse(json['date']) : DateTime.now(),
      notes: json['notes'] ?? '',
      paymentMethod: json['paymentMethod'] ?? 'Manual',
      timestamp: json['timestamp'] != null ? DateTime.parse(json['timestamp']) : DateTime.now(),
    );
  }
}
