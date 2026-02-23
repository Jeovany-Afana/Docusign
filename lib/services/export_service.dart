// export_service.dart
// Génération et partage des documents signés

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:image/image.dart' as img;
import '../config/app_constants.dart';

class ExportService {
  // Insère une signature dans une image
  Future<String?> insertSignatureInImage({
    required String imagePath,
    required String signatureImagePath,
    required double x,
    required double y,
    required double width,
    required double height,
    required double rotation,
    required String exportPath,
  }) async {
    try {
      // Charge l'image de base
      final baseFile = File(imagePath);
      final baseBytes = await baseFile.readAsBytes();
      final baseImage = img.decodeImage(baseBytes);

      if (baseImage == null) return null;

      // Charge la signature
      final signatureFile = File(signatureImagePath);
      final signatureBytes = await signatureFile.readAsBytes();
      var signatureImage = img.decodeImage(signatureBytes);

      if (signatureImage == null) return null;

      // Redimensionne la signature
      signatureImage = img.copyResize(
        signatureImage,
        width: width.toInt(),
        height: height.toInt(),
      );

      // Applique la rotation si nécessaire
      if (rotation != 0) {
        signatureImage = img.copyRotate(
          signatureImage,
          angle: rotation * 180 / 3.14159,
        );
      }

      // Compose l'image finale
      img.compositeImage(
        baseImage,
        signatureImage,
        dstX: x.toInt(),
        dstY: y.toInt(),
      );

      // Ajoute la mention légale
      _addLegalMentionToImage(baseImage);

      // Détermine le format de sortie
      final extension = imagePath.toLowerCase().split('.').last;
      final outputFileName = 'signed_${const Uuid().v4()}.$extension';
      final outputPath = join(exportPath, outputFileName);

      // Encode et sauvegarde
      Uint8List outputBytes;
      if (extension == 'png') {
        outputBytes = Uint8List.fromList(img.encodePng(baseImage));
      } else {
        outputBytes = Uint8List.fromList(img.encodeJpg(baseImage, quality: 95));
      }

      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(outputBytes);

      return outputPath;
    } catch (e) {
      print('Erreur lors de l\'insertion de signature dans l\'image: $e');
      return null;
    }
  }

  // Ajoute la mention légale sur l'image
  void _addLegalMentionToImage(img.Image image) {
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/${now.year}';

    // Dessine un fond semi-transparent pour le texte
    final textY = image.height - 30;
    img.fillRect(
      image,
      x1: 0,
      y1: textY - 5,
      x2: image.width,
      y2: image.height,
      color: img.ColorRgba8(255, 255, 255, 200),
    );

    // Note: Pour du texte plus élaboré, utiliser un package de fonts
    // Ici on garde simple pour la compatibilité
    img.drawString(
      image,
      'Signe le $dateStr',
      font: img.arial14,
      x: 10,
      y: textY,
      color: img.ColorRgb8(80, 80, 80),
    );
  }

  // Partage un fichier
  Future<void> shareFile(String filePath, {String? subject}) async {
    final file = XFile(filePath);
    await Share.shareXFiles(
      [file],
      subject: subject ?? 'Document signé',
    );
  }

  // Obtient les informations d'un fichier exporté
  Future<Map<String, dynamic>> getFileInfo(String filePath) async {
    final file = File(filePath);
    final stat = await file.stat();
    final name = filePath.split('/').last;

    return {
      'name': name,
      'size': stat.size,
      'path': filePath,
      'modified': stat.modified,
    };
  }
}