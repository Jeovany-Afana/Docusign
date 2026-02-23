// lib/widgets/custom_button.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_constants.dart';

class CustomButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final String? description;
  final VoidCallback onTap;
  final bool isPrimary;
  final bool isLoading;

  const CustomButton({
    super.key,
    required this.icon,
    required this.label,
    this.description,
    required this.onTap,
    this.isPrimary = true,
    this.isLoading = false,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _elevationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppConstants.animationDurationFast,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _elevationAnimation = Tween<double>(begin: 1.0, end: 0.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = widget.isPrimary
        ? primaryColor
        : (isDark ? theme.cardColor : Colors.white);

    final fgColor = widget.isPrimary
        ? Colors.white
        : primaryColor;

    final textColor = widget.isPrimary
        ? Colors.white
        : theme.textTheme.bodyLarge?.color;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GestureDetector(
            onTapDown: (_) {
              _controller.forward();
              HapticFeedback.lightImpact();
            },
            onTapUp: (_) => _controller.reverse(),
            onTapCancel: () => _controller.reverse(),
            onTap: widget.isLoading ? null : widget.onTap,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(20),
                border: widget.isPrimary
                    ? null
                    : Border.all(color: primaryColor.withOpacity(0.2)),
                boxShadow: widget.isPrimary
                    ? [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.3 * _elevationAnimation.value),
                    blurRadius: 20 * _elevationAnimation.value,
                    offset: Offset(0, 8 * _elevationAnimation.value),
                  ),
                ]
                    : null,
              ),
              child: Row(
                children: [
                  // Icône
                  AnimatedContainer(
                    duration: AppConstants.animationDuration,
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: widget.isPrimary
                          ? Colors.white.withOpacity(0.2)
                          : primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: widget.isLoading
                        ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: fgColor,
                      ),
                    )
                        : Icon(widget.icon, size: 28, color: fgColor),
                  ),

                  const SizedBox(width: 16),

                  // Texte
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.label,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        if (widget.description != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.description!,
                            style: TextStyle(
                              fontSize: 14,
                              color: widget.isPrimary
                                  ? Colors.white.withOpacity(0.8)
                                  : theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Flèche
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 18,
                    color: widget.isPrimary
                        ? Colors.white.withOpacity(0.8)
                        : primaryColor.withOpacity(0.5),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}