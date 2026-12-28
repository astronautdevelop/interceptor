import 'dart:isolate';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/file_utils.dart';
import '../models/file_entry.dart';
import 'pdf_font_helper.dart';

class PdfBuilder {
  static Future<Uint8List> build({
    required List<FileEntry> files,
    required String rootPath,
    String projectDisplayName = 'Interceptor',
    bool showExtension = true,
    bool showSize = true,
    bool showDate = true,
    bool showPath = true,
    bool normalizeNames = false,
  }) async {
    final fontBytes = await PdfFontHelper.loadRawBytes();

    final args = <String, dynamic>{
      'files': files.map((f) => f.toJson()).toList(),
      'rootPath': rootPath,
      'projectDisplayName': projectDisplayName,
      'showExtension': showExtension,
      'showSize': showSize,
      'showDate': showDate,
      'showPath': showPath,
      'normalizeNames': normalizeNames,
      'regularFont': fontBytes.regular,
      'boldFont': fontBytes.bold,
    };

    // Generazione PDF in isolate: non blocca il thread UI.
    return await Isolate.run(() => _buildInIsolate(args));
  }

  static Future<Uint8List> _buildInIsolate(Map<String, dynamic> args) async {
    final files = (args['files'] as List)
        .map((e) => FileEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    final rootPath = args['rootPath'] as String;
    final projectDisplayName = args['projectDisplayName'] as String;
    final showExtension = args['showExtension'] as bool;
    final showSize = args['showSize'] as bool;
    final showDate = args['showDate'] as bool;
    final showPath = args['showPath'] as bool;
    final normalizeNames = args['normalizeNames'] as bool;
    final regularBytes = args['regularFont'] as Uint8List?;
    final boldBytes = args['boldFont'] as Uint8List?;

    pw.Font regularFont;
    pw.Font boldFont;
    if (regularBytes != null &&
        regularBytes.isNotEmpty &&
        boldBytes != null &&
        boldBytes.isNotEmpty) {
      regularFont = pw.Font.ttf(ByteData.sublistView(regularBytes));
      boldFont = pw.Font.ttf(ByteData.sublistView(boldBytes));
    } else {
      regularFont = pw.Font.helvetica();
      boldFont = pw.Font.helveticaBold();
    }

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );

    final now = DateTime.now();
    final ts =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final headers = <String>['Nome'];
    if (showExtension) headers.add('Ext');
    if (showSize) headers.add('Dimensione');
    if (showDate) headers.add('Data');
    if (showPath) headers.add('Percorso');

    final columnWidths = <int, pw.TableColumnWidth>{
      0: const pw.FlexColumnWidth(3),
    };
    int idx = 1;
    if (showExtension) columnWidths[idx++] = const pw.FlexColumnWidth(1);
    if (showSize) columnWidths[idx++] = const pw.FlexColumnWidth(1.2);
    if (showDate) columnWidths[idx++] = const pw.FlexColumnWidth(1.2);
    if (showPath) columnWidths[idx++] = const pw.FlexColumnWidth(4);

    final data = files.map((f) {
      final base = p.basenameWithoutExtension(f.name);
      final displayName = normalizeNames
          ? normalizeFileDisplayName(base, f.extension)
          : base;
      final row = <String>[displayName];
      if (showExtension) row.add(f.extension.isEmpty ? '—' : f.extension);
      if (showSize) row.add(formatBytes(f.size));
      if (showDate) row.add(formatDate(f.modified));
      if (showPath) row.add(p.dirname(f.path));
      return row;
    }).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(width: 0.5, color: PdfColors.grey400),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      projectDisplayName,
                      style: pw.TextStyle(
                          fontSize: 18, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text('Report lista file',
                        style: const pw.TextStyle(
                            fontSize: 10, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Generato il $ts',
                        style: const pw.TextStyle(
                            fontSize: 8, color: PdfColors.grey700)),
                    pw.Text('${files.length} file',
                        style: const pw.TextStyle(
                            fontSize: 8, color: PdfColors.grey700)),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Percorso: $rootPath',
              style: const pw.TextStyle(
                  fontSize: 9, color: PdfColors.grey800)),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: data,
            headerStyle: pw.TextStyle(
                fontSize: 9, fontWeight: pw.FontWeight.bold),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColors.grey200),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            columnWidths: columnWidths,
          ),
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 6),
          child: pw.Text(
              'Pagina ${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(
                  fontSize: 8, color: PdfColors.grey600)),
        ),
      ),
    );

    return await doc.save();
  }
}