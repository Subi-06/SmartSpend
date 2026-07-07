import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/app_providers.dart';
import 'providers/router_provider.dart';
import 'providers/theme_provider.dart';
import 'themes/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase using generated options
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Suppress or log in case it fails in some test environments
    debugPrint('Firebase initialization failed: $e');
  }
  
  // Initialize SharedPreferences beforehand
  final sharedPrefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      ],
      child: const SmartSpendApp(),
    ),
  );
}

class SmartSpendApp extends ConsumerWidget {
  const SmartSpendApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeProvider);

    // Setup local push listener (alerts user via SnackBars on notifications)
    ref.listen(notificationServiceProvider, (previous, next) {
      next.onNotificationReceived.listen((payload) {
        // Find the root navigation context and display global SnackBar
        final context = router.routerDelegate.navigatorKey.currentContext;
        if (context != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.notifications_active_rounded, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(payload.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        Text(payload.body, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: themeMode == ThemeMode.dark 
                  ? const Color(0xFF1E293B) // Dark greyish
                  : Colors.indigo,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      });
    });

    return MaterialApp.router(
      title: 'SmartSpend AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
