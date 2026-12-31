import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/receipt_service.dart';
import '../../../core/theme/app_colors.dart';

/// Full-screen receipt preview supporting pinch-to-zoom, replace, and delete,
/// with graceful fallback when a receipt file is missing on disk.
class ReceiptPreviewScreen extends StatefulWidget {
  final String storedPath;
  final Future<void> Function(String newRelativePath)? onReplace;
  final Future<void> Function()? onDelete;

  const ReceiptPreviewScreen({
    super.key,
    required this.storedPath,
    this.onReplace,
    this.onDelete,
  });

  @override
  State<ReceiptPreviewScreen> createState() => _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState extends State<ReceiptPreviewScreen> {
  late String _currentPath;
  File? _resolvedFile;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _currentPath = widget.storedPath;
    _resolve();
  }

  Future<void> _resolve() async {
    setState(() => _loading = true);
    final file = await ReceiptService.instance.resolveReceiptFile(_currentPath);
    if (!mounted) return;
    setState(() {
      _resolvedFile = file;
      _loading = false;
    });
  }

  Future<void> _pickReplacement(ImageSource source) async {
    if (widget.onReplace == null) return;
    setState(() => _busy = true);
    try {
      final newPath = await ReceiptService.instance.pickAndSaveReceipt(source);
      if (newPath != null) {
        await widget.onReplace!(newPath);
        _currentPath = newPath;
        await _resolve();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showReplaceSheet() {
    final p = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: p.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Replace Receipt',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: p.accent),
                title: Text('Take Photo', style: TextStyle(color: p.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickReplacement(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: p.accent),
                title: Text('Choose from Gallery', style: TextStyle(color: p.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickReplacement(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    if (widget.onDelete == null) return;
    final p = context.palette;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Receipt?'),
        content: const Text(
          'This removes the attached receipt photo from this transaction.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Remove', style: TextStyle(color: p.expense)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _busy = true);
    try {
      await widget.onDelete!();
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Receipt',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          if (widget.onReplace != null)
            IconButton(
              tooltip: 'Replace receipt',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: _busy ? null : _showReplaceSheet,
            ),
          if (widget.onDelete != null)
            IconButton(
              tooltip: 'Remove receipt',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
              onPressed: _busy ? null : _confirmDelete,
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.amber),
            )
          : _resolvedFile == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white70,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Receipt file not found',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'The image may have been moved or removed from device storage.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                        if (widget.onReplace != null) ...[
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.amber,
                              foregroundColor: const Color(0xFF090D16),
                            ),
                            onPressed: _showReplaceSheet,
                            icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                            label: const Text('Attach New Receipt'),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : Stack(
                  children: [
                    Center(
                      child: InteractiveViewer(
                        minScale: 0.7,
                        maxScale: 4.5,
                        child: Image.file(
                          _resolvedFile!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text(
                              'Unable to render receipt image',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_busy)
                      Container(
                        color: Colors.black54,
                        child: const Center(
                          child: CircularProgressIndicator(color: AppColors.amber),
                        ),
                      ),
                  ],
                ),
    );
  }
}
