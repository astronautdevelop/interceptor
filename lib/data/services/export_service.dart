import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../models/file_entry.dart';
import 'pdf_builder.dart';

class ExportService {
  static Future<String?> exportPdf({
    required List<FileEntry> files,
    required String rootPath,
    String projectDisplayName = 'Interceptor',
    String? suggestedFileName,
    bool showExtension = true,
    bool showSize = true,
    bool showDate = true,
    bool showPath = true,
    bool normalizeNames = false,
  }) async {
    final base = (suggestedFileName?.trim().isNotEmpty ?? false)
        ? suggestedFileName!.trim()
        : 'interceptor_lista';

    final savePath = await FilePicker.platform.saveFile(
      dialogTitle: 'Salva lista come PDF',
      fileName: '$base.pdf',
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (savePath == null) return null;

    var finalPath = savePath;
    if (!finalPath.toLowerCase().endsWith('.pdf')) {
      if (p.extension(finalPath).isEmpty) {
        finalPath = '$finalPath.pdf';
      } else {
        finalPath = p.setExtension(finalPath, '.pdf');
      }
    }

    final bytes = await PdfBuilder.build(
      files: files,
      rootPath: rootPath,
      projectDisplayName: projectDisplayName,
      showExtension: showExtension,
      showSize: showSize,
      showDate: showDate,
      showPath: showPath,
      normalizeNames: normalizeNames,
    );
    await File(finalPath).writeAsBytes(bytes);
    return finalPath;
  }
}