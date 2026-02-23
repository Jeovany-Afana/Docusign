// lib/widgets/draggable_signature.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DraggableSignature extends StatefulWidget {
  final String imagePath;
  final Offset position;
  final double scale;
  final double rotation;
  final Function(Offset) onPositionChanged;
  final Function(double) onScaleChanged;
  final Function(double) onRotationChanged;

  const DraggableSignature({
    super.key,
    required this.imagePath,
    required this.position,
    required this.scale,
    required this.rotation,
    required this.onPositionChanged,
    required this.onScaleChanged,
    required this.onRotationChanged,
  });

  @override
  State<DraggableSignature> createState() => _DraggableSignatureState();
}

class _DraggableSignatureState extends State<DraggableSignature>
    with SingleTickerProviderStateMixin {
  bool _isSelected = true;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    const baseWidth = 150.0;
    const baseHeight = 75.0;

    final scaledWidth = baseWidth * widget.scale;
    final scaledHeight = baseHeight * widget.scale;

    return Positioned(
      left: widget.position.dx,
      top: widget.position.dy,
      child: GestureDetector(
        onTap: () {
          setState(() => _isSelected = true);
          HapticFeedback.selectionClick();
        },
        onPanStart: (_) => HapticFeedback.lightImpact(),
        onPanUpdate: (details) {
          widget.onPositionChanged(widget.position + details.delta);
        },
        onScaleUpdate: (details) {
          if (details.scale != 1.0) {
            widget.onScaleChanged(widget.scale * details.scale);
          }
          if (details.rotation != 0) {
            widget.onRotationChanged(widget.rotation + details.rotation);
          }
        },
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _isSelected ? _pulseAnimation.value : 1.0,
              child: Transform.rotate(
                angle: widget.rotation,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: scaledWidth + 24,
                  height: scaledHeight + 24,
                  decoration: BoxDecoration(
                    border: _isSelected
                        ? Border.all(
                      color: primaryColor,
                      width: 2,
                    )
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: _isSelected
                        ? [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.3),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ]
                        : null,
                  ),
                  child: Stack(
                    children: [
                      // Image de la signature
                      Center(
                        child: Image.file(
                          File(widget.imagePath),
                          width: scaledWidth,
                          height: scaledHeight,
                          fit: BoxFit.contain,
                        ),
                      ),

                      // Poignées de contrôle
                      if (_isSelected) ...[
                        // Déplacement
                        Positioned(
                          top: 0,
                          left: 0,
                          child: _buildHandle(
                            icon: Icons.open_with,
                            color: primaryColor,
                          ),
                        ),

                        // Rotation
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onPanUpdate: (details) {
                              final delta = details.delta.dx * 0.01;
                              widget.onRotationChanged(widget.rotation + delta);
                            },
                            child: _buildHandle(
                              icon: Icons.rotate_right,
                              color: Colors.orange,
                            ),
                          ),
                        ),

                        // Scale
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onPanUpdate: (details) {
                              final delta = (details.delta.dx + details.delta.dy) / 100;
                              widget.onScaleChanged(
                                (widget.scale + delta).clamp(0.3, 3.0),
                              );
                            },
                            child: _buildHandle(
                              icon: Icons.open_in_full,
                              color: Colors.green,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHandle({required IconData icon, required Color color}) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, size: 18, color: Colors.white),
    );
  }
}