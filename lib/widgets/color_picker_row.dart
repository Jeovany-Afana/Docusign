// lib/widgets/color_picker_row.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_constants.dart';

class ColorPickerRow extends StatelessWidget {
  final Color selectedColor;
  final Function(Color) onColorSelected;
  final List<int>? colors;

  const ColorPickerRow({
    super.key,
    required this.selectedColor,
    required this.onColorSelected,
    this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final colorList = colors ?? AppConstants.signatureColors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: colorList.map((colorValue) {
        final color = Color(colorValue);
        final isSelected = selectedColor.value == colorValue;

        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onColorSelected(color);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 6),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.white : Colors.transparent,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(isSelected ? 0.5 : 0.3),
                  blurRadius: isSelected ? 12 : 6,
                  spreadRadius: isSelected ? 2 : 0,
                ),
              ],
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : null,
          ),
        );
      }).toList(),
    );
  }
}