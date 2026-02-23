// lib/config/app_constants.dart
import 'package:flutter/material.dart';

class AppConstants {
  // ========== APP INFO ==========
  static const String appName = 'TuchSign';
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';

  // ========== SUPPORT & LIENS ==========
  static const String supportEmail = 'support@signeasy.app';
  static const String privacyPolicyUrl = 'https://signeasy.app/privacy';
  static const String termsUrl = 'https://signeasy.app/terms';
  static const String appStoreUrl = 'https://apps.apple.com/app/signeasy/id123456789';
  static const String playStoreUrl = 'https://play.google.com/store/apps/details?id=com.signeasy.app';

  // ========== BASE DE DONNÉES ==========
  static const String databaseName = 'signeasy.db';
  static const int databaseVersion = 3;

  // Tables
  static const String signaturesTable = 'signatures';
  static const String historyTable = 'history';
  static const String settingsTable = 'settings';

  // ========== STOCKAGE ==========
  static const String signaturesFolder = 'signatures';
  static const String documentsFolder = 'documents';
  static const String exportFolder = 'exports';
  static const String tempFolder = 'temp';

  // ========== TEXTES LÉGAUX ==========
  static const String legalMention =
      'Ce document a été signé électroniquement conformément au règlement eIDAS.';
  static const String legalMentionKey = 'legal_mention';

  // ========== SIGNATURE - ÉPAISSEURS ==========
  static const List<double> strokeWidths = [2.0, 4.0, 6.0, 8.0, 10.0];
  static const double defaultStrokeWidth = 4.0;
  static const double minStrokeWidth = 1.0;
  static const double maxStrokeWidth = 15.0;

  // ========== SIGNATURE - COULEURS ==========
  static const List<int> signatureColors = [
    0xFF000000, // Noir
    0xFF1E3A8A, // Bleu foncé
    0xFF1E40AF, // Bleu
    0xFF7C3AED, // Violet
    0xFF059669, // Vert
    0xFFDC2626, // Rouge
    0xFF9333EA, // Purple
    0xFFDB2777, // Pink
  ];
  static const int defaultSignatureColor = 0xFF000000;

  // ========== ANIMATIONS ==========
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration animationDurationFast = Duration(milliseconds: 150);
  static const Duration animationDurationSlow = Duration(milliseconds: 500);
  static const Duration splashDuration = Duration(milliseconds: 2000);

  // ========== PRÉFÉRENCES ==========
  static const String prefThemeMode = 'theme_mode';
  static const String prefThemeColor = 'theme_color';
  static const String prefLanguage = 'language';
  static const String prefLocale = 'app_locale';
  static const String prefOnboardingDone = 'onboarding_done';
  static const String prefHapticEnabled = 'haptic_enabled';
  static const String prefAutoSave = 'auto_save';

  // ========== LIMITES ==========
  static const int maxSignatures = 50;
  static const int maxHistoryItems = 100;
  static const int maxRecentDocuments = 10;
  static const int maxFileNameLength = 50;
  static const int maxFileSizeMB = 50;

  // ========== FORMATS SUPPORTÉS ==========
  static const List<String> supportedImageFormats = ['jpg', 'jpeg', 'png', 'webp'];
  static const List<String> supportedDocumentFormats = ['pdf'];

  // ========== QUALITÉ EXPORT ==========
  static const int exportImageQuality = 95;
  static const int thumbnailQuality = 70;
  static const double thumbnailMaxWidth = 200;
  static const double thumbnailMaxHeight = 200;

  // ========== UI ==========
  static const double borderRadiusSmall = 8.0;
  static const double borderRadiusMedium = 12.0;
  static const double borderRadiusLarge = 16.0;
  static const double borderRadiusXLarge = 24.0;

  static const EdgeInsets paddingSmall = EdgeInsets.all(8);
  static const EdgeInsets paddingMedium = EdgeInsets.all(16);
  static const EdgeInsets paddingLarge = EdgeInsets.all(24);
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 20);
}