// pdf_service.dart
// Manipulation des documents PDF
// Insertion de signature, texte légal et horodatage

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'package:path/path.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:uuid/uuid.dart';
import 'package:image/image.dart' as img;
import '../config/app_constants.dart';

class PdfService {
  // Insère une signature dans un PDF
  Future<String?> insertSignatureInPdf({
    required String pdfPath,
    required String signatureImagePath,
    required int pageIndex,
    required double x,
    required double y,
    required double width,
    required double height,
    required double rotation,
    required String exportPath,
  }) async {
    try {
      // Charge le PDF original
      final pdfFile = File(pdfPath);
      final pdfBytes = await pdfFile.readAsBytes();
      final document = PdfDocument(inputBytes: pdfBytes);

      // Vérifie que la page existe
      if (pageIndex >= document.pages.count) {
        document.dispose();
        return null;
      }

      final page = document.pages[pageIndex];

      // Charge l'image de signature
      final signatureFile = File(signatureImagePath);
      final signatureBytes = await signatureFile.readAsBytes();
      final signatureImage = PdfBitmap(signatureBytes);

      // Calcule la position (PDF a l'origine en bas à gauche)
      final pdfY = page.size.height - y - height;

      // Dessine la signature
      page.graphics.save();

      // Applique la rotation si nécessaire
      if (rotation != 0) {
        page.graphics.translateTransform(x + width / 2, pdfY + height / 2);
        page.graphics.rotateTransform(-rotation * 180 / 3.14159);
        page.graphics.translateTransform(-(x + width / 2), -(pdfY + height / 2));
      }

      page.graphics.drawImage(
        signatureImage,
        Rect.fromLTWH(x, pdfY, width, height),
      );

      page.graphics.restore();

      // Ajoute la mention légale et la date
      _addLegalMention(page);

      // Génère le fichier de sortie
      final outputFileName = 'signed_${const Uuid().v4()}.pdf';
      final outputPath = join(exportPath, outputFileName);

      final outputBytes = await document.save();
      final outputFile = File(outputPath);
      await outputFile.writeAsBytes(outputBytes);

      document.dispose();

      return outputPath;
    } catch (e) {
      print('Erreur lors de l\'insertion de signature: $e');
      return null;
    }
  }

  // Ajoute la mention légale en bas de page
  void _addLegalMention(PdfPage page, {String? customMention}) {
    final font = PdfStandardFont(PdfFontFamily.helvetica, 8);
    final brush = PdfSolidBrush(PdfColor(100, 100, 100));

    // Date et heure actuelles
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year} à ${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    final mention = customMention ?? AppConstants.legalMention;
    final legalText = '$mention\nDate de signature : $dateStr';

    // Position en bas de page
    final textSize = font.measureString(legalText);
    final x = 20.0;
    final y = page.size.height - 40.0;

    page.graphics.drawString(
      legalText,
      font,
      brush: brush,
      bounds: Rect.fromLTWH(x, y, page.size.width - 40, textSize.height + 20),
    );
  }

  // Obtient le nombre de pages d'un PDF
  Future<int> getPageCount(String pdfPath) async {
    try {
      final file = File(pdfPath);
      final bytes = await file.readAsBytes();
      final document = PdfDocument(inputBytes: bytes);
      final count = document.pages.count;
      document.dispose();
      return count;
    } catch (e) {
      return 1;
    }
  }

  // Obtient les dimensions d'une page
  Future<Size> getPageSize(String pdfPath, int pageIndex) async {
    try {
      final file = File(pdfPath);
      final bytes = await file.readAsBytes();
      final document = PdfDocument(inputBytes: bytes);

      if (pageIndex < document.pages.count) {
        final page = document.pages[pageIndex];
        final size = Size(page.size.width, page.size.height);
        document.dispose();
        return size;
      }

      document.dispose();
      return const Size(595, 842); // A4 par défaut
    } catch (e) {
      return const Size(595, 842);
    }
  }
}

// Extension pour la taille (utilisée car pas de flutter:ui dans le service)
class Size {
  final double width;
  final double height;
  const Size(this.width, this.height);
}