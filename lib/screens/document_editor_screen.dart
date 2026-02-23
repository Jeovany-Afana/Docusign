// lib/screens/document_editor_screen.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import '../models/history_model.dart';
import '../services/document_service.dart';
import '../services/history_service.dart';
import '../services/locale_service.dart';
import '../models/signature_model.dart';
import '../models/placed_signature.dart';
import '../widgets/signature_overlay.dart';
import '../widgets/loading_overlay.dart';

class DocumentEditorScreen extends StatefulWidget {
  const DocumentEditorScreen({super.key});

  @override
  State<DocumentEditorScreen> createState() => _DocumentEditorScreenState();
}

class _DocumentEditorScreenState extends State<DocumentEditorScreen> {
  String _documentPath = '';
  String _documentType = 'image';
  String? _documentName;
  bool _initialized = false;

  pdfx.PdfDocument? _pdfDocument;
  List<ui.Image?> _pdfPages = [];
  int _currentPage = 0;
  int _totalPages = 1;

  ui.Image? _image;

  final Map<int, List<PlacedSignature>> _placedSignatures = {};
  final Map<int, Size> _displayedSizes = {};

  bool _isLoading = true;
  bool _isSaving = false;
  String _loadingMessage = '';
  PlacedSignature? _selectedSignature;

  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _loadingMessage = context.tr('loading');
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null) {
        _documentPath = args['path'] ?? '';
        _documentType = args['type'] ?? 'image';
        _documentName = args['name'];
        _initialized = true;
        _loadDocument();
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadDocument() async {
    setState(() {
      _isLoading = true;
      _loadingMessage = context.tr('loading');
    });

    try {
      if (_documentType == 'pdf') {
        await _loadPdf();
      } else {
        await _loadImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${context.tr('error')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadPdf() async {
    _pdfDocument = await pdfx.PdfDocument.openFile(_documentPath);
    _totalPages = _pdfDocument!.pagesCount;
    _pdfPages = List.filled(_totalPages, null);
    await _loadPdfPage(0);
    for (int i = 0; i < _totalPages; i++) {
      _placedSignatures[i] = [];
    }
  }

  Future<void> _loadPdfPage(int pageIndex) async {
    if (_pdfPages[pageIndex] != null) return;

    final page = await _pdfDocument!.getPage(pageIndex + 1);
    final pageImage = await page.render(
      width: page.width * 2,
      height: page.height * 2,
      format: pdfx.PdfPageImageFormat.png,
    );

    if (pageImage != null) {
      final codec = await ui.instantiateImageCodec(pageImage.bytes);
      final frame = await codec.getNextFrame();
      _pdfPages[pageIndex] = frame.image;
    }

    await page.close();
    if (mounted) setState(() {});
  }

  Future<void> _loadImage() async {
    final file = File(_documentPath);
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    _image = frame.image;
    _placedSignatures[0] = [];
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
      _selectedSignature = null;
    });
    _loadPdfPage(page);
    HapticFeedback.selectionClick();
  }

  Future<void> _addSignature() async {
    HapticFeedback.mediumImpact();

    final signature = await Navigator.pushNamed(
      context,
      '/saved-signatures',
      arguments: {'selectionMode': true},
    ) as SignatureModel?;

    if (signature == null) return;

    final newSignature = PlacedSignature(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      signatureId: signature.id,
      imagePath: signature.imagePath,
      position: const Offset(0.25, 0.35),
      scale: 1.0,
      rotation: 0.0,
      pageIndex: _currentPage,
    );

    setState(() {
      _placedSignatures[_currentPage]!.add(newSignature);
      _selectedSignature = newSignature;
    });
  }

  void _selectSignature(PlacedSignature signature) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedSignature = _selectedSignature?.id == signature.id ? null : signature;
    });
  }

  void _updateSignature(PlacedSignature updated) {
    setState(() {
      final list = _placedSignatures[_currentPage]!;
      final index = list.indexWhere((s) => s.id == updated.id);
      if (index != -1) {
        list[index] = updated;
        _selectedSignature = updated;
      }
    });
  }

  void _deleteSelectedSignature() {
    if (_selectedSignature == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _placedSignatures[_currentPage]!.removeWhere((s) => s.id == _selectedSignature!.id);
      _selectedSignature = null;
    });
  }

  bool get _hasSignatures => _placedSignatures.values.any((list) => list.isNotEmpty);

  int get _totalSignaturesCount => _placedSignatures.values.expand((l) => l).length;

  String _getSignaturesCountText() {
    final count = _totalSignaturesCount;
    if (count == 0) return context.tr('no_signature');
    if (count == 1) return context.tr('one_signature');
    return context.tr('multiple_signatures').replaceAll('{count}', count.toString());
  }

  Future<void> _saveDocument() async {
    if (!_hasSignatures) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('add_at_least_one_signature')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _isSaving = true;
      _loadingMessage = context.tr('saving');
    });

    try {
      final documentService = context.read<DocumentService>();
      final historyService = context.read<HistoryService>();

      String outputPath;
      if (_documentType == 'pdf') {
        outputPath = await documentService.savePdfWithSignatures(
          pdfPath: _documentPath,
          signaturesByPage: _placedSignatures,
          pdfDocument: _pdfDocument!,
          displayedSizes: _displayedSizes,
        );
      } else {
        outputPath = await documentService.saveImageWithSignatures(
          imagePath: _documentPath,
          signatures: _placedSignatures[0]!,
          originalImage: _image!,
          displayedSize: _displayedSizes[0] ?? const Size(350, 500),
        );
      }

      final firstSignature = _placedSignatures.values.expand((list) => list).first;
      final fileName = _documentName ?? _documentPath.split('/').last;

      await historyService.addItem(
        originalName: fileName,
        signedPath: outputPath,
        signatureName: firstSignature.signatureId,
        documentType: _documentType == 'pdf' ? HistoryDocumentType.pdf : HistoryDocumentType.image,
      );

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/preview', arguments: {
          'path': outputPath,
          'name': _documentName ?? context.tr('signed_document'),
          'isNew': true,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${context.tr('error')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: _isLoading
          ? _buildLoadingView()
          : Stack(
        children: [
          Positioned.fill(child: _buildDocumentView()),
          if (_documentType == 'pdf' && _totalPages > 1)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 0,
              right: 0,
              child: _buildPageIndicator(),
            ),
          if (_selectedSignature != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 100,
              child: _buildSignatureControls(),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomBar(),
          ),
          if (_isSaving) LoadingOverlay(message: _loadingMessage),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black38,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.close, color: Colors.white, size: 20),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black38,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          _documentName ?? context.tr('document'),
          style: const TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      centerTitle: true,
      actions: [
        if (_hasSignatures)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _isSaving ? null : _saveDocument,
              style: TextButton.styleFrom(
                backgroundColor: Colors.green.withOpacity(0.9),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: Text(
                context.tr('save'),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: Colors.white),
          const SizedBox(height: 16),
          Text(_loadingMessage, style: TextStyle(color: Colors.grey[400])),
        ],
      ),
    );
  }

  Widget _buildDocumentView() {
    if (_documentType == 'pdf') {
      return PageView.builder(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        itemCount: _totalPages,
        itemBuilder: (context, index) => _buildPageWithSignatures(index, _pdfPages[index]),
      );
    }
    return _buildPageWithSignatures(0, _image);
  }

  Widget _buildPageWithSignatures(int pageIndex, ui.Image? image) {
    if (image == null) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    return GestureDetector(
      onTap: () {
        if (_selectedSignature != null) {
          setState(() => _selectedSignature = null);
        }
      },
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 100),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final imageRatio = image.width / image.height;
                final containerRatio = constraints.maxWidth / constraints.maxHeight;

                double displayWidth, displayHeight;
                if (imageRatio > containerRatio) {
                  displayWidth = constraints.maxWidth;
                  displayHeight = constraints.maxWidth / imageRatio;
                } else {
                  displayHeight = constraints.maxHeight;
                  displayWidth = constraints.maxHeight * imageRatio;
                }

                final documentSize = Size(displayWidth, displayHeight);

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_displayedSizes[pageIndex] != documentSize) {
                    _displayedSizes[pageIndex] = documentSize;
                  }
                });

                return SizedBox(
                  width: displayWidth,
                  height: displayHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: RawImage(image: image, fit: BoxFit.fill),
                      ),
                      ..._placedSignatures[pageIndex]!.map((signature) {
                        return SignatureOverlay(
                          signature: signature,
                          isSelected: _selectedSignature?.id == signature.id,
                          onTap: () => _selectSignature(signature),
                          onUpdate: _updateSignature,
                          documentSize: documentSize,
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                Icons.chevron_left,
                color: _currentPage > 0 ? Colors.white : Colors.white38,
              ),
              onPressed: _currentPage > 0
                  ? () => _pageController.previousPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              )
                  : null,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 12),
            Text(
              '${_currentPage + 1} / $_totalPages',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 12),
            IconButton(
              icon: Icon(
                Icons.chevron_right,
                color: _currentPage < _totalPages - 1 ? Colors.white : Colors.white38,
              ),
              onPressed: _currentPage < _totalPages - 1
                  ? () => _pageController.nextPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              )
                  : null,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignatureControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.aspect_ratio, size: 20, color: Colors.grey),
              const SizedBox(width: 12),
              Text(
                context.tr('size'),
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              Expanded(
                child: Slider(
                  value: _selectedSignature!.scale,
                  min: 0.3,
                  max: 3.0,
                  activeColor: Theme.of(context).colorScheme.primary,
                  onChanged: (value) => _updateSignature(
                    _selectedSignature!.copyWith(scale: value),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.rotate_right, size: 20, color: Colors.grey),
              const SizedBox(width: 12),
              Text(
                context.tr('rotation'),
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              Expanded(
                child: Slider(
                  value: _selectedSignature!.rotation,
                  min: -180,
                  max: 180,
                  activeColor: Theme.of(context).colorScheme.primary,
                  onChanged: (value) => _updateSignature(
                    _selectedSignature!.copyWith(rotation: value),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _deleteSelectedSignature,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(context.tr('delete')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => setState(() => _selectedSignature = null),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(context.tr('validate')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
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
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            const Color(0xFF1a1a2e).withOpacity(0.8),
            const Color(0xFF1a1a2e),
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _getSignaturesCountText(),
              style: TextStyle(color: Colors.grey[400], fontSize: 13),
            ),
          ),
          FloatingActionButton.extended(
            onPressed: _addSignature,
            backgroundColor: Theme.of(context).colorScheme.primary,
            icon: const Icon(Icons.add),
            label: Text(context.tr('add')),
            elevation: 4,
          ),
        ],
      ),
    );
  }
}