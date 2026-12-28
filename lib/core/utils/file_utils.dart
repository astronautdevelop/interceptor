import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String formatDate(DateTime? d) {
  if (d == null) return '—';
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}

/// Apre Esplora Risorse selezionando il file. Se il file non esiste,
/// apre la cartella contenitrice.
///
/// Sicurezza:
/// - valida che il path sia assoluto
/// - normalizza (rimuove .. . e separatori doppi)
/// - verifica esistenza prima di invocare explorer
/// - evita iniezione di argomenti (usa `Process.start` senza shell)
Future<bool> revealInExplorer(String filePath) async {
  if (kIsWeb || !Platform.isWindows) return false;
  try {
    // Valida path assoluto
    if (!p.isAbsolute(filePath)) return false;

    // Normalizza
    final normalized = p.normalize(filePath);
    if (normalized.contains('..')) return false;

    final file = File(normalized);
    final dir = Directory(p.dirname(normalized));

    if (await file.exists()) {
      // Se il path contiene virgole, explorer fraintende l'argomento.
      // In quel caso apriamo la cartella invece di selezionare il file.
      if (normalized.contains(',')) {
        await Process.start(
          'explorer.exe',
          [dir.path],
          runInShell: false,
          mode: ProcessStartMode.detached,
        );
        return true;
      }
      await Process.start(
        'explorer.exe',
        ['/select,${normalized.replaceAll('/', '\\')}'],
        runInShell: false,
        mode: ProcessStartMode.detached,
      );
      return true;
    }

    if (await dir.exists()) {
      await Process.start(
        'explorer.exe',
        [dir.path],
        runInShell: false,
        mode: ProcessStartMode.detached,
      );
      return true;
    }
    return false;
  } catch (_) {
    return false;
  }
}

/// Rimuove estensione duplicata, anno iniziale e separatori dal nome file,
/// lasciando solo il titolo leggibile.
/// Es: "1987_Superman.I°"  ->  "Superman I"
///     "walking_sprite_sheet.png" (ext=png)  ->  "walking sprite sheet"
String normalizeFileDisplayName(String basenameWithoutExt, String extension) {
  var s = basenameWithoutExt;

  // 1. Rimuovi anno iniziale (es. "1987_", "1987-", "1987 ")
  s = s.replaceFirst(RegExp(r'^\d{4}[_\-\s\.]+'), '');

  // 2. Rimuovi un'estensione interna se il nome termina con ".ext"
  //    (gestisce il caso walking_sprite_sheet.png.png)
  final lower = s.toLowerCase();
  final extLower = extension.toLowerCase();
  if (extLower.isNotEmpty && lower.endsWith('.$extLower')) {
    s = s.substring(0, s.length - extLower.length - 1);
  } else {
    const commonExts = [
      'mp4', 'avi', 'mkv', 'mov', 'wmv', 'flv', 'webm', 'm4v',
      'png', 'jpg', 'jpeg', 'gif', 'bmp', 'webp', 'tiff', 'tif',
      'txt', 'pdf', 'doc', 'docx', 'rtf', 'md',
    ];
    for (final e in commonExts) {
      if (lower.endsWith('.$e')) {
        s = s.substring(0, s.length - e.length - 1);
        break;
      }
    }
  }

  // 3. Sostituisci separatori con spazi
  s = s.replaceAll(RegExp(r'[_\-.]+'), ' ');

  // 4. Rimuovi caratteri speciali di ordinale
  s = s.replaceAll(RegExp(r'[°ªº]'), '');

  // 5. Collassa spazi
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();

  return s.isEmpty ? basenameWithoutExt : s;
}

/// Costruisce un nome file PDF valido a partire dal display path.
/// Es: "Le saghe F:\Movies" -> "Le saghe F - Movies"
String buildPdfFileName(String? displayPath) {
  if (displayPath == null || displayPath.trim().isEmpty) {
    return 'interceptor_lista';
  }
  var s = displayPath
      .replaceAll(RegExp(r'[\\/]'), ' - ')
      .replaceAll(RegExp(r'[<>:"|?*]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  s = s.replaceAll(RegExp(r'(\s*-\s*)+'), ' - ');
  s = s.replaceAll(RegExp(r'^[\s\-]+|[\s\-]+$'), '');
  if (s.isEmpty) return 'interceptor_lista';
  if (s.length > 80) s = s.substring(0, 80).trim();
  return s;
}