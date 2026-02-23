// lib/models/signature_model.dart
import 'dart:ui';

class SignatureModel {
  final String id;
  final String name;
  final String imagePath;
  final DateTime createdAt;
  final DateTime? lastUsedAt;
  final bool isFavorite;
  final bool isDefault;  // ← Ajoute cette ligne
  final int usageCount;
  final int strokeColor;

  SignatureModel({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.createdAt,
    this.lastUsedAt,
    this.isFavorite = false,
    this.isDefault = false,  // ← Ajoute cette ligne
    this.usageCount = 0,
    this.strokeColor = 0xFF000000,
  });

  factory SignatureModel.fromMap(Map<String, dynamic> map) {
    return SignatureModel(
      id: map['id'] as String,
      name: map['name'] as String,
      imagePath: map['image_path'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      lastUsedAt: map['last_used_at'] != null
          ? DateTime.parse(map['last_used_at'] as String)
          : null,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      isDefault: (map['is_default'] as int? ?? 0) == 1,  // ← Ajoute cette ligne
      usageCount: map['usage_count'] as int? ?? 0,
      strokeColor: map['stroke_color'] as int? ?? 0xFF000000,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'image_path': imagePath,
      'created_at': createdAt.toIso8601String(),
      'last_used_at': lastUsedAt?.toIso8601String(),
      'is_favorite': isFavorite ? 1 : 0,
      'is_default': isDefault ? 1 : 0,  // ← Ajoute cette ligne
      'usage_count': usageCount,
      'stroke_color': strokeColor,
    };
  }

  SignatureModel copyWith({
    String? name,
    DateTime? lastUsedAt,
    bool? isFavorite,
    bool? isDefault,  // ← Ajoute cette ligne
    int? usageCount,
  }) {
    return SignatureModel(
      id: id,
      name: name ?? this.name,
      imagePath: imagePath,
      createdAt: createdAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      isFavorite: isFavorite ?? this.isFavorite,
      isDefault: isDefault ?? this.isDefault,  // ← Ajoute cette ligne
      usageCount: usageCount ?? this.usageCount,
      strokeColor: strokeColor,
    );
  }

  Color get color => Color(strokeColor);
}