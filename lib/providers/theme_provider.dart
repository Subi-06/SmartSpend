import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_providers.dart';
import '../constants/app_constants.dart';

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  final storage = ref.watch(localStorageProvider);
  return ThemeNotifier(storage);
});

class ThemeNotifier extends StateNotifier<ThemeMode> {
  final _storage;

  ThemeNotifier(this._storage) : super(ThemeMode.dark) {
    _loadTheme();
  }

  void _loadTheme() {
    final themeStr = _storage.getString(AppConstants.keyThemeMode);
    if (themeStr == 'light') {
      state = ThemeMode.light;
    } else if (themeStr == 'dark') {
      state = ThemeMode.dark;
    } else {
      state = ThemeMode.dark; // Default is dark theme for premium fintech look
    }
  }

  Future<void> toggleTheme() async {
    if (state == ThemeMode.dark) {
      state = ThemeMode.light;
      await _storage.setString(AppConstants.keyThemeMode, 'light');
    } else {
      state = ThemeMode.dark;
      await _storage.setString(AppConstants.keyThemeMode, 'dark');
    }
  }
}
