// lib/models/document_model.dart
import 'dart:io';

enum DocumentType { pdf, image }

class DocumentModel {
  final String path;
  final String name;
  final DocumentType type;
  final int? pageCount;
  final int? fileSize;

  DocumentModel({
    required this.path,
    required this.name,
    required this.type,
    this.pageCount,
    this.fileSize,
  });

  static DocumentType getTypeFromPath(String path) {
    final extension = path.toLowerCase().split('.').last;
    switch (extension) {
      case 'pdf':
        return DocumentType.pdf;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'webp':
        return DocumentType.image;
      default:
        return DocumentType.image;
    }
  }

  static Future<DocumentModel> fromFile(File file, {int? pageCount}) async {
    final path = file.path;
    final name = path.split('/').last;
    final stat = await file.stat();

    return DocumentModel(
      path: path,
      name: name,
      type: getTypeFromPath(path),
      pageCount: pageCount,
      fileSize: stat.size,
    );
  }

  bool get isPdf => type == DocumentType.pdf;
  bool get isImage => type == DocumentType.image;

  String get extension => path.split('.').last.toLowerCase();

  String get fileSizeFormatted {
    if (fileSize == null) return '';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}