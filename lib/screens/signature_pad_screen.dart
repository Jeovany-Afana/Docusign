// lib/screens/signature_pad_screen.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../services/signature_service.dart';
import '../services/locale_service.dart';
import '../widgets/signature_canvas.dart';

class SignaturePadScreen extends StatefulWidget {
  const SignaturePadScreen({super.key});

  @override
  State<SignaturePadScreen> createState() => _SignaturePadScreenState();
}

class _SignaturePadScreenState extends State<SignaturePadScreen>
    with TickerProviderStateMixin {

  // Historique des traits pour undo/redo
  final List<List<DrawingPoint>> _strokeHistory = [];
  final List<List<DrawingPoint>> _redoHistory = [];
  List<DrawingPoint> _currentStroke = [];

  // Paramètres du stylo
  Color _penColor = Colors.black;
  double _strokeWidth = 3.0;

  // État
  bool _isSaving = false;

  // Couleurs disponibles
  final List<Color> _availableColors = [
    Colors.black,
    const Color(0xFF1E3A8A), // Bleu foncé
    const Color(0xFF1E40AF), // Bleu
    const Color(0xFF7C3AED), // Violet
    const Color(0xFFDC2626), // Rouge
    const Color(0xFF059669), // Vert
  ];

  // Épaisseurs disponibles
  final List<double> _availableWidths = [1.5, 2.5, 3.5, 5.0, 7.0];

  // Animation controllers
  late AnimationController _toolbarController;
  late Animation<double> _toolbarAnimation;

  @override
  void initState() {
    super.initState();
    _toolbarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _toolbarAnimation = CurvedAnimation(
      parent: _toolbarController,
      curve: Curves.easeOutCubic,
    );
    _toolbarController.forward();
  }

  @override
  void dispose() {
    _toolbarController.dispose();
    super.dispose();
  }

  bool get _canUndo => _strokeHistory.isNotEmpty;
  bool get _canRedo => _redoHistory.isNotEmpty;
  bool get _hasContent => _strokeHistory.isNotEmpty || _currentStroke.isNotEmpty;

  void _onStrokeStart(Offset point) {
    setState(() {
      _currentStroke = [
        DrawingPoint(
          offset: point,
          paint: Paint()
            ..color = _penColor
            ..strokeWidth = _strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke,
        ),
      ];
    });
  }

  void _onStrokeUpdate(Offset point) {
    setState(() {
      _currentStroke.add(
        DrawingPoint(
          offset: point,
          paint: Paint()
            ..color = _penColor
            ..strokeWidth = _strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke,
        ),
      );
    });
  }

  void _onStrokeEnd() {
    if (_currentStroke.isNotEmpty) {
      setState(() {
        _strokeHistory.add(List.from(_currentStroke));
        _currentStroke = [];
        _redoHistory.clear();
      });
    }
  }

  void _undo() {
    if (_canUndo) {
      HapticFeedback.selectionClick();
      setState(() {
        _redoHistory.add(_strokeHistory.removeLast());
      });
    }
  }

  void _redo() {
    if (_canRedo) {
      HapticFeedback.selectionClick();
      setState(() {
        _strokeHistory.add(_redoHistory.removeLast());
      });
    }
  }

  void _clear() {
    if (!_hasContent) return;

    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('clear_all_question')),
        content: Text(context.tr('action_irreversible')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _strokeHistory.clear();
                _redoHistory.clear();
                _currentStroke.clear();
              });
            },
            child: Text(context.tr('clear')),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSignature() async {
    if (!_hasContent || _isSaving) return;

    final name = await _showNameDialog();
    if (name == null || name.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final bounds = _calculateBounds();
      if (bounds == null) {
        throw Exception(context.tr('empty_signature'));
      }

      const margin = 20.0;
      final rect = Rect.fromLTRB(
        bounds.left - margin,
        bounds.top - margin,
        bounds.right + margin,
        bounds.bottom + margin,
      );

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      canvas.translate(-rect.left, -rect.top);

      for (final stroke in _strokeHistory) {
        _drawStroke(canvas, stroke);
      }

      final picture = recorder.endRecording();
      final image = await picture.toImage(
        rect.width.ceil(),
        rect.height.ceil(),
      );

      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final directory = await getApplicationDocumentsDirectory();
      final signaturesDir = Directory('${directory.path}/signatures');
      if (!await signaturesDir.exists()) {
        await signaturesDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${signaturesDir.path}/signature_$timestamp.png';
      await File(filePath).writeAsBytes(pngBytes);

      if (mounted) {
        await context.read<SignatureService>().addSignature(
          name: name,
          imagePath: filePath,
        );

        HapticFeedback.heavyImpact();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('signature_saved', {'name': name})),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('error_generic', {'error': e.toString()})),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Rect? _calculateBounds() {
    if (_strokeHistory.isEmpty) return null;

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    for (final stroke in _strokeHistory) {
      for (final point in stroke) {
        minX = minX > point.offset.dx ? point.offset.dx : minX;
        minY = minY > point.offset.dy ? point.offset.dy : minY;
        maxX = maxX < point.offset.dx ? point.offset.dx : maxX;
        maxY = maxY < point.offset.dy ? point.offset.dy : maxY;
      }
    }

    if (minX == double.infinity) return null;
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  void _drawStroke(Canvas canvas, List<DrawingPoint> stroke) {
    if (stroke.isEmpty) return;

    final path = Path();
    path.moveTo(stroke.first.offset.dx, stroke.first.offset.dy);

    if (stroke.length == 1) {
      canvas.drawCircle(
        stroke.first.offset,
        stroke.first.paint.strokeWidth / 2,
        stroke.first.paint..style = PaintingStyle.fill,
      );
      return;
    }

    for (int i = 1; i < stroke.length - 1; i++) {
      final p0 = stroke[i].offset;
      final p1 = stroke[i + 1].offset;
      final midPoint = Offset(
        (p0.dx + p1.dx) / 2,
        (p0.dy + p1.dy) / 2,
      );
      path.quadraticBezierTo(p0.dx, p0.dy, midPoint.dx, midPoint.dy);
    }

    if (stroke.length > 1) {
      path.lineTo(stroke.last.offset.dx, stroke.last.offset.dy);
    }

    canvas.drawPath(path, stroke.first.paint);
  }

  Future<String?> _showNameDialog() async {
    final controller = TextEditingController(text: context.tr('my_signature'));

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('name_signature')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: context.tr('signature_example'),
            prefixIcon: const Icon(Icons.edit),
          ),
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (value) => Navigator.pop(ctx, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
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
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(context.tr('new_signature')),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            if (_hasContent) {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(context.tr('abandon_question')),
                  content: Text(context.tr('signature_not_saved')),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(context.tr('continue_action')),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pop(context);
                      },
                      child: Text(context.tr('abandon')),
                    ),
                  ],
                ),
              );
            } else {
              Navigator.pop(context);
            }
          },
        ),
        actions: [
          TextButton.icon(
            onPressed: _hasContent && !_isSaving ? _saveSignature : null,
            icon: _isSaving
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.check),
            label: Text(context.tr('save')),
          ),
        ],
      ),
      body: Column(
        children: [
          // Zone de dessin
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    // Grille de fond
                    CustomPaint(
                      painter: _GridPainter(),
                      size: Size.infinite,
                    ),

                    // Zone de dessin interactive
                    GestureDetector(
                      onPanStart: (details) => _onStrokeStart(details.localPosition),
                      onPanUpdate: (details) => _onStrokeUpdate(details.localPosition),
                      onPanEnd: (_) => _onStrokeEnd(),
                      child: CustomPaint(
                        painter: _SignaturePainter(
                          strokes: _strokeHistory,
                          currentStroke: _currentStroke,
                        ),
                        size: Size.infinite,
                      ),
                    ),

                    // Placeholder si vide
                    if (!_hasContent)
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.draw_outlined,
                              size: 64,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              context.tr('draw_signature_here'),
                              style: TextStyle(
                                color: Colors.grey.shade400,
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

          // Barre d'outils
          FadeTransition(
            opacity: _toolbarAnimation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(_toolbarAnimation),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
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
                      // Actions undo/redo/clear
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _ActionButton(
                            icon: Icons.undo,
                            label: context.tr('undo'),
                            onPressed: _canUndo ? _undo : null,
                          ),
                          const SizedBox(width: 16),
                          _ActionButton(
                            icon: Icons.redo,
                            label: context.tr('redo'),
                            onPressed: _canRedo ? _redo : null,
                          ),
                          const SizedBox(width: 16),
                          _ActionButton(
                            icon: Icons.delete_outline,
                            label: context.tr('clear'),
                            onPressed: _hasContent ? _clear : null,
                            color: Colors.red,
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Sélecteur de couleur
                      Row(
                        children: [
                          Text(
                            context.tr('color'),
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: _availableColors.map((color) {
                                  final isSelected = _penColor == color;
                                  return GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _penColor = color);
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      margin: const EdgeInsets.only(right: 12),
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? theme.colorScheme.primary
                                              : Colors.transparent,
                                          width: 3,
                                        ),
                                        boxShadow: isSelected
                                            ? [
                                          BoxShadow(
                                            color: color.withOpacity(0.4),
                                            blurRadius: 8,
                                          ),
                                        ]
                                            : null,
                                      ),
                                      child: isSelected
                                          ? Icon(
                                        Icons.check,
                                        size: 18,
                                        color: color.computeLuminance() > 0.5
                                            ? Colors.black
                                            : Colors.white,
                                      )
                                          : null,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Sélecteur d'épaisseur
                      Row(
                        children: [
                          Text(
                            context.tr('thickness'),
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: _availableWidths.map((width) {
                                final isSelected = _strokeWidth == width;
                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _strokeWidth = width);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? theme.colorScheme.primary.withOpacity(0.1)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Container(
                                      width: width * 6,
                                      height: width * 6,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? theme.colorScheme.primary
                                            : isDark
                                            ? Colors.grey.shade600
                                            : Colors.grey.shade400,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget bouton d'action
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnabled = onPressed != null;
    final buttonColor = color ?? theme.colorScheme.primary;

    return GestureDetector(
      onTap: onPressed,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isEnabled ? 1.0 : 0.4,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: buttonColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: buttonColor,
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: buttonColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Painter pour les traits
class _SignaturePainter extends CustomPainter {
  final List<List<DrawingPoint>> strokes;
  final List<DrawingPoint> currentStroke;

  _SignaturePainter({
    required this.strokes,
    required this.currentStroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }
    _drawStroke(canvas, currentStroke);
  }

  void _drawStroke(Canvas canvas, List<DrawingPoint> stroke) {
    if (stroke.isEmpty) return;

    if (stroke.length == 1) {
      canvas.drawCircle(
        stroke.first.offset,
        stroke.first.paint.strokeWidth / 2,
        stroke.first.paint..style = PaintingStyle.fill,
      );
      return;
    }

    final path = Path();
    path.moveTo(stroke.first.offset.dx, stroke.first.offset.dy);

    for (int i = 1; i < stroke.length - 1; i++) {
      final p0 = stroke[i].offset;
      final p1 = stroke[i + 1].offset;
      final midPoint = Offset(
        (p0.dx + p1.dx) / 2,
        (p0.dy + p1.dy) / 2,
      );
      path.quadraticBezierTo(p0.dx, p0.dy, midPoint.dx, midPoint.dy);
    }

    path.lineTo(stroke.last.offset.dx, stroke.last.offset.dy);
    canvas.drawPath(path, stroke.first.paint);
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) {
    return true;
  }
}

// Grille de fond légère
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 0.5;

    const spacing = 30.0;

    for (double y = spacing; y < size.height; y += spacing) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }

    for (double x = spacing; x < size.width; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Modèle pour un point de dessin
class DrawingPoint {
  final Offset offset;
  final Paint paint;

  DrawingPoint({
    required this.offset,
    required this.paint,
  });
}