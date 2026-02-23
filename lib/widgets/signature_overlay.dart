// lib/widgets/signature_overlay.dart
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/placed_signature.dart';

class SignatureOverlay extends StatefulWidget {
  final PlacedSignature signature;
  final bool isSelected;
  final VoidCallback onTap;
  final Function(PlacedSignature) onUpdate;
  final Size documentSize;

  const SignatureOverlay({
    super.key,
    required this.signature,
    required this.isSelected,
    required this.onTap,
    required this.onUpdate,
    required this.documentSize,
  });

  @override
  State<SignatureOverlay> createState() => _SignatureOverlayState();
}

class _SignatureOverlayState extends State<SignatureOverlay> {
  static const double _baseWidth = 150.0;
  static const double _baseHeight = 75.0;

  // Position du COIN SUPÉRIEUR GAUCHE en pixels
  late Offset _topLeftPixel;
  late double _scale;
  late double _rotation;

  Offset _startFocalPoint = Offset.zero;
  Offset _startTopLeft = Offset.zero;
  double _startScale = 1.0;
  double _startRotation = 0.0;

  @override
  void initState() {
    super.initState();
    _syncFromSignature();
  }

  @override
  void didUpdateWidget(covariant SignatureOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signature != widget.signature ||
        oldWidget.documentSize != widget.documentSize) {
      _syncFromSignature();
    }
  }

  void _syncFromSignature() {
    // Position relative (0-1) -> pixels (COIN SUPÉRIEUR GAUCHE)
    _topLeftPixel = Offset(
      widget.signature.position.dx * widget.documentSize.width,
      widget.signature.position.dy * widget.documentSize.height,
    );
    _scale = widget.signature.scale;
    _rotation = widget.signature.rotation;
  }

  Offset _pixelToRelative(Offset pixel) {
    if (widget.documentSize.width == 0 || widget.documentSize.height == 0) {
      return Offset.zero;
    }
    return Offset(
      pixel.dx / widget.documentSize.width,
      pixel.dy / widget.documentSize.height,
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startFocalPoint = details.focalPoint;
    _startTopLeft = _topLeftPixel;
    _startScale = _scale;
    _startRotation = _rotation;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    setState(() {
      final delta = details.focalPoint - _startFocalPoint;
      _topLeftPixel = _startTopLeft + delta;

      if (details.scale != 1.0) {
        _scale = (_startScale * details.scale).clamp(0.3, 3.0);
      }

      if (details.rotation != 0.0) {
        _rotation = _startRotation + (details.rotation * 180 / math.pi);
      }
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    widget.onUpdate(widget.signature.copyWith(
      position: _pixelToRelative(_topLeftPixel),
      scale: _scale,
      rotation: _rotation,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final file = File(widget.signature.imagePath);
    final width = _baseWidth * _scale;
    final height = _baseHeight * _scale;

    return Positioned(
      left: _topLeftPixel.dx,
      top: _topLeftPixel.dy,
      child: GestureDetector(
        onTap: widget.onTap,
        onScaleStart: widget.isSelected ? _onScaleStart : null,
        onScaleUpdate: widget.isSelected ? _onScaleUpdate : null,
        onScaleEnd: widget.isSelected ? _onScaleEnd : null,
        child: Transform.rotate(
          angle: _rotation * math.pi / 180,
          child: Container(
            width: width,
            height: height,
            decoration: widget.isSelected
                ? BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(4),
            )
                : null,
            child: file.existsSync()
                ? Image.file(file, fit: BoxFit.contain)
                : const Icon(Icons.broken_image),
          ),
        ),
      ),
    );
  }
}