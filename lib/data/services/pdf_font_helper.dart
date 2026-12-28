import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

class PdfFontHelper {
  static pw.Font? _regular;
  static pw.Font? _bold;
  static Uint8List? _regularBytes;
  static Uint8List? _boldBytes;

  /// Restituisce i byte dei font (senza costruire pw.Font).
  /// Utile per passarli a un isolate senza dover serializzare pw.Font.
  static Future<({Uint8List? regular, Uint8List? bold})> loadRawBytes() async {
    if (_regularBytes != null && _boldBytes != null) {
      return (regular: _regularBytes, bold: _boldBytes);
    }

    // 1. Asset
    try {
      final regularData =
          await rootBundle.load('assets/fonts/SegoeUI.ttf');
      final boldData =
          await rootBundle.load('assets/fonts/SegoeUI-Bold.ttf');
      _regularBytes = Uint8List.fromList(regularData.buffer
          .asUint8List(regularData.offsetInBytes, regularData.lengthInBytes));
      _boldBytes = Uint8List.fromList(boldData.buffer
          .asUint8List(boldData.offsetInBytes, boldData.lengthInBytes));
      return (regular: _regularBytes, bold: _boldBytes);
    } catch (_) {}

    // 2. Font di sistema Windows
    final systemFonts = [
      'C:\\Windows\\Fonts\\segoeui.ttf',
      'C:\\Windows\\Fonts\\segoeuib.ttf',
    ];
    final regFile = File(systemFonts[0]);
    final boldFile = File(systemFonts[1]);
    if (await regFile.exists() && await boldFile.exists()) {
      _regularBytes = await regFile.readAsBytes();
      _boldBytes = await boldFile.readAsBytes();
      return (regular: _regularBytes, bold: _boldBytes);
    }

    // 3. Nessun font disponibile: segnala fallback
    return (regular: null, bold: null);
  }

  /// Metodo legacy (usato se serve pw.Font su isolate principale).
  static Future<({pw.Font regular, pw.Font bold})> load() async {
    if (_regular != null && _bold != null) {
      return (regular: _regular!, bold: _bold!);
    }

    final bytes = await loadRawBytes();
    if (bytes.regular != null && bytes.bold != null) {
      _regular = pw.Font.ttf(ByteData.sublistView(bytes.regular!));
      _bold = pw.Font.ttf(ByteData.sublistView(bytes.bold!));
      return (regular: _regular!, bold: _bold!);
    }

    _regular = pw.Font.helvetica();
    _bold = pw.Font.helveticaBold();
    return (regular: _regular!, bold: _bold!);
  }
}