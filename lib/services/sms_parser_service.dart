import 'dart:developer' as dev;
import '../constants/app_constants.dart';
import '../models/expense_model.dart';
import 'package:uuid/uuid.dart';

class SmsParserService {
  /// Regular expressions to match common transaction SMS patterns.
  /// Matches amounts (e.g., "Rs. 450", "INR 1,200.50", "debited $50.00")
  final RegExp _amountRegex = RegExp(
    r'(?:INR|Rs\.?|USD|\$)\s*(\d+(?:,\d{3})*(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  /// Matches merchant info (e.g., "at Amazon", "on Uber", "to Netflix")
  final RegExp _merchantRegex = RegExp(
    r'(?:at|on|to|vpa|info)\s+([a-zA-Z0-9\s\.\-_]+?)(?=\s+for|\s+on|\s+at|\s+via|\s+balance|\s+date|\s+ref|\.|\b)',
    caseSensitive: false,
  );

  /// Matches debit keywords to ignore credit/deposit alerts
  final RegExp _debitKeywords = RegExp(
    r'(spent|debited|paid|withdrawn|charged|txn|transacted)',
    caseSensitive: false,
  );

  /// Main SMS parser method. Returns a parsed [ExpenseModel] if a transaction is detected, otherwise null.
  ExpenseModel? parseSms(String body) {
    final String cleanBody = body.trim();
    dev.log('Parsing SMS: $cleanBody');

    // Check if it's a debit/spending notification
    if (!_debitKeywords.hasMatch(cleanBody)) {
      dev.log('SMS is not a debit alert.');
      return null;
    }

    // Extract amount
    final amountMatch = _amountRegex.firstMatch(cleanBody);
    if (amountMatch == null) {
      dev.log('No transaction amount found in SMS.');
      return null;
    }
    
    final String amountStr = amountMatch.group(1)!.replaceAll(',', '');
    final double amount = double.tryParse(amountStr) ?? 0.0;
    if (amount <= 0) return null;

    // Extract merchant
    String merchant = 'Unknown Merchant';
    final merchantMatch = _merchantRegex.firstMatch(cleanBody);
    if (merchantMatch != null) {
      merchant = merchantMatch.group(1)!.trim();
      // Clean up common SMS words from merchant name
      merchant = _cleanMerchantName(merchant);
    }

    // Determine category based on merchant name
    final String category = _inferCategory(merchant);

    return ExpenseModel(
      id: const Uuid().v4(),
      merchantName: merchant,
      amount: amount,
      category: category,
      date: DateTime.now(),
      notes: 'Auto-parsed from SMS alert: "$body"',
      paymentMethod: 'SMS Auto',
      timestamp: DateTime.now(),
    );
  }

  String _cleanMerchantName(String rawName) {
    // List of words to strip out if they get caught in the merchant match
    final stopWords = [
      'VPA', 'VPA*', 'UPI', 'A/C', 'AC', 'CARD', 'REF', 'TXN', 'using', 'via', 'from',
      'your', 'bank', 'limit', 'avail', 'avail.', 'bal', 'balance', 'no', 'code'
    ];
    
    List<String> words = rawName.split(' ');
    words.removeWhere((word) => stopWords.contains(word.toUpperCase()) || word.startsWith(RegExp(r'\d')));
    
    final cleaned = words.join(' ').trim();
    return cleaned.isNotEmpty ? _capitalize(cleaned) : 'Merchant';
  }

  String _capitalize(String s) => s[0].toUpperCase() + s.substring(1);

  String _inferCategory(String merchant) {
    final m = merchant.toLowerCase();
    
    if (m.contains('amazon') || m.contains('walmart') || m.contains('target') || m.contains('flipkart') || m.contains('ebay')) {
      return AppConstants.catShopping;
    }
    if (m.contains('mcdonald') || m.contains('starbucks') || m.contains('food') || m.contains('restaurant') || m.contains('swiggy') || m.contains('zomato') || m.contains('pizza')) {
      return AppConstants.catFood;
    }
    if (m.contains('uber') || m.contains('lyft') || m.contains('taxi') || m.contains('railway') || m.contains('flight') || m.contains('metro') || m.contains('fuel') || m.contains('gas')) {
      return AppConstants.catTravel;
    }
    if (m.contains('netflix') || m.contains('spotify') || m.contains('disney') || m.contains('steam') || m.contains('cinema') || m.contains('theater') || m.contains('game')) {
      return AppConstants.catEntertainment;
    }
    if (m.contains('electric') || m.contains('power') || m.contains('water') || m.contains('telecom') || m.contains('phone') || m.contains('internet') || m.contains('wifi') || m.contains('recharge')) {
      return AppConstants.catBills;
    }
    if (m.contains('hospital') || m.contains('clinic') || m.contains('pharmacy') || m.contains('doctor') || m.contains('medical') || m.contains('dentist')) {
      return AppConstants.catHealthcare;
    }
    if (m.contains('school') || m.contains('college') || m.contains('university') || m.contains('course') || m.contains('udemy') || m.contains('book')) {
      return AppConstants.catEducation;
    }
    if (m.contains('grocery') || m.contains('supermarket') || m.contains('mart') || m.contains('whole foods') || m.contains('costco')) {
      return AppConstants.catGroceries;
    }
    
    return AppConstants.catOthers;
  }
}
