// lib/widgets/loading_overlay.dart
import 'package:flutter/material.dart';

class LoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget? child;
  final String? message;

  const LoadingOverlay({
    super.key,
    this.isLoading = true,  // Valeur par défaut
    this.child,             // Maintenant optionnel
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    final overlay = AnimatedOpacity(
      opacity: isLoading ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        color: Colors.black.withOpacity(0.5),
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    Text(message!),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Si pas d'enfant, retourner juste l'overlay
    if (child == null) {
      return overlay;
    }

    return Stack(
      children: [
        child!,
        if (isLoading) overlay,
      ],
    );
  }
}