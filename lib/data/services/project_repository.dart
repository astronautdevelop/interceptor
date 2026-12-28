import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/file_entry.dart';
import '../models/scan_project.dart';

/// Limite di sicurezza: se il file JSON supera questa dimensione, l'app non
/// salva ulteriori progetti e segnala un errore.
const int kMaxStorageBytes = 200 * 1024 * 1024; // 200 MB

class ProjectRepository extends ChangeNotifier {
  final List<ScanProject> _projects = [];
  bool _loaded = false;
  String? _loadError;

  List<ScanProject> get projects => List.unmodifiable(_projects);
  bool get isLoaded => _loaded;
  String? get loadError => _loadError;

  Future<File> _getStorageFile() async {
    final dir = await getApplicationSupportDirectory();
    final sub = Directory(p.join(dir.path, 'interceptor'));
    if (!await sub.exists()) {
      await sub.create(recursive: true);
    }
    return File(p.join(sub.path, 'projects.json'));
  }

  Future<void> load() async {
    try {
      final file = await _getStorageFile();
      if (!await file.exists()) {
        _loaded = true;
        notifyListeners();
        return;
      }
      final stat = await file.stat();
      if (stat.size > kMaxStorageBytes) {
        _loadError =
            'Archivio progetti troppo grande (${stat.size ~/ (1024 * 1024)} MB). '
            'Rimuovi qualche progetto per liberare spazio.';
        _loaded = true;
        notifyListeners();
        return;
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        _loaded = true;
        notifyListeners();
        return;
      }
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final list = (data['projects'] as List?) ?? [];
      _projects
        ..clear()
        ..addAll(
            list.map((e) => ScanProject.fromJson(e as Map<String, dynamic>)));
      _projects.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
    } catch (e) {
      _loadError = 'Errore lettura archivio: $e';
    }
    _loaded = true;
    notifyListeners();
  }

  /// Scrittura atomica + serializzazione in isolate.
  Future<void> _persist() async {
    final file = await _getStorageFile();
    final data = {'projects': _projects.map((e) => e.toJson()).toList()};

    // Serializza in isolate per non bloccare la UI
    final jsonStr = await Isolate.run(() => jsonEncode(data));

    // Controllo dimensione prima di scrivere
    if (jsonStr.length > kMaxStorageBytes) {
      throw StateError(
          'Archivio progetti supererebbe ${kMaxStorageBytes ~/ (1024 * 1024)} MB. '
          'Elimina qualche progetto prima di salvare.');
    }

    // Scrittura atomica: temp + rename
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonStr, flush: true);
    try {
      await tmp.rename(file.path);
    } catch (_) {
      // Su Windows, rename fallisce se file esistente → remove+rename
      if (await file.exists()) {
        await file.delete();
      }
      await tmp.rename(file.path);
    }
  }

  String _normalize(String s) => s.trim().toLowerCase().replaceAll('\\', '/');

  Future<ScanProject> addFromScan({
    required String rootPath,
    required List<FileEntry> files,
    required Duration elapsed,
    String? label,
  }) async {
    final key = _normalize(rootPath);
    final existingIdx =
        _projects.indexWhere((p) => _normalize(p.rootPath) == key);

    // Aggiornamento di un progetto già esistente
    if (existingIdx != -1) {
      final existing = _projects[existingIdx];
      final updated = ScanProject(
        id: existing.id,
        rootPath: rootPath,
        label: label ?? existing.label,
        scannedAt: DateTime.now(),
        files: files,
      );
      _projects[existingIdx] = updated;
      _projects.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
      try {
        await _persist();
        notifyListeners();
        return updated;
      } catch (e) {
        // rollback
        _projects[existingIdx] = existing;
        rethrow;
      }
    }

    // Inserimento nuovo progetto
    final newId = DateTime.now().microsecondsSinceEpoch.toString();
    final project = ScanProject(
      id: newId,
      rootPath: rootPath,
      label: label,
      scannedAt: DateTime.now(),
      files: files,
    );
    _projects.insert(0, project);
    try {
      await _persist();
      notifyListeners();
      return project;
    } catch (e) {
      // rollback
      _projects.removeWhere((p) => p.id == newId);
      rethrow;
    }
  }

  String id_just_added(List<FileEntry> _) => '';

  Future<void> delete(String id) async {
    final backup = List<ScanProject>.from(_projects);
    _projects.removeWhere((p) => p.id == id);
    try {
      await _persist();
      notifyListeners();
    } catch (e) {
      _projects
        ..clear()
        ..addAll(backup);
      rethrow;
    }
  }

  Future<void> rename(String id, String? newLabel) async {
    final idx = _projects.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    final backup = _projects[idx];
    final trimmed =
        (newLabel == null || newLabel.trim().isEmpty) ? null : newLabel.trim();
    _projects[idx] = backup.copyWith(label: trimmed);
    try {
      await _persist();
      notifyListeners();
    } catch (e) {
      _projects[idx] = backup;
      rethrow;
    }
  }

  ScanProject? findById(String id) {
    try {
      return _projects.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  ScanProject? findByRootPath(String rootPath) {
    final key = _normalize(rootPath);
    try {
      return _projects.firstWhere((p) => _normalize(p.rootPath) == key);
    } catch (_) {
      return null;
    }
  }

  Future<String> getStoragePath() async {
    final file = await _getStorageFile();
    return file.path;
  }

  Future<void> clearAll() async {
    final backup = List<ScanProject>.from(_projects);
    _projects.clear();
    try {
      await _persist();
      notifyListeners();
    } catch (e) {
      _projects
        ..clear()
        ..addAll(backup);
      rethrow;
    }
  }
}