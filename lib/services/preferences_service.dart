// lib/services/preferences_service.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../l10n/app_localizations.dart';

class PreferencesService extends ChangeNotifier {
  SharedPreferences? _prefs;

  ThemeMode _themeMode = ThemeMode.system;
  AppThemeColor _themeColor = AppThemeColor.blue;
  AppLanguage _language = AppLanguage.french;
  bool _onboardingDone = false;

  ThemeMode get themeMode => _themeMode;
  AppThemeColor get themeColor => _themeColor;
  AppLanguage get language => _language;
  bool get onboardingDone => _onboardingDone;

  Locale get locale => Locale(_language.code);

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _loadPreferences();
  }

  void _loadPreferences() {
    // Theme mode
    final themeModeIndex = _prefs?.getInt(AppConstants.prefThemeMode) ?? 0;
    _themeMode = ThemeMode.values[themeModeIndex.clamp(0, 2)];

    // Theme color
    final themeColorIndex = _prefs?.getInt(AppConstants.prefThemeColor) ?? 0;
    _themeColor = AppThemeColor.values[themeColorIndex.clamp(0, AppThemeColor.values.length - 1)];

    // Language
    final langCode = _prefs?.getString(AppConstants.prefLanguage) ?? 'fr';
    _language = AppLanguage.fromCode(langCode);

    // Onboarding
    _onboardingDone = _prefs?.getBool(AppConstants.prefOnboardingDone) ?? false;

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs?.setInt(AppConstants.prefThemeMode, mode.index);
    notifyListeners();
  }

  Future<void> setThemeColor(AppThemeColor color) async {
    _themeColor = color;
    await _prefs?.setInt(AppConstants.prefThemeColor, color.index);
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage language) async {
    _language = language;
    await _prefs?.setString(AppConstants.prefLanguage, language.code);
    notifyListeners();
  }

  Future<void> setOnboardingDone() async {
    _onboardingDone = true;
    await _prefs?.setBool(AppConstants.prefOnboardingDone, true);
    notifyListeners();
  }

  Future<void> resetOnboarding() async {
    _onboardingDone = false;
    await _prefs?.setBool(AppConstants.prefOnboardingDone, false);
    notifyListeners();
  }
}