// lib/screens/history_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/history_service.dart';
import '../services/locale_service.dart';
import '../models/history_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/fade_slide_transition.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final historyService = context.watch<HistoryService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('history')),
        centerTitle: true,
        actions: [
          if (historyService.history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _showClearDialog(context, historyService),
            ),
        ],
      ),
      body: historyService.isLoading
          ? const Center(child: CircularProgressIndicator())
          : historyService.isEmpty
          ? EmptyState(
        icon: Icons.history_outlined,
        title: context.tr('no_history'),
        description: context.tr('history_empty_description'),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: historyService.history.length,
        itemBuilder: (context, index) {
          final item = historyService.history[index];
          return FadeSlideTransition(
            delay: Duration(milliseconds: 50 * index),
            child: _HistoryTile(
              item: item,
              onTap: () => _openDocument(context, item),
              onShare: () => _shareDocument(item),
              onDelete: () => _deleteItem(context, historyService, item),
            ),
          );
        },
      ),
    );
  }

  void _openDocument(BuildContext context, HistoryModel item) {
    Navigator.pushNamed(
      context,
      '/preview',
      arguments: {
        'path': item.signedPath,
        'name': item.originalName,
      },
    );
  }

  Future<void> _shareDocument(HistoryModel item) async {
    HapticFeedback.mediumImpact();
    await Share.shareXFiles(
      [XFile(item.signedPath)],
      subject: item.originalName,
    );
  }

  void _deleteItem(
      BuildContext context,
      HistoryService service,
      HistoryModel item,
      ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('delete')),
        content: Text(
          context.tr('delete_from_history_confirm').replaceAll('{name}', item.originalName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              service.deleteItem(item.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.tr('document_deleted'))),
              );
            },
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
  }

  void _showClearDialog(BuildContext context, HistoryService service) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('clear_history')),
        content: Text(context.tr('clear_history_warning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              service.clearAll();
              Navigator.pop(ctx);
            },
            child: Text(context.tr('delete_all')),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final HistoryModel item;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _HistoryTile({
    required this.item,
    required this.onTap,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: item.isPdf
                ? Colors.red.withOpacity(0.1)
                : Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: item.isPdf
              ? const Icon(Icons.picture_as_pdf, color: Colors.red, size: 28)
              : ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(item.signedPath),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.image,
                color: Colors.blue,
                size: 28,
              ),
            ),
          ),
        ),
        title: Text(
          item.originalName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              item.formattedDate,
              style: TextStyle(
                fontSize: 13,
                color: theme.textTheme.bodySmall?.color,
              ),
            ),
            if (item.signatureName != null) ...[
              const SizedBox(height: 2),
              Text(
                context.tr('signed_with').replaceAll('{name}', item.signatureName!),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.primary.withOpacity(0.8),
                ),
              ),
            ],
          ],
        ),
        trailing: PopupMenuButton(
          icon: const Icon(Icons.more_vert),
          itemBuilder: (ctx) => [
            PopupMenuItem(
              value: 'open',
              child: ListTile(
                leading: const Icon(Icons.open_in_new),
                title: Text(context.tr('open')),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: 'share',
              child: ListTile(
                leading: const Icon(Icons.share),
                title: Text(context.tr('share')),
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
            switch (value) {
              case 'open':
                onTap();
                break;
              case 'share':
                onShare();
                break;
              case 'delete':
                onDelete();
                break;
            }
          },
        ),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
      ),
    );
  }
}