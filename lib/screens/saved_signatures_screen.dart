// lib/screens/saved_signatures_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/signature_service.dart';
import '../services/locale_service.dart';
import '../models/signature_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/fade_slide_transition.dart';

class SavedSignaturesScreen extends StatefulWidget {
  final bool selectionMode;

  const SavedSignaturesScreen({
    super.key,
    this.selectionMode = false,
  });

  @override
  State<SavedSignaturesScreen> createState() => _SavedSignaturesScreenState();
}

class _SavedSignaturesScreenState extends State<SavedSignaturesScreen> {
  String _searchQuery = '';
  bool _showFavoritesOnly = false;

  List<SignatureModel> _getFilteredSignatures(List<SignatureModel> all) {
    var filtered = all;

    if (_showFavoritesOnly) {
      filtered = filtered.where((s) => s.isFavorite).toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((s) =>
          s.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final signatureService = context.watch<SignatureService>();
    final theme = Theme.of(context);
    final signatures = _getFilteredSignatures(signatureService.signatures);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selectionMode
            ? context.tr('choose_signature')
            : context.tr('my_signatures')),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _showFavoritesOnly = !_showFavoritesOnly);
            },
            icon: Icon(
              _showFavoritesOnly ? Icons.star : Icons.star_outline,
              color: _showFavoritesOnly ? Colors.amber : null,
            ),
          ),
        ],
      ),
      body: signatureService.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Barre de recherche
          if (signatureService.signatures.length > 3)
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: context.tr('search_signature'),
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: theme.cardColor,
                ),
              ),
            ),

          // Liste
          Expanded(
            child: signatures.isEmpty
                ? EmptyState(
              icon: _showFavoritesOnly
                  ? Icons.star_outline
                  : Icons.draw_outlined,
              title: _showFavoritesOnly
                  ? context.tr('no_favorites')
                  : context.tr('no_signatures'),
              description: _showFavoritesOnly
                  ? context.tr('add_signatures_to_favorites')
                  : context.tr('create_first_signature'),
              actionLabel: _showFavoritesOnly
                  ? null
                  : context.tr('create'),
              onAction: _showFavoritesOnly
                  ? null
                  : () => Navigator.pushNamed(context, '/signature'),
            )
                : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: signatures.length,
              itemBuilder: (context, index) {
                final signature = signatures[index];
                return FadeSlideTransition(
                  delay: Duration(milliseconds: 50 * index),
                  child: _SignatureCard(
                    signature: signature,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      if (widget.selectionMode) {
                        Navigator.pop(context, signature);
                      }
                    },
                    onFavorite: () {
                      signatureService.toggleFavorite(signature.id);
                    },
                    onRename: () =>
                        _showRenameDialog(context, signature),
                    onDelete: () =>
                        _showDeleteDialog(context, signature),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: !widget.selectionMode
          ? FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.mediumImpact();
          Navigator.pushNamed(context, '/signature');
        },
        icon: const Icon(Icons.add),
        label: Text(context.tr('new_feminine')),
      )
          : null,
    );
  }

  Future<void> _showRenameDialog(
      BuildContext context,
      SignatureModel signature,
      ) async {
    final controller = TextEditingController(text: signature.name);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('rename')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: context.tr('new_name'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: Text(context.tr('rename')),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && mounted) {
      context.read<SignatureService>().renameSignature(signature.id, newName);
    }
  }

  void _showDeleteDialog(BuildContext context, SignatureModel signature) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('delete')),
        content: Text(context.tr('delete_signature_confirm', {'name': signature.name})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              context.read<SignatureService>().deleteSignature(signature.id);
              Navigator.pop(dialogContext);
            },
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
  }
}

class _SignatureCard extends StatelessWidget {
  final SignatureModel signature;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _SignatureCard({
    required this.signature,
    required this.onTap,
    required this.onFavorite,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final file = File(signature.imagePath);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: signature.isFavorite
                ? Colors.amber.withOpacity(0.5)
                : theme.dividerColor.withOpacity(0.5),
            width: signature.isFavorite ? 2 : 1,
          ),
          boxShadow: signature.isFavorite
              ? [
            BoxShadow(
              color: Colors.amber.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
              : null,
        ),
        child: Stack(
          children: [
            // Image de la signature
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: file.existsSync()
                    ? Image.file(
                  file,
                  fit: BoxFit.contain,
                )
                    : Icon(
                  Icons.broken_image,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
            ),

            // Nom en bas
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  signature.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

            // Bouton favori
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onFavorite();
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor.withOpacity(0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    signature.isFavorite ? Icons.star : Icons.star_outline,
                    size: 20,
                    color: signature.isFavorite ? Colors.amber : null,
                  ),
                ),
              ),
            ),

            // Menu
            Positioned(
              top: 8,
              left: 8,
              child: PopupMenuButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor.withOpacity(0.9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.more_vert, size: 18),
                ),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: ListTile(
                      leading: const Icon(Icons.edit),
                      title: Text(context.tr('rename')),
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
                  if (value == 'rename') onRename();
                  if (value == 'delete') onDelete();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}