import 'dart:io';
import 'dart:isolate';
import 'package:path/path.dart' as p;
import '../models/file_entry.dart';

class ScanResult {
  final List<FileEntry> files;
  final List<String> errors;
  final Duration elapsed;
  const ScanResult({
    required this.files,
    required this.errors,
    required this.elapsed,
  });
}

class ScannerService {
  static Future<ScanResult> scan(
    String rootPath, {
    void Function(int count)? onProgress,
  }) async {
    final progressPort = ReceivePort();
    final resultPort = ReceivePort();

    Isolate? isolate;
    try {
      isolate = await Isolate.spawn(
        _scanEntryPoint,
        {
          'rootPath': rootPath,
          'progressPort': progressPort.sendPort,
          'resultPort': resultPort.sendPort,
        },
        errorsAreFatal: true,
      );

      final progressSub = progressPort.listen((msg) {
        if (msg is int) onProgress?.call(msg);
      });

      final resultMsg = await resultPort.first;
      await progressSub.cancel();

      if (resultMsg is Map) {
        return ScanResult(
          files: (resultMsg['files'] as List)
              .map((e) => FileEntry.fromJson(e as Map<String, dynamic>))
              .toList(),
          errors: (resultMsg['errors'] as List).cast<String>(),
          elapsed: Duration(
              milliseconds: (resultMsg['elapsedMs'] as num).toInt()),
        );
      }

      throw Exception('Risposta isolate non valida');
    } finally {
      progressPort.close();
      resultPort.close();
      isolate?.kill(priority: Isolate.immediate);
    }
  }

  /// Cartelle di sistema che di norma non sono accessibili e che non
  /// vogliamo scansionare (contengono solo metadati del filesystem).
  static const _ignoredFolderNames = {
    r'$recycle.bin',
    'system volume information',
    r'$windows.~bt',
    r'$windows.~ws',
    'recovery',
  };

  static bool _isIgnoredPath(String path) {
    final lower = path.toLowerCase();
    for (final name in _ignoredFolderNames) {
      if (lower.contains('\\$name\\') || lower.endsWith('\\$name')) {
        return true;
      }
    }
    return false;
  }

  static void _scanEntryPoint(Map<String, dynamic> args) async {
    final rootPath = args['rootPath'] as String;
    final progressPort = args['progressPort'] as SendPort;
    final resultPort = args['resultPort'] as SendPort;

    final sw = Stopwatch()..start();
    final files = <Map<String, dynamic>>[];
    final errors = <String>[];
    int count = 0;

    try {
      final dir = Directory(rootPath);
      if (!await dir.exists()) {
        throw Exception('Percorso non valido: $rootPath');
      }

      final stream = dir
          .list(recursive: true, followLinks: false)
          .handleError((Object e) {
        // Directory non accessibili (es. $RECYCLE.BIN, System Volume Information):
        // vengono ignorate silenziosamente, lo stream prosegue.
      });

      await for (final entity in stream) {
        if (entity is! File) continue;
        if (_isIgnoredPath(entity.path)) continue;

        try {
          final stat = await entity.stat();
          final ext = p
              .extension(entity.path)
              .replaceFirst('.', '')
              .toLowerCase();
          files.add({
            'name': p.basename(entity.path),
            'path': entity.path,
            'size': stat.size,
            'extension': ext,
            if (stat.modified != null)
              'modified': stat.modified.toIso8601String(),
          });
          count++;
          if (count % 500 == 0) progressPort.send(count);
        } catch (_) {
          // file non leggibile: ignora
        }
      }
    } catch (e) {
      errors.add(e.toString());
    }

    sw.stop();
    progressPort.send(count);
    resultPort.send({
      'files': files,
      'errors': errors,
      'elapsedMs': sw.elapsedMilliseconds,
    });
  }
}