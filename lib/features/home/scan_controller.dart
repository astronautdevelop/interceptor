import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../../data/models/file_entry.dart';
import '../../data/services/scanner_service.dart';
import '../../core/utils/file_utils.dart';

enum ScanStatus { idle, ready, scanning, done, error }

enum SortField { name, extension, size, date }

extension SortFieldLabel on SortField {
  String get label {
    switch (this) {
      case SortField.name:
        return 'Nome';
      case SortField.extension:
        return 'Estensione';
      case SortField.size:
        return 'Dimensione';
      case SortField.date:
        return 'Data';
    }
  }
}

class ScanController extends ChangeNotifier {
  static const List<String> commonVideoExtensions = [
    'mp4', 'avi', 'mkv', 'mov', 'wmv', 'flv', 'webm', 'm4v',
    'mpg', 'mpeg', '3gp', 'ts', 'm2ts', 'mts', 'vob', 'ogv',
    'rmvb', 'rm', 'divx', 'xvid', 'f4v', 'asf',
  ];

  String? _rootPath;
  String? get rootPath => _rootPath;

  String? _displayRootPath;
  String? get displayRootPath => _displayRootPath;

  List<FileEntry> _files = const [];
  List<FileEntry> get files => _files;

    /// Restituisce il nome da mostrare in lista/PDF.
  /// Se [normalize] è true, applica la normalizzazione
  /// (rimuove anno iniziale, estensione duplicata, caratteri speciali).
  String displayNameFor(FileEntry entry, {bool normalize = false}) {
    final base = p.basenameWithoutExtension(entry.name);
    if (!normalize) return base;
    return normalizeFileDisplayName(base, entry.extension);
  }

  ScanStatus _status = ScanStatus.idle;
  ScanStatus get status => _status;

  int _scannedCount = 0;
  int get scannedCount => _scannedCount;

  Duration? _elapsed;
  Duration? get elapsed => _elapsed;

  String? _error;
  String? get error => _error;

  String? _selectedPath;
  String? get selectedPath => _selectedPath;

  SortField _sortField = SortField.name;
  SortField get sortField => _sortField;

  bool _sortAscending = true;
  bool get sortAscending => _sortAscending;

  Set<String>? _extensionFilter;
  Set<String>? get extensionFilter => _extensionFilter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _groupSagas = false;
  bool get groupSagas => _groupSagas;

  bool get isScanning => _status == ScanStatus.scanning;
  bool get hasActiveFilters =>
      _extensionFilter != null || _searchQuery.trim().isNotEmpty;

  void setSelected(String? path) {
    if (_selectedPath == path) return;
    _selectedPath = path;
    notifyListeners();
  }

  void selectPath(String technicalPath, {String? displayPath}) {
    _rootPath = technicalPath;
    _displayRootPath = displayPath ?? technicalPath;
    _files = const [];
    _error = null;
    _elapsed = null;
    _status = ScanStatus.ready;
    _selectedPath = null;
    _extensionFilter = null;
    _searchQuery = '';
    notifyListeners();
  }

  void loadProject({
    required String rootPath,
    required List<FileEntry> files,
    String? displayPath,
  }) {
    _rootPath = rootPath;
    _displayRootPath = displayPath ?? rootPath;
    _files = List<FileEntry>.unmodifiable(files);
    _error = null;
    _elapsed = null;
    _status = ScanStatus.done;
    _selectedPath = null;
    _extensionFilter = null;
    _searchQuery = '';
    notifyListeners();
  }

  void clear() {
    _rootPath = null;
    _displayRootPath = null;
    _files = const [];
    _error = null;
    _elapsed = null;
    _status = ScanStatus.idle;
    _selectedPath = null;
    _extensionFilter = null;
    _searchQuery = '';
    notifyListeners();
  }

  void setSort(SortField f) {
    if (_sortField == f) {
      _sortAscending = !_sortAscending;
    } else {
      _sortField = f;
      _sortAscending = true;
    }
    notifyListeners();
  }

  void setExtensionFilter(Set<String>? exts) {
    if (exts == null) {
      _extensionFilter = null;
    } else {
      final all = allExtensions.toSet();
      if (exts.containsAll(all)) {
        _extensionFilter = null;
      } else {
        _extensionFilter = Set.from(exts);
      }
    }
    notifyListeners();
  }

  void setSearchQuery(String q) {
    if (_searchQuery == q) return;
    _searchQuery = q;
    notifyListeners();
  }

  void clearFilters() {
    _extensionFilter = null;
    _searchQuery = '';
    notifyListeners();
  }

  void toggleGroupSagas() {
    _groupSagas = !_groupSagas;
    notifyListeners();
  }

  List<String> get allExtensions {
    final set = <String>{};
    for (final f in _files) {
      set.add(f.extension);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<FileEntry> get visibleFiles {
    Iterable<FileEntry> src = _files;
    final filter = _extensionFilter;
    if (filter != null) {
      src = src.where((f) => filter.contains(f.extension));
    }
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      src = src.where((f) => f.name.toLowerCase().contains(q));
    }
    final list = src.toList()..sort(_comparator);
    if (_groupSagas) return _applySagaGrouping(list);
    return list;
  }

  int _comparator(FileEntry a, FileEntry b) {
    int r;
    switch (_sortField) {
      case SortField.name:
        r = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        break;
      case SortField.extension:
        r = a.extension.compareTo(b.extension);
        if (r == 0) {
          r = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        }
        break;
      case SortField.size:
        r = a.size.compareTo(b.size);
        break;
      case SortField.date:
        final da = a.modified ?? DateTime.fromMillisecondsSinceEpoch(0);
        final db = b.modified ?? DateTime.fromMillisecondsSinceEpoch(0);
        r = da.compareTo(db);
        break;
    }
    return _sortAscending ? r : -r;
  }

  List<FileEntry> _applySagaGrouping(List<FileEntry> sorted) {
    final groups = <String, List<({FileEntry file, int ordinal})>>{};
    for (final f in sorted) {
      final d = _detectSaga(f);
      if (d != null) {
        groups.putIfAbsent(d.base.toLowerCase(), () => [])
            .add((file: f, ordinal: d.ordinal));
      }
    }

    final valid = <String, List<FileEntry>>{};
    groups.forEach((key, items) {
      if (items.length >= 2) {
        items.sort((a, b) => a.ordinal.compareTo(b.ordinal));
        valid[key] = items.map((e) => e.file).toList();
      }
    });

    final result = <FileEntry>[];
    final emitted = <String>{};
    for (final f in sorted) {
      final d = _detectSaga(f);
      if (d != null && valid.containsKey(d.base.toLowerCase())) {
        final k = d.base.toLowerCase();
        if (emitted.contains(k)) continue;
        emitted.add(k);
        result.addAll(valid[k]!);
      } else {
        result.add(f);
      }
    }
    return result;
  }

  ({String base, int ordinal})? _detectSaga(FileEntry f) {
    var name = p.basenameWithoutExtension(f.name).trim();
    if (name.isEmpty) return null;

    name = name
        .replaceAll(RegExp(r'[\.\-_\(\)\[\]\{\}\+]'), ' ')
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    name = name.replaceFirst(RegExp(r'^\d{4}\s+'), '');
    name = name.replaceFirst(RegExp(r'\s+\d{4}$'), '');
    name = name.replaceAll(RegExp(r'[°ªº]'), '');
    name = name.replaceAll(
        RegExp(r'\b(?:st|nd|rd|th)\b', caseSensitive: false), '');
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (name.isEmpty) return null;

    const roman = {
      'I': 1, 'II': 2, 'III': 3, 'IV': 4, 'V': 5,
      'VI': 6, 'VII': 7, 'VIII': 8, 'IX': 9, 'X': 10,
      'XI': 11, 'XII': 12, 'XIII': 13, 'XIV': 14, 'XV': 15,
    };

    final tokens = name.split(' ');
    for (var i = tokens.length - 1; i >= 0; i--) {
      final t = tokens[i].toUpperCase();
      if (roman.containsKey(t)) {
        final base = tokens.sublist(0, i).join(' ').trim();
        if (base.isNotEmpty) {
          return (base: base, ordinal: roman[t]!);
        }
      }
      final n = int.tryParse(t);
      if (n != null && n >= 1 && n <= 30) {
        final base = tokens.sublist(0, i).join(' ').trim();
        if (base.isNotEmpty) return (base: base, ordinal: n);
      }
    }
    return null;
  }

  /// Esegue una scansione. Se [incrementalBase] è fornito, riusa hash e
  /// metadati dei file non modificati (mtime + size invariati).
  Future<void> startScan({List<FileEntry>? incrementalBase}) async {
    final path = _rootPath;
    if (path == null || _status == ScanStatus.scanning) return;

    _status = ScanStatus.scanning;
    _scannedCount = 0;
    _error = null;
    _files = const [];
    _elapsed = null;
    notifyListeners();

    try {
      final result = await ScannerService.scan(
        path,
        onProgress: (c) {
          _scannedCount = c;
          notifyListeners();
        },
      );

      // Merge incrementale: mantieni hash per file non modificati
      final Map<String, FileEntry> prevByPath = {};
      if (incrementalBase != null) {
        for (final f in incrementalBase) {
          prevByPath[f.path.toLowerCase()] = f;
        }
      }

      final merged = <FileEntry>[];
      for (final f in result.files) {
        final prev = prevByPath[f.path.toLowerCase()];
        if (prev != null &&
            prev.size == f.size &&
            prev.modified == f.modified &&
            prev.hash != null) {
          merged.add(f.copyWith(hash: prev.hash));
        } else {
          merged.add(f);
        }
      }

      _files = List<FileEntry>.unmodifiable(merged);
      _elapsed = result.elapsed;
      if (_extensionFilter != null) {
        final current = _files.map((f) => f.extension).toSet();
        final filtered = _extensionFilter!.intersection(current);
        _extensionFilter = filtered.isEmpty ? null : filtered;
      }
      if (result.errors.isNotEmpty) {
        _error = result.errors.first;
        _status = ScanStatus.error;
      } else {
        _status = ScanStatus.done;
      }
    } catch (e) {
      _error = e.toString();
      _status = ScanStatus.error;
    } finally {
      notifyListeners();
    }
  }

  /// Aggiorna l'hash di un singolo file (dopo verifica manuale).
  void updateFileHash(String path, String hash) {
    final idx = _files.indexWhere((f) => f.path == path);
    if (idx == -1) return;
    final list = List<FileEntry>.from(_files);
    list[idx] = list[idx].copyWith(hash: hash);
    _files = List.unmodifiable(list);
    notifyListeners();
  }
}