// import_screen.dart
// Sélection et prévisualisation des documents à signer

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../config/app_theme.dart';
import '../models/document_model.dart';
import '../services/pdf_service.dart';
import '../services/locale_service.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  DocumentModel? _selectedDocument;
  bool _isLoading = false;
  final PdfService _pdfService = PdfService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('import_document')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _selectedDocument == null
          ? _buildImportOptions()
          : _buildPreview(),
    );
  }

  // Options d'import quand aucun document n'est sélectionné
  Widget _buildImportOptions() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.upload_file,
              size: 60,
              color: AppTheme.primaryColor,
            ),
          ),

          const SizedBox(height: 32),

          Text(
            context.tr('select_document'),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            context.tr('accepted_formats'),
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondary,
            ),
          ),

          const SizedBox(height: 48),

          // Bouton d'import PDF
          _buildImportButton(
            icon: Icons.picture_as_pdf,
            label: context.tr('import_pdf'),
            onTap: () => _pickDocument(FileType.custom, ['pdf']),
          ),

          const SizedBox(height: 16),

          // Bouton d'import image
          _buildImportButton(
            icon: Icons.image,
            label: context.tr('import_image'),
            onTap: () => _pickDocument(FileType.image, null),
          ),
        ],
      ),
    );
  }

  Widget _buildImportButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isLoading ? null : onTap,
        icon: Icon(icon),
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(label),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.primaryColor,
          side: BorderSide(color: AppTheme.primaryColor.withOpacity(0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  // Prévisualisation du document sélectionné
  Widget _buildPreview() {
    return Column(
      children: [
        // Zone de prévisualisation
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _selectedDocument!.isPdf
                  ? SfPdfViewer.file(File(_selectedDocument!.path))
                  : Image.file(
                File(_selectedDocument!.path),
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),

        // Informations du document
        Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    _selectedDocument!.isPdf
                        ? Icons.picture_as_pdf
                        : Icons.image,
                    color: AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selectedDocument!.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedDocument = null);
                    },
                    child: Text(context.tr('change')),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Bouton pour passer à la signature
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _proceedToSign,
                  icon: const Icon(Icons.edit),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(context.tr('sign_this_document')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Sélectionne un fichier
  Future<void> _pickDocument(FileType type, List<String>? extensions) async {
    setState(() => _isLoading = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: type,
        allowedExtensions: extensions,
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        int? pageCount;

        // Compte les pages si c'est un PDF
        if (type == FileType.custom && extensions?.contains('pdf') == true) {
          pageCount = await _pdfService.getPageCount(file.path);
        }

        final document = await DocumentModel.fromFile(file, pageCount: pageCount);
        setState(() {
          _selectedDocument = document;
        });
      }
    } catch (e) {
      _showError(context.tr('file_import_error'));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Passe à l'écran d'édition
  void _proceedToSign() {
    if (_selectedDocument != null) {
      Navigator.pushNamed(
        context,
        '/editor',
        arguments: {
          'path': _selectedDocument!.path,
          'type': _selectedDocument!.isPdf ? 'pdf' : 'image',
          'name': _selectedDocument!.name,
        },
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }
}