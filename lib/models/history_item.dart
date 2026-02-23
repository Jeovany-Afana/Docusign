// lib/models/history_item.dart
class HistoryItem {
  final String id;
  final String originalPath;
  final String signedPath;
  final String signatureName;
  final DateTime signedAt;

  HistoryItem({
    required this.id,
    required this.originalPath,
    required this.signedPath,
    required this.signatureName,
    required this.signedAt,
  });

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id'],
      originalPath: json['originalPath'],
      signedPath: json['signedPath'],
      signatureName: json['signatureName'],
      signedAt: DateTime.parse(json['signedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'originalPath': originalPath,
      'signedPath': signedPath,
      'signatureName': signatureName,
      'signedAt': signedAt.toIso8601String(),
    };
  }

  String get fileName {
    return signedPath.split('/').last;
  }

  bool get isPdf {
    return signedPath.toLowerCase().endsWith('.pdf');
  }
}