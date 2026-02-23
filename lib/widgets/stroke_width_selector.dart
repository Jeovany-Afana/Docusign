// lib/widgets/stroke_width_selector.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_constants.dart';

class StrokeWidthSelector extends StatelessWidget {
  final double selectedWidth;
  final Color strokeColor;
  final Function(double) onWidthSelected;

  const StrokeWidthSelector({
    super.key,
    required this.selectedWidth,
    required this.strokeColor,
    required this.onWidthSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: AppConstants.strokeWidths.map((width) {
        final isSelected = selectedWidth == width;

        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onWidthSelected(width);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isSelected
                  ? theme.colorScheme.primary.withOpacity(0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.dividerColor,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Center(
              child: Container(
                width: width * 2.5,
                height: width * 2.5,
                decoration: BoxDecoration(
                  color: strokeColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}