import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionDialog extends StatelessWidget {
  const PermissionDialog({Key? key}) : super(key: key);

  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const PermissionDialog(),
    );
    return result ?? false;
  }

  Future<void> _handlePermissionRequest(BuildContext context, bool allowed) async {
    if (allowed) {
      if (!kIsWeb) {
        // Request actual native SMS permission on mobile devices
        final status = await Permission.sms.request();
        if (context.mounted) {
          Navigator.of(context).pop(status.isGranted);
        }
      } else {
        // Mock permission granted on web platforms
        Navigator.of(context).pop(true);
      }
    } else {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28.0),
      ),
      elevation: 24,
      backgroundColor: theme.brightness == Brightness.dark
          ? const Color(0xFF1E2125)
          : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // App Brand Circle Logo
            Center(
              child: Container(
                height: 72,
                width: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/logo/app_logo.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              'Allow SmartSpend AI to send and view SMS messages?',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                height: 1.3,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),

            // Description
            Text(
              'This permission allows the assistant to automatically parse banking transaction alerts (credit cards, debits) to track expenses in real time. We do not upload your personal messages.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                color: theme.colorScheme.onSurface.withOpacity(0.65),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),

            // Divider
            Divider(height: 1, color: theme.colorScheme.onSurface.withOpacity(0.08)),
            const SizedBox(height: 16),

            // Dialog Actions
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Allow button
                ElevatedButton(
                  onPressed: () => _handlePermissionRequest(context, true),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.brightness == Brightness.dark 
                        ? Colors.black 
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  child: const Text(
                    'Allow',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 10),

                // Don't Allow button
                OutlinedButton(
                  onPressed: () => _handlePermissionRequest(context, false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: BorderSide(
                      color: theme.colorScheme.onSurface.withOpacity(0.12),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  child: Text(
                    "Don't allow",
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
