// lib/services/locale_service.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_translations.dart';

class LocaleOption {
  final Locale locale;
  final String name;
  final String flag;

  const LocaleOption({
    required this.locale,
    required this.name,
    required this.flag,
  });
}

class LocaleService extends ChangeNotifier {
  static const String _localeKey = 'app_locale';

  static const List<LocaleOption> supportedLocales = [
    LocaleOption(locale: Locale('fr'), name: 'Français', flag: '🇫🇷'),
    LocaleOption(locale: Locale('en'), name: 'English', flag: '🇬🇧'),
  ];

  Locale _locale = const Locale('fr');

  Locale get locale => _locale;

  LocaleOption get currentLocaleOption => supportedLocales.firstWhere(
        (l) => l.locale.languageCode == _locale.languageCode,
    orElse: () => supportedLocales.first,
  );

  // ✅ Méthode publique pour charger la locale
  Future<void> loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString(_localeKey) ?? 'fr';
    _locale = Locale(languageCode);
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale.languageCode == locale.languageCode) return;
    _locale = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, locale.languageCode);
    notifyListeners();
  }
}

// Extension pour les traductions
extension LocaleContext on BuildContext {
  String tr(String key, [Map<String, String>? params]) {
    final locale = watch<LocaleService>().locale;
    String translation = AppTranslations.translate(key, locale.languageCode);

    if (params != null) {
      params.forEach((paramKey, value) {
        translation = translation.replaceAll('@$paramKey', value);
      });
    }

    return translation;
  }
}