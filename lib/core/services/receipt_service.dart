import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Stores receipt images locally inside `<appDocsDir>/receipts/` and persists
/// only a portable relative path (e.g. `receipts/<uuid>.jpg`) in SQLite.
class ReceiptService {
  ReceiptService._();
  static final ReceiptService instance = ReceiptService._();

  static const String receiptsFolder = 'receipts';
  final ImagePicker _picker = ImagePicker();

  Future<Directory> _getReceiptsDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, receiptsFolder));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Picks a receipt photo from [source], compresses it, copies it into the
  /// app documents directory, and returns the relative path to store in SQLite.
  Future<String?> pickAndSaveReceipt(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 78,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (picked == null) return null;

      final dir = await _getReceiptsDir();
      final ext = p.extension(picked.path).toLowerCase();
      final safeExt = (ext == '.png' || ext == '.webp' || ext == '.jpg' || ext == '.jpeg')
          ? ext
          : '.jpg';
      final fileName = '${const Uuid().v4()}$safeExt';
      final targetPath = p.join(dir.path, fileName);

      await File(picked.path).copy(targetPath);
      return p.join(receiptsFolder, fileName);
    } catch (e) {
      debugPrint('ReceiptService pickAndSaveReceipt error: $e');
      return null;
    }
  }

  /// Resolves a stored receipt path (relative or legacy absolute) to a `File`.
  /// Returns `null` if empty or if the file no longer exists on disk.
  Future<File?> resolveReceiptFile(String? storedPath) async {
    if (storedPath == null || storedPath.trim().isEmpty) return null;
    try {
      final trimmed = storedPath.trim();
      final File candidate;
      if (p.isAbsolute(trimmed)) {
        candidate = File(trimmed);
      } else {
        final docsDir = await getApplicationDocumentsDirectory();
        candidate = File(p.join(docsDir.path, trimmed));
      }
      if (await candidate.exists()) {
        return candidate;
      }
      return null;
    } catch (e) {
      debugPrint('ReceiptService resolveReceiptFile error: $e');
      return null;
    }
  }

  /// Deletes a receipt file from disk if it exists. Safe to call with null or missing paths.
  Future<void> deleteReceiptFile(String? storedPath) async {
    if (storedPath == null || storedPath.trim().isEmpty) return;
    try {
      final file = await resolveReceiptFile(storedPath);
      if (file != null && await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('ReceiptService deleteReceiptFile error: $e');
    }
  }
}
