import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

enum AppThemePreference {
  system,
  light,
  dark;

  String get storageValue => name;

  String get label {
    switch (this) {
      case AppThemePreference.system:
        return 'System';
      case AppThemePreference.light:
        return 'Light';
      case AppThemePreference.dark:
        return 'Dark';
    }
  }

  ThemeMode get themeMode {
    switch (this) {
      case AppThemePreference.system:
        return ThemeMode.system;
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
    }
  }

  static AppThemePreference fromStorage(String? value) {
    switch (value) {
      case 'light':
        return AppThemePreference.light;
      case 'dark':
        return AppThemePreference.dark;
      case 'system':
      default:
        return AppThemePreference.system;
    }
  }
}

class ThemeModeNotifier extends StateNotifier<AppThemePreference> {
  ThemeModeNotifier({AppThemePreference initial = AppThemePreference.system})
      : super(initial) {
    _load();
  }

  /// Cached initial preference loaded before `runApp` to prevent first-frame flicker.
  static AppThemePreference initialPreference = AppThemePreference.system;

  static Future<AppThemePreference> loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(AppConstants.prefThemeMode);
      final parsed = AppThemePreference.fromStorage(saved);
      initialPreference = parsed;
      return parsed;
    } catch (_) {
      return AppThemePreference.system;
    }
  }

  Future<void> _load() async {
    final loaded = await loadFromPrefs();
    if (mounted && loaded != state) {
      state = loaded;
    }
  }

  Future<void> setPreference(AppThemePreference preference) async {
    state = preference;
    initialPreference = preference;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.prefThemeMode, preference.storageValue);
      await prefs.setBool(
        AppConstants.prefIsDarkMode,
        preference == AppThemePreference.dark,
      );
    } catch (_) {}
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, AppThemePreference>((ref) {
  return ThemeModeNotifier(initial: ThemeModeNotifier.initialPreference);
});
