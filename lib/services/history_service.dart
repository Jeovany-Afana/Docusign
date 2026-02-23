// lib/services/history_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/history_model.dart';

class HistoryService extends ChangeNotifier {
  static const String _storageKey = 'signing_history';
  List<HistoryModel> _items = [];
  bool _isLoading = false;

  // Getters
  List<HistoryModel> get history => List.unmodifiable(_items);
  List<HistoryModel> get recentItems => _items.take(10).toList();
  bool get isLoading => _isLoading;
  bool get isEmpty => _items.isEmpty;

  HistoryService() {
    _loadHistory();
  }

  List<HistoryModel> getRecent({int count = 10}) {
    return _items.take(count).toList();
  }

  Future<void> _loadHistory() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);

      if (jsonString != null) {
        final List<dynamic> jsonList = json.decode(jsonString);
        _items = jsonList
            .map((json) => HistoryModel.fromJson(json))
            .where((item) => File(item.signedPath).existsSync())
            .toList();

        // Trier par date décroissante
        _items.sort((a, b) => b.signedAt.compareTo(a.signedAt));
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement de l\'historique: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _items.map((item) => item.toJson()).toList();
      await prefs.setString(_storageKey, json.encode(jsonList));
    } catch (e) {
      debugPrint('Erreur lors de la sauvegarde de l\'historique: $e');
    }
  }

  Future<void> addItem({
    required String originalName,
    required String signedPath,
    required String signatureName,
    required HistoryDocumentType documentType,
  }) async {
    final item = HistoryModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      originalName: originalName,
      signedPath: signedPath,
      signatureName: signatureName,
      documentType: documentType,
      signedAt: DateTime.now(),
    );

    _items.insert(0, item);

    // Limiter à 100 éléments
    if (_items.length > 100) {
      final removed = _items.sublist(100);
      _items = _items.take(100).toList();

      // Supprimer les fichiers des éléments retirés
      for (final item in removed) {
        final file = File(item.signedPath);
        if (await file.exists()) {
          await file.delete();
        }
      }
    }

    await _saveHistory();
    notifyListeners();
  }

  // Méthode deleteItem (utilisée dans history_screen.dart)
  Future<void> deleteItem(String id) async {
    final item = _items.firstWhere((i) => i.id == id);

    // Supprimer le fichier signé
    final file = File(item.signedPath);
    if (await file.exists()) {
      await file.delete();
    }

    _items.removeWhere((i) => i.id == id);
    await _saveHistory();
    notifyListeners();
  }

  // Méthode removeItem (alias de deleteItem pour compatibilité)
  Future<void> removeItem(String id) async {
    await deleteItem(id);
  }

  // Méthode clearAll (utilisée dans history_screen.dart)
  Future<void> clearAll() async {
    // Supprimer tous les fichiers
    for (final item in _items) {
      final file = File(item.signedPath);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (e) {
          debugPrint('Erreur lors de la suppression de ${item.signedPath}: $e');
        }
      }
    }

    _items.clear();
    await _saveHistory();
    notifyListeners();
  }

  // Méthode clearHistory (alias de clearAll pour compatibilité)
  Future<void> clearHistory() async {
    await clearAll();
  }

  // Méthode pour rechercher dans l'historique
  List<HistoryModel> search(String query) {
    if (query.isEmpty) return history;

    final lowerQuery = query.toLowerCase();
    return _items.where((item) {
      return item.originalName.toLowerCase().contains(lowerQuery) ||
          item.signatureName?.toLowerCase().contains(lowerQuery) == true;
    }).toList();
  }

  // Méthode pour obtenir un item par ID
  HistoryModel? getItemById(String id) {
    try {
      return _items.firstWhere((item) => item.id == id);
    } catch (e) {
      return null;
    }
  }
}