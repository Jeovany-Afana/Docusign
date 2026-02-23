// lib/models/placed_signature.dart
import 'package:flutter/material.dart';

class PlacedSignature {
  final String id;
  final String signatureId;
  final String imagePath;
  final Offset position;
  final double scale;
  final double rotation;
  final int pageIndex;

  const PlacedSignature({
    required this.id,
    required this.signatureId,
    required this.imagePath,
    this.position = Offset.zero,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.pageIndex = 0,
  });

  PlacedSignature copyWith({
    String? id,
    String? signatureId,
    String? imagePath,
    Offset? position,
    double? scale,
    double? rotation,
    int? pageIndex,
  }) {
    return PlacedSignature(
      id: id ?? this.id,
      signatureId: signatureId ?? this.signatureId,
      imagePath: imagePath ?? this.imagePath,
      position: position ?? this.position,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      pageIndex: pageIndex ?? this.pageIndex,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'signatureId': signatureId,
      'imagePath': imagePath,
      'positionX': position.dx,
      'positionY': position.dy,
      'scale': scale,
      'rotation': rotation,
      'pageIndex': pageIndex,
    };
  }

  factory PlacedSignature.fromJson(Map<String, dynamic> json) {
    return PlacedSignature(
      id: json['id'] as String,
      signatureId: json['signatureId'] as String,
      imagePath: json['imagePath'] as String,
      position: Offset(
        (json['positionX'] as num).toDouble(),
        (json['positionY'] as num).toDouble(),
      ),
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      pageIndex: (json['pageIndex'] as int?) ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is PlacedSignature &&
              runtimeType == other.runtimeType &&
              id == other.id &&
              signatureId == other.signatureId &&
              imagePath == other.imagePath &&
              position == other.position &&
              scale == other.scale &&
              rotation == other.rotation &&
              pageIndex == other.pageIndex;

  @override
  int get hashCode =>
      id.hashCode ^
      signatureId.hashCode^
      imagePath.hashCode ^
      position.hashCode ^
      scale.hashCode ^
      rotation.hashCode ^
      pageIndex.hashCode;
}