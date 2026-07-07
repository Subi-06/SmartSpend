import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartspend_ai/main.dart';
import 'package:smartspend_ai/providers/app_providers.dart';

void main() {
  testWidgets('App smoke test - verifies login screen loads', (WidgetTester tester) async {
    // Mock SharedPreferences values
    SharedPreferences.setMockInitialValues({});
    final sharedPrefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          useMockModeProvider.overrideWith((ref) => true),
        ],
        child: const SmartSpendApp(),
      ),
    );

    // Let any initial navigation transitions and futures settle
    await tester.pumpAndSettle();

    // Verify that the login screen title or brand exists
    expect(find.text('SmartSpend AI'), findsAtLeast(1));
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
