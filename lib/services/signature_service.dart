// lib/services/signature_service.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import '../models/signature_model.dart';
import 'storage_service.dart';

class SignatureService extends ChangeNotifier {
  final StorageService _storageService;
  List<SignatureModel> _signatures = [];
  bool _isLoading = false;

  SignatureService(this._storageService) {
    loadSignatures();
  }

  List<SignatureModel> get signatures => _signatures;
  List<SignatureModel> get favorites => _signatures.where((s) => s.isFavorite).toList();
  bool get isLoading => _isLoading;
  bool get hasSignatures => _signatures.isNotEmpty;

  Future<void> loadSignatures() async {
    _isLoading = true;
    notifyListeners();

    _signatures = await _storageService.getAllSignatures();

    _isLoading = false;
    notifyListeners();
  }

  Future<SignatureModel?> createSignature({
    required List<List<Offset>> strokes,
    required String name,
    required double strokeWidth,
    required Color strokeColor,
    required Size canvasSize,
  }) async {
    if (strokes.isEmpty) return null;

    final imageBytes = await _generateSignatureImage(
      strokes: strokes,
      strokeWidth: strokeWidth,
      strokeColor: strokeColor,
      canvasSize: canvasSize,
    );

    if (imageBytes == null) return null;

    final id = const Uuid().v4();
    final fileName = 'signature_$id.png';
    final filePath = join(_storageService.signaturesPath, fileName);

    final file = File(filePath);
    await file.writeAsBytes(imageBytes);

    final signature = SignatureModel(
      id: id,
      name: name,
      imagePath: filePath,
      createdAt: DateTime.now(),
      strokeColor: strokeColor.value,
    );

    await _storageService.saveSignature(signature);
    await loadSignatures();

    return signature;
  }

  Future<Uint8List?> _generateSignatureImage({
    required List<List<Offset>> strokes,
    required double strokeWidth,
    required Color strokeColor,
    required Size canvasSize,
  }) async {
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = 0;
    double maxY = 0;

    for (final stroke in strokes) {
      for (final point in stroke) {
        if (point.dx < minX) minX = point.dx;
        if (point.dy < minY) minY = point.dy;
        if (point.dx > maxX) maxX = point.dx;
        if (point.dy > maxY) maxY = point.dy;
      }
    }

    const padding = 20.0;
    minX = (minX - padding).clamp(0, canvasSize.width);
    minY = (minY - padding).clamp(0, canvasSize.height);
    maxX = (maxX + padding).clamp(0, canvasSize.width);
    maxY = (maxY + padding).clamp(0, canvasSize.height);

    final width = (maxX - minX).clamp(100.0, canvasSize.width);
    final height = (maxY - minY).clamp(50.0, canvasSize.height);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;

      final path = Path();
      path.moveTo(stroke.first.dx - minX, stroke.first.dy - minY);

      for (int i = 1; i < stroke.length; i++) {
        // Lissage avec courbes de Bézier
        if (i < stroke.length - 1) {
          final p0 = stroke[i - 1];
          final p1 = stroke[i];
          final p2 = stroke[i + 1];

          final cp1x = p1.dx - minX;
          final cp1y = p1.dy - minY;
          final cp2x = (p1.dx + p2.dx) / 2 - minX;
          final cp2y = (p1.dy + p2.dy) / 2 - minY;

          path.quadraticBezierTo(cp1x, cp1y, cp2x, cp2y);
        } else {
          path.lineTo(stroke[i].dx - minX, stroke[i].dy - minY);
        }
      }

      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    return byteData?.buffer.asUint8List();
  }

  /// Ajoute une signature déjà créée (image existante)
  Future<SignatureModel?> addSignature({
    required String name,
    required String imagePath,
  }) async {
    // Vérifier que le fichier existe
    final file = File(imagePath);
    if (!await file.exists()) return null;

    final id = const Uuid().v4();

    // Copier le fichier dans le dossier signatures si nécessaire
    String finalPath = imagePath;
    if (!imagePath.startsWith(_storageService.signaturesPath)) {
      final fileName = 'signature_$id.png';
      finalPath = join(_storageService.signaturesPath, fileName);
      await file.copy(finalPath);
    }

    final signature = SignatureModel(
      id: id,
      name: name,
      imagePath: finalPath,
      createdAt: DateTime.now(),
    );

    await _storageService.saveSignature(signature);
    await loadSignatures();

    return signature;
  }

  Future<void> renameSignature(String id, String newName) async {
    final signature = await _storageService.getSignatureById(id);
    if (signature != null) {
      final updated = signature.copyWith(name: newName);
      await _storageService.updateSignature(updated);
      await loadSignatures();
    }
  }

  Future<void> deleteSignature(String id) async {
    await _storageService.deleteSignature(id);
    await loadSignatures();
  }

  /// Supprime toutes les signatures
  Future<void> clearAll() async {
    // Supprimer tous les fichiers d'images
    for (final signature in _signatures) {
      final file = File(signature.imagePath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    // Supprimer de la base de données
    await _storageService.clearAllSignatures();

    _signatures = [];
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final signature = _signatures.firstWhere((s) => s.id == id);
    await _storageService.toggleFavorite(id, !signature.isFavorite);
    await loadSignatures();
  }

  Future<void> markAsUsed(String id) async {
    await _storageService.incrementUsage(id);
    await loadSignatures();
  }

  SignatureModel? getMostUsed() {
    if (_signatures.isEmpty) return null;
    return _signatures.reduce((a, b) => a.usageCount > b.usageCount ? a : b);
  }
}