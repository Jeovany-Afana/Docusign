// lib/services/document_service.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/placed_signature.dart';

class DocumentService extends ChangeNotifier {
  static const double _baseWidth = 150.0;
  static const double _baseHeight = 75.0;

  Future<String> saveImageWithSignatures({
    required String imagePath,
    required List<PlacedSignature> signatures,
    required ui.Image originalImage,
    required Size displayedSize,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawImage(originalImage, Offset.zero, Paint());

    for (final sig in signatures) {
      await _drawSignatureOnCanvas(
        canvas: canvas,
        signature: sig,
        docWidth: originalImage.width.toDouble(),
        docHeight: originalImage.height.toDouble(),
        displayedSize: displayedSize,
      );
    }

    final picture = recorder.endRecording();
    final finalImage = await picture.toImage(originalImage.width, originalImage.height);
    final byteData = await finalImage.toByteData(format: ui.ImageByteFormat.png);

    final outputPath = await _generateOutputPath('signed_image', 'png');
    await File(outputPath).writeAsBytes(byteData!.buffer.asUint8List());

    return outputPath;
  }

  Future<String> savePdfWithSignatures({
    required String pdfPath,
    required Map<int, List<PlacedSignature>> signaturesByPage,
    required pdfx.PdfDocument pdfDocument,
    required Map<int, Size> displayedSizes,
  }) async {
    final pdf = pw.Document();

    for (int i = 0; i < pdfDocument.pagesCount; i++) {
      final page = await pdfDocument.getPage(i + 1);

      final renderWidth = (page.width * 2).toInt();
      final renderHeight = (page.height * 2).toInt();

      final pageImage = await page.render(
        width: page.width * 2,
        height: page.height * 2,
        format: pdfx.PdfPageImageFormat.png,
      );

      if (pageImage == null) {
        await page.close();
        continue;
      }

      final displayedSize = displayedSizes[i] ?? const Size(350, 500);

      final pageWithSignatures = await _renderPageWithSignatures(
        pageBytes: pageImage.bytes,
        pageWidth: renderWidth,
        pageHeight: renderHeight,
        signatures: signaturesByPage[i] ?? [],
        displayedSize: displayedSize,
      );

      await page.close();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(page.width, page.height),
          margin: pw.EdgeInsets.zero,
          build: (context) => pw.Center(
            child: pw.Image(pw.MemoryImage(pageWithSignatures), fit: pw.BoxFit.contain),
          ),
        ),
      );
    }

    final outputPath = await _generateOutputPath('signed_document', 'pdf');
    await File(outputPath).writeAsBytes(await pdf.save());

    return outputPath;
  }

  Future<Uint8List> _renderPageWithSignatures({
    required Uint8List pageBytes,
    required int pageWidth,
    required int pageHeight,
    required List<PlacedSignature> signatures,
    required Size displayedSize,
  }) async {
    final pageCodec = await ui.instantiateImageCodec(pageBytes);
    final pageFrame = await pageCodec.getNextFrame();
    final pageImage = pageFrame.image;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawImage(pageImage, Offset.zero, Paint());

    for (final sig in signatures) {
      await _drawSignatureOnCanvas(
        canvas: canvas,
        signature: sig,
        docWidth: pageImage.width.toDouble(),
        docHeight: pageImage.height.toDouble(),
        displayedSize: displayedSize,
      );
    }

    final picture = recorder.endRecording();
    final finalImage = await picture.toImage(pageImage.width, pageImage.height);
    final byteData = await finalImage.toByteData(format: ui.ImageByteFormat.png);

    return byteData!.buffer.asUint8List();
  }

  Future<void> _drawSignatureOnCanvas({
    required Canvas canvas,
    required PlacedSignature signature,
    required double docWidth,
    required double docHeight,
    required Size displayedSize,
  }) async {
    final sigFile = File(signature.imagePath);
    if (!sigFile.existsSync()) return;

    final sigBytes = await sigFile.readAsBytes();
    final sigCodec = await ui.instantiateImageCodec(sigBytes);
    final sigFrame = await sigCodec.getNextFrame();
    final sigImage = sigFrame.image;

    // Ratio unique (car displayedSize préserve le ratio du document)
    final scaleRatio = docWidth / displayedSize.width;

    // Taille de la signature dans le document final
    final sigWidth = _baseWidth * scaleRatio * signature.scale;
    final sigHeight = _baseHeight * scaleRatio * signature.scale;

    // Position du COIN SUPÉRIEUR GAUCHE
    final topLeftX = signature.position.dx * docWidth;
    final topLeftY = signature.position.dy * docHeight;

    // Calculer la taille réelle de l'image (BoxFit.contain)
    final imageRatio = sigImage.width / sigImage.height;
    final containerRatio = sigWidth / sigHeight;

    double finalWidth, finalHeight;
    if (imageRatio > containerRatio) {
      finalWidth = sigWidth;
      finalHeight = sigWidth / imageRatio;
    } else {
      finalHeight = sigHeight;
      finalWidth = sigHeight * imageRatio;
    }

    // Offset pour centrer l'image dans le container
    final offsetX = (sigWidth - finalWidth) / 2;
    final offsetY = (sigHeight - finalHeight) / 2;

    canvas.save();

    // Aller au CENTRE du container pour la rotation
    final centerX = topLeftX + sigWidth / 2;
    final centerY = topLeftY + sigHeight / 2;
    canvas.translate(centerX, centerY);

    // Rotation
    canvas.rotate(signature.rotation * 3.14159 / 180);

    // Revenir au coin supérieur gauche (relatif au centre)
    canvas.translate(-sigWidth / 2, -sigHeight / 2);

    // Appliquer l'offset pour centrer l'image (BoxFit.contain)
    canvas.translate(offsetX, offsetY);

    // Scale l'image pour qu'elle ait la bonne taille
    final scaleX = finalWidth / sigImage.width;
    final scaleY = finalHeight / sigImage.height;
    canvas.scale(scaleX, scaleY);

    canvas.drawImage(sigImage, Offset.zero, Paint());
    canvas.restore();
  }

  Future<String> _generateOutputPath(String prefix, String extension) async {
    final directory = await getApplicationDocumentsDirectory();
    final signedDir = Directory('${directory.path}/signed');
    if (!await signedDir.exists()) {
      await signedDir.create(recursive: true);
    }
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${signedDir.path}/${prefix}_$timestamp.$extension';
  }
}