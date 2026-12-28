import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:windows_disk_utils/windows_disk_utils.dart';

class DiskLabel {
  static String _norm(String s) =>
      s.replaceAll(RegExp(r'[\\/:]'), '').trim().toUpperCase();

  /// Restituisce il **nome del volume** del disco contenente [path]
  /// (es. "Le saghe"). Se il volume non ha nome o non è leggibile,
  /// restituisce il percorso originale completo.
  /// In nessun caso il risultato contiene la lettera di sistema.
  static Future<String> resolve(String path) async {
    if (!Platform.isWindows) return path;

    try {
      String root;
      if (path.length >= 2 && path[1] == ':') {
        root = '${path[0].toUpperCase()}:\\';
      } else {
        final pref = p.rootPrefix(path);
        if (pref.isEmpty) return path;
        root = pref;
        if (!root.endsWith('\\')) root = '$root\\';
      }

      final driveNorm = _norm(root.substring(0, 2));

      final utils = WindowsDiskUtils();
      final disks = await utils.getDisks();
      if (disks.isEmpty) return path;

      String? label;
      for (final d in disks) {
        if (_norm(d.name) == driveNorm) {
          label = d.volumeLabel?.trim();
          break;
        }
      }

      debugPrint('[DiskLabel] path=$path label=$label');

      if (label == null || label.isEmpty) return path;
      return label; // solo il nome, senza lettera né percorso
    } catch (e) {
      debugPrint('[DiskLabel] Errore risoluzione etichetta: $e');
      return path;
    }
  }
}