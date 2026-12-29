import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

class PdfShareHelper {
  static Future<({Uint8List bytes, String filename, String? error})?>
      pickPdfBytes({int maxBytes = 5 * 1024 * 1024}) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );

    if (result.isEmpty) return null;

    final file = result.first;
    final filename = file.name;
    final bytes = await file.readAsBytes();

    if (!filename.toLowerCase().endsWith('.pdf')) {
      return (
        bytes: bytes,
        filename: filename,
        error: 'File yang dipilih harus berformat PDF.',
      );
    }

    if (bytes.isEmpty) {
      return (
        bytes: bytes,
        filename: filename,
        error: 'Isi file PDF tidak dapat dibaca. Coba pilih file lain.',
      );
    }

    if (bytes.length > maxBytes) {
      return (
        bytes: bytes,
        filename: filename,
        error:
            'Ukuran PDF melebihi batas ${(maxBytes / (1024 * 1024)).toStringAsFixed(0)} MB.',
      );
    }

    return (bytes: bytes, filename: filename, error: null);
  }

  static Future<String?> shareOrDownloadPdf({
    required Uint8List bytes,
    required String filename,
    String? text,
    String? subject,
  }) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: filename,
            ),
          ],
          text: text,
          subject: subject,
        ),
      );
      return null;
    } catch (_) {
      return 'PDF gagal dibagikan atau diunduh. Coba lagi.';
    }
  }
}
