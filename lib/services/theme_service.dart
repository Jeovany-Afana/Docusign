// lib/services/theme_service.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_constants.dart';

class ThemeService extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  Color _primaryColor = const Color(0xFF2563EB);

  ThemeMode get themeMode => _themeMode;
  Color get primaryColor => _primaryColor;

  // Getter pour savoir si le thème sombre est actif (sans contexte)
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  // Couleurs disponibles pour la personnalisation
  static const List<Color> availableColors = [
    Color(0xFF2563EB), // Blue
    Color(0xFF7C3AED), // Purple
    Color(0xFF059669), // Green
    Color(0xFFDC2626), // Red
    Color(0xFFF59E0B), // Amber
    Color(0xFFEC4899), // Pink
    Color(0xFF0EA5E9), // Sky
    Color(0xFF8B5CF6), // Violet
  ];

  /// Charge les préférences du thème depuis le stockage
  /// À appeler au démarrage de l'app avant runApp()
  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();

    // Charger le mode du thème
    final themeIndex = prefs.getInt(AppConstants.prefThemeMode);
    if (themeIndex != null && themeIndex < ThemeMode.values.length) {
      _themeMode = ThemeMode.values[themeIndex];
    }

    // Charger la couleur principale
    final colorValue = prefs.getInt(AppConstants.prefThemeColor);
    if (colorValue != null) {
      _primaryColor = Color(colorValue);
    }

    notifyListeners();
  }

  /// Change le mode du thème (system, light, dark)
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;

    _themeMode = mode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.prefThemeMode, mode.index);
  }

  /// Toggle rapide entre clair et sombre
  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }

  /// Change la couleur principale de l'app
  Future<void> setPrimaryColor(Color color) async {
    if (_primaryColor == color) return;

    _primaryColor = color;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.prefThemeColor, color.value);
  }

  /// Vérifie si le thème actuel est sombre (avec contexte pour détecter le système)
  bool isDark(BuildContext context) {
    if (_themeMode == ThemeMode.system) {
      return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  /// Retourne le nom du mode actuel pour l'affichage
  String get themeModeName {
    switch (_themeMode) {
      case ThemeMode.system:
        return 'Système';
      case ThemeMode.light:
        return 'Clair';
      case ThemeMode.dark:
        return 'Sombre';
    }
  }

  /// Retourne l'icône correspondant au mode actuel
  IconData get themeModeIcon {
    switch (_themeMode) {
      case ThemeMode.system:
        return Icons.brightness_auto;
      case ThemeMode.light:
        return Icons.light_mode;
      case ThemeMode.dark:
        return Icons.dark_mode;
    }
  }
}