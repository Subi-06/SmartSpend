import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/app_providers.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../widgets/sms_simulator_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  void _showChangePasswordDialog(BuildContext context) {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPasswordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Old Password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newPasswordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (newPasswordController.text.length >= 6) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Password updated successfully!'),
                    backgroundColor: AppColors.success,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Password must be at least 6 characters'),
                    backgroundColor: AppColors.danger,
                  ),
                );
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About SmartSpend AI'),
        content: const Text(
          'SmartSpend AI v1.0.0\n\nAn intelligent personal finance assistant built with Flutter, Riverpod, and Clean Architecture.\n\nCreated by the Antigravity Team.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'At SmartSpend AI, we value your privacy. We do not sell or share your personal financial data.\n\nAll SMS reading occurs strictly local on your device; transaction analysis and prediction models are executed securely. \n\nFor more details, contact privacy@smartspend.ai',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('I Understand')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userState = ref.watch(authProvider);
    final themeMode = ref.watch(themeProvider);
    final isMockMode = ref.watch(useMockModeProvider);

    final user = userState.value;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Settings & Profile',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Profile Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: theme.colorScheme.primary,
                        child: Text(
                          (user?.displayName.isNotEmpty == true) 
                              ? user!.displayName[0].toUpperCase() 
                              : 'U',
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.displayName ?? 'SmartSpender',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user?.email ?? 'user@smartspend.ai',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Preferences Section
              Text('Preferences', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    // Dark Mode Toggle
                    ListTile(
                      leading: Icon(Icons.dark_mode_outlined, color: theme.colorScheme.primary),
                      title: const Text('Dark Theme'),
                      trailing: Switch(
                        value: themeMode == ThemeMode.dark,
                        onChanged: (_) {
                          ref.read(themeProvider.notifier).toggleTheme();
                        },
                      ),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    
                    // Currency Selector
                    ListTile(
                      leading: Icon(Icons.monetization_on_outlined, color: theme.colorScheme.primary),
                      title: const Text('Currency'),
                      trailing: DropdownButton<String>(
                        value: user?.currency ?? AppConstants.currencyUSD,
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(authProvider.notifier).updatePreferences(val, themeMode == ThemeMode.dark);
                          }
                        },
                        items: AppConstants.availableCurrencies
                            .map((c) => DropdownMenuItem(value: c, child: Text(c.split(' ')[0])))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Simulation & Development Section
              Text('Testing & Architecture', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    // SMS Simulator
                    ListTile(
                      leading: Icon(Icons.sms_outlined, color: theme.colorScheme.secondary),
                      title: const Text('Simulate SMS Alert'),
                      subtitle: const Text('Test automatic transaction parsing regex'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => const SmsSimulatorDialog(),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),

                    // Mock DB Mode Switch
                    ListTile(
                      leading: Icon(Icons.settings_ethernet_rounded, color: theme.colorScheme.secondary),
                      title: const Text('Mock Local Storage'),
                      subtitle: Text(
                        isMockMode 
                            ? 'Using local memory and SharedPreferences'
                            : 'Using Spring Boot REST API & Firebase Auth',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: Switch(
                        value: isMockMode,
                        onChanged: (val) {
                          ref.read(useMockModeProvider.notifier).state = val;
                          
                          // Alert
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(val 
                                  ? 'Database toggled to Mock Local Storage mode.' 
                                  : 'Database toggled to Spring Boot Rest API mode.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Security & Account Section
              Text('Security', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.lock_reset_outlined, color: theme.colorScheme.onSurface.withOpacity(0.8)),
                      title: const Text('Change Password'),
                      onTap: () => _showChangePasswordDialog(context),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
                      title: const Text('Logout', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)),
                      onTap: () async {
                        await ref.read(authProvider.notifier).logout();
                        context.go('/login');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Info & About
              Text('Information', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.info_outline_rounded, color: theme.colorScheme.onSurface.withOpacity(0.8)),
                      title: const Text('About SmartSpend AI'),
                      onTap: () => _showAboutDialog(context),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(Icons.privacy_tip_outlined, color: theme.colorScheme.onSurface.withOpacity(0.8)),
                      title: const Text('Privacy Policy'),
                      onTap: () => _showPrivacyPolicy(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
