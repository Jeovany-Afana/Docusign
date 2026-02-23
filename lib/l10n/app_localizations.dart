// lib/l10n/app_localizations.dart
import 'package:flutter/material.dart';

enum AppLanguage {
  french('fr', 'Français', '🇫🇷'),
  english('en', 'English', '🇬🇧');

  final String code;
  final String name;
  final String flag;
  const AppLanguage(this.code, this.name, this.flag);

  static AppLanguage fromCode(String code) {
    return AppLanguage.values.firstWhere(
          (l) => l.code == code,
      orElse: () => AppLanguage.french,
    );
  }
}

class AppLocalizations {
  final AppLanguage language;

  AppLocalizations(this.language);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(AppLanguage.french);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
  _AppLocalizationsDelegate();

  // ===== TRADUCTIONS =====

  String get appName => _t('TuchSign', 'TuchSign');
  String get appTagline => _t(
    'Signez vos documents en toute simplicité',
    'Sign your documents with ease',
  );

  // Navigation & Actions
  String get home => _t('Accueil', 'Home');
  String get back => _t('Retour', 'Back');
  String get cancel => _t('Annuler', 'Cancel');
  String get confirm => _t('Confirmer', 'Confirm');
  String get save => _t('Enregistrer', 'Save');
  String get delete => _t('Supprimer', 'Delete');
  String get rename => _t('Renommer', 'Rename');
  String get share => _t('Partager', 'Share');
  String get done => _t('Terminé', 'Done');
  String get next => _t('Suivant', 'Next');
  String get skip => _t('Passer', 'Skip');
  String get getStarted => _t('Commencer', 'Get Started');
  String get info => _t('Infos', 'Info');

  // Home Screen
  String get signDocument => _t('Signer un document', 'Sign a document');
  String get signDocumentDesc => _t(
    'Importer et signer un PDF ou une image',
    'Import and sign a PDF or image',
  );
  String get mySignatures => _t('Mes signatures', 'My signatures');
  String get mySignaturesDesc => _t(
    'Gérer mes signatures sauvegardées',
    'Manage my saved signatures',
  );
  String get history => _t('Historique', 'History');
  String get historyDesc => _t(
    'Documents signés récemment',
    'Recently signed documents',
  );
  String get settings => _t('Paramètres', 'Settings');
  String get offlineSecure => _t(
    '100% hors ligne • Aucun compte requis',
    '100% offline • No account required',
  );

  // Import Screen
  String get importDocument => _t('Importer un document', 'Import a document');
  String get selectDocument => _t('Sélectionnez un document', 'Select a document');
  String get acceptedFormats => _t(
    'Formats acceptés : PDF, JPG, PNG',
    'Accepted formats: PDF, JPG, PNG',
  );
  String get importPdf => _t('Importer un PDF', 'Import a PDF');
  String get importImage => _t('Importer une image', 'Import an image');
  String get changeDocument => _t('Changer', 'Change');
  String get signThisDocument => _t('Signer ce document', 'Sign this document');

  // Signature Screen
  String get newSignature => _t('Nouvelle signature', 'New signature');
  String get drawSignatureHint => _t(
    'Dessinez votre signature dans la zone ci-dessous',
    'Draw your signature in the area below',
  );
  String get strokeWidth => _t('Épaisseur', 'Thickness');
  String get strokeColor => _t('Couleur', 'Color');
  String get undo => _t('Annuler', 'Undo');
  String get clear => _t('Effacer', 'Clear');
  String get validate => _t('Valider', 'Validate');
  String get signatureName => _t('Nom de la signature', 'Signature name');
  String get signatureNameHint => _t('Ex: Signature pro', 'Ex: Work signature');
  String get saving => _t('Enregistrement...', 'Saving...');

  // Saved Signatures
  String get chooseSignature => _t('Choisir une signature', 'Choose a signature');
  String get noSignatures => _t('Aucune signature', 'No signatures');
  String get noSignaturesDesc => _t(
    'Créez votre première signature pour la réutiliser facilement',
    'Create your first signature to reuse it easily',
  );
  String get newSignatureBtn => _t('Nouvelle', 'New');
  String get deleteSignature => _t('Supprimer ?', 'Delete?');
  String deleteSignatureConfirm(String name) => _t(
    'Voulez-vous supprimer "$name" ?',
    'Do you want to delete "$name"?',
  );
  String get favorite => _t('Favoris', 'Favorite');

  // Document Editor
  String get placeSignature => _t('Placer la signature', 'Place signature');
  String get reset => _t('Réinitialiser', 'Reset');
  String get existingSignatures => _t('Mes signatures', 'My signatures');
  String get createNew => _t('Nouvelle', 'New');
  String get change => _t('Changer', 'Change');
  String get validateAndGenerate => _t('Valider et générer', 'Validate and generate');
  String get generating => _t('Génération...', 'Generating...');

  // Preview Screen
  String get signedDocument => _t('Document signé', 'Signed document');
  String get successSigned => _t('Document signé avec succès !', 'Document signed successfully!');
  String get originalNotModified => _t(
    'Le document original n\'a pas été modifié',
    'The original document was not modified',
  );
  String get fileInfo => _t('Informations', 'Information');
  String get fileName => _t('Nom', 'Name');
  String get fileSize => _t('Taille', 'Size');
  String get fileLocation => _t('Emplacement', 'Location');
  String get exportsFolder => _t('Dossier exports', 'Exports folder');

  // Settings
  String get appearance => _t('Apparence', 'Appearance');
  String get theme => _t('Thème', 'Theme');
  String get themeLight => _t('Clair', 'Light');
  String get themeDark => _t('Sombre', 'Dark');
  String get themeSystem => _t('Système', 'System');
  String get accentColor => _t('Couleur d\'accent', 'Accent color');
  String get languageLabel => _t('Langue', 'Language');
  String get about => _t('À propos', 'About');
  String get version => _t('Version', 'Version');
  String get legal => _t('Mentions légales', 'Legal');
  String get legalMention => _t(
    'Signature électronique simple – valable par consentement des parties',
    'Simple electronic signature – valid by consent of parties',
  );

  // History
  String get noHistory => _t('Aucun historique', 'No history');
  String get noHistoryDesc => _t(
    'Vos documents signés apparaîtront ici',
    'Your signed documents will appear here',
  );
  String get clearHistory => _t('Effacer l\'historique', 'Clear history');
  String get signedOn => _t('Signé le', 'Signed on');

  // Onboarding
  String get onboarding1Title => _t('Bienvenue', 'Welcome');
  String get onboarding1Desc => _t(
    'TuchSign vous permet de signer vos documents PDF et images en quelques secondes.',
    'TuchSign lets you sign your PDF documents and images in seconds.',
  );
  String get onboarding2Title => _t('100% Hors-ligne', '100% Offline');
  String get onboarding2Desc => _t(
    'Vos signatures et documents restent sur votre appareil. Aucune donnée n\'est envoyée.',
    'Your signatures and documents stay on your device. No data is sent.',
  );
  String get onboarding3Title => _t('Rapide et simple', 'Fast and simple');
  String get onboarding3Desc => _t(
    'Créez vos signatures une fois, réutilisez-les à volonté sur tous vos documents.',
    'Create your signatures once, reuse them on all your documents.',
  );

  // Errors
  String get error => _t('Erreur', 'Error');
  String get errorImport => _t(
    'Erreur lors de l\'import du fichier',
    'Error importing file',
  );
  String get errorGenerate => _t(
    'Erreur lors de la génération du document',
    'Error generating document',
  );
  String get errorSave => _t(
    'Erreur lors de la sauvegarde',
    'Error saving',
  );
  String get errorShare => _t(
    'Erreur lors du partage',
    'Error sharing',
  );

  // Helper
  String _t(String fr, String en) {
    return language == AppLanguage.french ? fr : en;
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['fr', 'en'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(AppLanguage.fromCode(locale.languageCode));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}