// lib/screens/preview_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import '../widgets/fade_slide_transition.dart';
import '../widgets/loading_overlay.dart';
import '../services/locale_service.dart';

class PreviewScreen extends StatefulWidget {
  const PreviewScreen({super.key});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen>
    with SingleTickerProviderStateMixin {
  late String _filePath;
  late String _fileName;
  bool _isNew = false;
  bool _isLoading = false;
  bool _isPdf = false;

  late AnimationController _celebrationController;
  PdfController? _pdfController;

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      _filePath = args['path'] ?? '';
      _fileName = args['name'] ?? 'Document';
      _isNew = args['isNew'] ?? false;
      _isPdf = _filePath.toLowerCase().endsWith('.pdf');

      if (_isPdf && _pdfController == null) {
        _pdfController = PdfController(
          document: PdfDocument.openFile(_filePath),
        );
      }

      if (_isNew) {
        _celebrationController.forward();
        HapticFeedback.heavyImpact();
      }
    }
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    _pdfController?.dispose();
    super.dispose();
  }

  Future<void> _shareFile() async {
    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      await Share.shareXFiles(
        [XFile(_filePath)],
        subject: _fileName,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveToGallery() async {
    if (_isPdf) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('pdf_cannot_save_gallery')),
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      final directory = await getExternalStorageDirectory();
      if (directory != null) {
        final picturesDir = Directory('${directory.parent.parent.parent.parent.path}/Pictures/SignApp');
        if (!await picturesDir.exists()) {
          await picturesDir.create(recursive: true);
        }

        final newPath = '${picturesDir.path}/${_fileName}_signed.png';
        await File(_filePath).copy(newPath);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr('image_saved_gallery')),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('error_with_message', {'message': e.toString()})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openWith() async {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('opening_with_app'))),
    );
  }

  void _deleteAndGoBack() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('delete')),
        content: Text(context.tr('delete_signed_document_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                await File(_filePath).delete();
              } catch (_) {}
              if (mounted) {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              }
            },
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _buildPreview(),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              _fileName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (_isNew)
                              Text(
                                context.tr('document_signed_success'),
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                      PopupMenuButton(
                        icon: const Icon(Icons.more_vert, color: Colors.white),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'open',
                            child: ListTile(
                              leading: const Icon(Icons.open_in_new),
                              title: Text(context.tr('open_with')),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                              leading: const Icon(Icons.delete, color: Colors.red),
                              title: Text(
                                context.tr('delete'),
                                style: const TextStyle(color: Colors.red),
                              ),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                        onSelected: (value) {
                          if (value == 'open') _openWith();
                          if (value == 'delete') _deleteAndGoBack();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Bottom actions
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: FadeSlideTransition(
              offset: const Offset(0, 0.3),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.9),
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        if (!_isPdf)
                          Expanded(
                            child: _ActionButton(
                              icon: Icons.save_alt,
                              label: context.tr('save'),
                              onTap: _saveToGallery,
                            ),
                          ),

                        if (!_isPdf) const SizedBox(width: 12),

                        Expanded(
                          flex: _isPdf ? 1 : 1,
                          child: _ActionButton(
                            icon: Icons.share,
                            label: context.tr('share'),
                            onTap: _shareFile,
                            isPrimary: true,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _ActionButton(
                            icon: Icons.add,
                            label: context.tr('new_document'),
                            onTap: () {
                              Navigator.pushNamedAndRemoveUntil(
                                context,
                                '/home',
                                    (route) => false,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Celebration animation
          if (_isNew)
            AnimatedBuilder(
              animation: _celebrationController,
              builder: (context, child) {
                return IgnorePointer(
                  child: CustomPaint(
                    painter: _ConfettiPainter(
                      progress: _celebrationController.value,
                    ),
                    size: MediaQuery.of(context).size,
                  ),
                );
              },
            ),

          // Loading
          if (_isLoading)
            LoadingOverlay(message: context.tr('processing')),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    if (_isPdf && _pdfController != null) {
      return Container(
        color: Colors.black,
        padding: const EdgeInsets.all(16),
        child: PdfView(
          controller: _pdfController!,
          scrollDirection: Axis.vertical,
          pageSnapping: false,
          physics: const BouncingScrollPhysics(),
          onDocumentError: (error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(context.tr('pdf_error', {'error': error.toString()})),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          builders: PdfViewBuilders<DefaultBuilderOptions>(
            options: const DefaultBuilderOptions(),
            documentLoaderBuilder: (_) => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            pageLoaderBuilder: (_) => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            errorBuilder: (_, error) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('pdf_loading_error'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } else {
      return InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Center(
          child: Image.file(
            File(_filePath),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.broken_image, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  context.tr('cannot_load_image'),
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary
          ? Theme.of(context).colorScheme.primary
          : Colors.white.withOpacity(0.15),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: 26,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;

  _ConfettiPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1.0) return;

    final random = [
      Colors.blue, Colors.red, Colors.green, Colors.yellow,
      Colors.purple, Colors.orange, Colors.pink, Colors.cyan,
    ];

    for (int i = 0; i < 50; i++) {
      final color = random[i % random.length];
      final x = (size.width * ((i * 17) % 100) / 100);
      final startY = -20.0;
      final endY = size.height + 20;
      final y = startY + (endY - startY) * progress;

      final paint = Paint()
        ..color = color.withOpacity(1 - progress)
        ..style = PaintingStyle.fill;

      final rect = Rect.fromCenter(
        center: Offset(x, y + (i % 3) * 50 * progress),
        width: 8,
        height: 8,
      );

      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(progress * 3.14 * (i % 4));
      canvas.translate(-rect.center.dx, -rect.center.dy);
      canvas.drawRect(rect, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}