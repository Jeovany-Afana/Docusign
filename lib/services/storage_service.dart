// lib/services/storage_service.dart
import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../config/app_constants.dart';
import '../models/signature_model.dart';
import '../models/history_model.dart';

class StorageService {
  Database? _database;
  String? _appDirectory;

  Future<void> initialize() async {
    final directory = await getApplicationDocumentsDirectory();
    _appDirectory = directory.path;

    await _createDirectories();

    final dbPath = join(_appDirectory!, AppConstants.databaseName);
    _database = await openDatabase(
      dbPath,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Table signatures
    await db.execute('''
      CREATE TABLE ${AppConstants.signaturesTable} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        image_path TEXT NOT NULL,
        created_at TEXT NOT NULL,
        last_used_at TEXT,
        is_favorite INTEGER DEFAULT 0,
        is_default INTEGER DEFAULT 0,
        usage_count INTEGER DEFAULT 0,
        stroke_color INTEGER DEFAULT 4278190080
      )
    ''');

    // Table historique
    await db.execute('''
      CREATE TABLE ${AppConstants.historyTable} (
        id TEXT PRIMARY KEY,
        original_name TEXT NOT NULL,
        signed_path TEXT NOT NULL,
        document_type TEXT NOT NULL,
        signed_at TEXT NOT NULL,
        signature_id TEXT,
        signature_name TEXT,
        file_size INTEGER DEFAULT 0
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Migration vers v2 : ajout colonnes signatures
      await db.execute(
          'ALTER TABLE ${AppConstants.signaturesTable} ADD COLUMN is_favorite INTEGER DEFAULT 0'
      );
      await db.execute(
          'ALTER TABLE ${AppConstants.signaturesTable} ADD COLUMN usage_count INTEGER DEFAULT 0'
      );
      await db.execute(
          'ALTER TABLE ${AppConstants.signaturesTable} ADD COLUMN stroke_color INTEGER DEFAULT 4278190080'
      );

      // Création table historique
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ${AppConstants.historyTable} (
          id TEXT PRIMARY KEY,
          original_name TEXT NOT NULL,
          signed_path TEXT NOT NULL,
          document_type TEXT NOT NULL,
          signed_at TEXT NOT NULL,
          signature_id TEXT,
          signature_name TEXT,
          file_size INTEGER DEFAULT 0
        )
      ''');
    }

    if (oldVersion < 3) {
      // Migration vers v3 : ajout is_default
      await db.execute(
          'ALTER TABLE ${AppConstants.signaturesTable} ADD COLUMN is_default INTEGER DEFAULT 0'
      );
    }
  }


  Future<void> _createDirectories() async {
    final folders = [
      AppConstants.signaturesFolder,
      AppConstants.documentsFolder,
      AppConstants.exportFolder,
    ];

    for (final folder in folders) {
      final dir = Directory(join(_appDirectory!, folder));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    }
  }

  String get signaturesPath => join(_appDirectory!, AppConstants.signaturesFolder);
  String get exportPath => join(_appDirectory!, AppConstants.exportFolder);

  // ========== SIGNATURES ==========

  Future<void> saveSignature(SignatureModel signature) async {
    await _database?.insert(
      AppConstants.signaturesTable,
      signature.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SignatureModel>> getAllSignatures() async {
    final List<Map<String, dynamic>> maps = await _database?.query(
      AppConstants.signaturesTable,
      orderBy: 'is_favorite DESC, last_used_at DESC, created_at DESC',
    ) ?? [];

    return maps.map((map) => SignatureModel.fromMap(map)).toList();
  }

  Future<SignatureModel?> getSignatureById(String id) async {
    final List<Map<String, dynamic>> maps = await _database?.query(
      AppConstants.signaturesTable,
      where: 'id = ?',
      whereArgs: [id],
    ) ?? [];

    if (maps.isEmpty) return null;
    return SignatureModel.fromMap(maps.first);
  }

  Future<void> updateSignature(SignatureModel signature) async {
    await _database?.update(
      AppConstants.signaturesTable,
      signature.toMap(),
      where: 'id = ?',
      whereArgs: [signature.id],
    );
  }

  Future<void> deleteSignature(String id) async {
    final signature = await getSignatureById(id);
    if (signature != null) {
      final file = File(signature.imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    await _database?.delete(
      AppConstants.signaturesTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleFavorite(String id, bool isFavorite) async {
    await _database?.update(
      AppConstants.signaturesTable,
      {'is_favorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> incrementUsage(String id) async {
    await _database?.rawUpdate('''
      UPDATE ${AppConstants.signaturesTable} 
      SET usage_count = usage_count + 1, last_used_at = ?
      WHERE id = ?
    ''', [DateTime.now().toIso8601String(), id]);
  }

  // ========== HISTORIQUE ==========

  Future<void> addToHistory(HistoryModel history) async {
    await _database?.insert(
      AppConstants.historyTable,
      history.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<HistoryModel>> getHistory({int limit = 50}) async {
    final List<Map<String, dynamic>> maps = await _database?.query(
      AppConstants.historyTable,
      orderBy: 'signed_at DESC',
      limit: limit,
    ) ?? [];

    return maps.map((map) => HistoryModel.fromMap(map)).toList();
  }

  Future<void> deleteHistoryItem(String id) async {
    final history = await getHistoryById(id);
    if (history != null) {
      final file = File(history.signedPath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    await _database?.delete(
      AppConstants.historyTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<HistoryModel?> getHistoryById(String id) async {
    final List<Map<String, dynamic>> maps = await _database?.query(
      AppConstants.historyTable,
      where: 'id = ?',
      whereArgs: [id],
    ) ?? [];

    if (maps.isEmpty) return null;
    return HistoryModel.fromMap(maps.first);
  }

  Future<void> clearHistory() async {
    // Supprime les fichiers
    final history = await getHistory(limit: 1000);
    for (final item in history) {
      final file = File(item.signedPath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    await _database?.delete(AppConstants.historyTable);
  }

  Future<int> getHistoryCount() async {
    final result = await _database?.rawQuery(
        'SELECT COUNT(*) as count FROM ${AppConstants.historyTable}'
    );
    return result?.first['count'] as int? ?? 0;
  }

  // ========== SIGNATURES ==========

  Future<void> setDefaultSignature(String id) async {
    // D'abord, retire le défaut de toutes les signatures
    await _database?.update(
      AppConstants.signaturesTable,
      {'is_default': 0},
    );

    // Ensuite, définit la nouvelle signature par défaut
    await _database?.update(
      AppConstants.signaturesTable,
      {'is_default': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllSignatures() async {
    // Supprime les fichiers images
    final signatures = await getAllSignatures();
    for (final signature in signatures) {
      final file = File(signature.imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    // Supprime les entrées de la base de données
    await _database?.delete(AppConstants.signaturesTable);
  }

  Future<SignatureModel?> getDefaultSignature() async {
    final List<Map<String, dynamic>> maps = await _database?.query(
      AppConstants.signaturesTable,
      where: 'is_default = 1',
      limit: 1,
    ) ?? [];

    if (maps.isEmpty) return null;
    return SignatureModel.fromMap(maps.first);
  }

  Future<Map<String, dynamic>> getStats() async {
    final signatureCount = (await getAllSignatures()).length;
    final historyCount = await getHistoryCount();

    final favoriteCount = await _database?.rawQuery(
        'SELECT COUNT(*) as count FROM ${AppConstants.signaturesTable} WHERE is_favorite = 1'
    );

    return {
      'signatures': signatureCount,
      'documents': historyCount,
      'favorites': favoriteCount?.first['count'] ?? 0,
    };
  }
}