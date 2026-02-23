// lib/screens/signature_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/signature_service.dart';
import '../services/locale_service.dart';
import '../widgets/signature_canvas.dart';
import '../widgets/color_picker_row.dart';
import '../widgets/stroke_width_selector.dart';
import '../widgets/fade_slide_transition.dart';
import '../config/app_constants.dart';

class SignatureScreen extends StatefulWidget {
  const SignatureScreen({super.key});

  @override
  State<SignatureScreen> createState() => _SignatureScreenState();
}

class _SignatureScreenState extends State<SignatureScreen>
    with SingleTickerProviderStateMixin {
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];

  Color _strokeColor = Colors.black;
  double _strokeWidth = 3.0;

  bool _isSaving = false;
  late AnimationController _toolbarController;
  late Animation<double> _toolbarAnimation;

  @override
  void initState() {
    super.initState();
    _toolbarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _toolbarAnimation = CurvedAnimation(
      parent: _toolbarController,
      curve: Curves.easeOutCubic,
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      _toolbarController.forward();
    });
  }

  @override
  void dispose() {
    _toolbarController.dispose();
    super.dispose();
  }

  bool get _canUndo => _strokes.isNotEmpty;
  bool get _canSave => _strokes.isNotEmpty;

  void _onStrokeStart(Offset point) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentStroke = [point];
    });
  }

  void _onStrokeUpdate(Offset point) {
    setState(() {
      _currentStroke = [..._currentStroke, point];
    });
  }

  void _onStrokeEnd() {
    if (_currentStroke.length > 1) {
      setState(() {
        _strokes.add(_currentStroke);
        _currentStroke = [];
      });
    } else {
      setState(() {
        _currentStroke = [];
      });
    }
  }

  void _undo() {
    if (_canUndo) {
      HapticFeedback.lightImpact();
      setState(() {
        _strokes.removeLast();
      });
    }
  }

  void _clear() {
    if (_strokes.isNotEmpty) {
      HapticFeedback.mediumImpact();
      setState(() {
        _strokes.clear();
        _currentStroke = [];
      });
    }
  }

  Future<void> _saveSignature() async {
    if (!_canSave || _isSaving) return;

    HapticFeedback.mediumImpact();

    final name = await _showNameDialog();
    if (name == null || name.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final signatureService = context.read<SignatureService>();
      final canvasSize = MediaQuery.of(context).size;

      final signature = await signatureService.createSignature(
        strokes: _strokes,
        name: name,
        strokeWidth: _strokeWidth,
        strokeColor: _strokeColor,
        canvasSize: Size(canvasSize.width, canvasSize.height * 0.5),
      );

      if (signature != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('signature_registered', {'name': name})),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, signature);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('error_generic', {'error': e.toString()})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<String?> _showNameDialog() {
    final controller = TextEditingController(text: context.tr('my_signature'));

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('signature_name')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: context.tr('signature_main_example'),
            border: const OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.sentences,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(context.tr('save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('create_signature')),
        centerTitle: true,
        actions: [
          if (_canSave)
            IconButton(
              onPressed: _isSaving ? null : _saveSignature,
              icon: _isSaving
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.check),
            ),
        ],
      ),
      body: Column(
        children: [
          // Zone de dessin
          Expanded(
            child: FadeSlideTransition(
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[900] : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    children: [
                      // Grille de fond
                      CustomPaint(
                        painter: _GridPainter(
                          color: theme.dividerColor.withOpacity(0.3),
                        ),
                        size: Size.infinite,
                      ),

                      // Canvas de signature
                      SignatureCanvas(
                        strokes: _strokes,
                        currentStroke: _currentStroke,
                        strokeWidth: _strokeWidth,
                        strokeColor: _strokeColor,
                        onStrokeStart: _onStrokeStart,
                        onStrokeUpdate: _onStrokeUpdate,
                        onStrokeEnd: _onStrokeEnd,
                      ),

                      // Placeholder
                      if (_strokes.isEmpty && _currentStroke.isEmpty)
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.draw_outlined,
                                size: 48,
                                color: theme.colorScheme.primary.withOpacity(0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                context.tr('draw_signature_here'),
                                style: TextStyle(
                                  color: theme.textTheme.bodySmall?.color,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Toolbar
          SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(_toolbarAnimation),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Couleurs
                    Row(
                      children: [
                        Text(
                          context.tr('color'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                        const Spacer(),
                        ColorPickerRow(
                          selectedColor: _strokeColor,
                          onColorSelected: (color) {
                            setState(() => _strokeColor = color);
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Épaisseur
                    Row(
                      children: [
                        Text(
                          context.tr('thickness'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                        const Spacer(),
                        StrokeWidthSelector(
                          selectedWidth: _strokeWidth,
                          strokeColor: _strokeColor,
                          onWidthSelected: (width) {
                            setState(() => _strokeWidth = width);
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Actions
                    Row(
                      children: [
                        // Annuler
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _canUndo ? _undo : null,
                            icon: const Icon(Icons.undo),
                            label: Text(context.tr('undo')),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Effacer
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _strokes.isNotEmpty ? _clear : null,
                            icon: const Icon(Icons.clear),
                            label: Text(context.tr('clear')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Sauvegarder
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: _canSave && !_isSaving
                                ? _saveSignature
                                : null,
                            icon: _isSaving
                                ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Icon(Icons.save),
                            label: Text(_isSaving
                                ? context.tr('saving')
                                : context.tr('save')),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color color;

  _GridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.5;

    const spacing = 30.0;

    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}