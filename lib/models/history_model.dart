// lib/models/history_model.dart
enum HistoryDocumentType { pdf, image }

class HistoryModel {
  final String id;
  final String originalName;
  final String signedPath;
  final HistoryDocumentType documentType;
  final DateTime signedAt;
  final String? signatureId;
  final String? signatureName;
  final int fileSize;

  HistoryModel({
    required this.id,
    required this.originalName,
    required this.signedPath,
    required this.documentType,
    required this.signedAt,
    this.signatureId,
    this.signatureName,
    this.fileSize = 0,
  });

  factory HistoryModel.fromMap(Map<String, dynamic> map) {
    return HistoryModel(
      id: map['id'] as String,
      originalName: map['original_name'] as String,
      signedPath: map['signed_path'] as String,
      documentType: map['document_type'] == 'pdf'
          ? HistoryDocumentType.pdf
          : HistoryDocumentType.image,
      signedAt: DateTime.parse(map['signed_at'] as String),
      signatureId: map['signature_id'] as String?,
      signatureName: map['signature_name'] as String?,
      fileSize: map['file_size'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'original_name': originalName,
      'signed_path': signedPath,
      'document_type': documentType == HistoryDocumentType.pdf ? 'pdf' : 'image',
      'signed_at': signedAt.toIso8601String(),
      'signature_id': signatureId,
      'signature_name': signatureName,
      'file_size': fileSize,
    };
  }

  bool get isPdf => documentType == HistoryDocumentType.pdf;

  String get fileSizeFormatted {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  // À ajouter dans lib/models/history_model.dart

// Après la méthode toMap()
  factory HistoryModel.fromJson(Map<String, dynamic> json) {
    return HistoryModel.fromMap(json);
  }

  Map<String, dynamic> toJson() {
    return toMap();
  }

  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(signedAt);

    if (diff.inMinutes < 1) return 'À l\'instant';
    if (diff.inHours < 1) return 'Il y a ${diff.inMinutes} min';
    if (diff.inDays < 1) return 'Il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} jour${diff.inDays > 1 ? 's' : ''}';

    return '${signedAt.day.toString().padLeft(2, '0')}/${signedAt.month.toString().padLeft(2, '0')}/${signedAt.year}';
  }
}