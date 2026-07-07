import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/sms_parser_service.dart';
import '../services/notification_service.dart';
import '../providers/expense_provider.dart';
import '../providers/app_providers.dart';
import '../constants/app_colors.dart';

class SmsSimulatorDialog extends ConsumerStatefulWidget {
  const SmsSimulatorDialog({Key? key}) : super(key: key);

  @override
  ConsumerState<SmsSimulatorDialog> createState() => _SmsSimulatorDialogState();
}

class _SmsSimulatorDialogState extends ConsumerState<SmsSimulatorDialog> {
  final _smsController = TextEditingController();

  final List<String> _presets = [
    'Your A/C ending in 4529 has been debited for INR 450.00 at Starbucks on 05-07-26.',
    'Spent USD 24.50 on Uber ride, debited from your card.',
    'ALERT: Txn of \$85.50 at Walmart was successful. Remaining bal: \$1,200.00',
    'Paid Rs.1200.00 to Netflix for monthly billing plan.',
  ];

  @override
  void dispose() {
    _smsController.dispose();
    super.dispose();
  }

  void _parseSms() {
    final body = _smsController.text.trim();
    if (body.isEmpty) return;

    final parser = ref.read(smsParserServiceProvider);
    final notification = ref.read(notificationServiceProvider);
    
    final parsedExpense = parser.parseSms(body);
    if (parsedExpense != null) {
      ref.read(expenseProvider.notifier).addExpense(parsedExpense);
      
      // Send alert
      notification.triggerNotification(
        title: '📱 SMS Auto-Tracked',
        body: 'Added \$${parsedExpense.amount.toStringAsFixed(2)} spent at "${parsedExpense.merchantName}" (${parsedExpense.category})',
        type: NotificationType.fcm,
      );

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('SMS Parsed! Added \$${parsedExpense.amount.toStringAsFixed(2)} spent at ${parsedExpense.merchantName}'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not detect a debit transaction. Check amount and debit keywords!'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('SMS Parsing Simulator'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Simulate receiving a bank debit transaction SMS alert to test the automatic tracking engine.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _smsController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Paste bank transaction SMS message here...',
                contentPadding: EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Or tap a template to copy:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ..._presets.map((preset) => InkWell(
                  onTap: () {
                    setState(() {
                      _smsController.text = preset;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.inputDecorationTheme.fillColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      preset,
                      style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                    ),
                  ),
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        ElevatedButton(
          onPressed: _parseSms,
          child: const Text('Simulate Receipt'),
        ),
      ],
    );
  }
}
