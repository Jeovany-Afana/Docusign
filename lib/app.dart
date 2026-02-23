// app.dart
// Configuration globale de l'application
// Définit le thème et la navigation principale

import 'package:flutter/material.dart';
import 'config/app_theme.dart';
import 'screens/home_screen.dart';

class SignEasyApp extends StatelessWidget {
  const SignEasyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TuchSign',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(AppThemeColor.blue),  // Appel de la méthode avec un paramètre
      darkTheme: AppTheme.darkTheme(AppThemeColor.blue),  // Optionnel : ajouter le thème sombre
      themeMode: ThemeMode.system,  // Optionnel : suivre les préférences système
      home: const HomeScreen(),
    );
  }
}