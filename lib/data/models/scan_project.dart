import 'file_entry.dart';

class ScanProject {
  final String id;
  final String rootPath;
  final String? label;
  final DateTime scannedAt;
  final List<FileEntry> files;

  const ScanProject({
    required this.id,
    required this.rootPath,
    required this.scannedAt,
    required this.files,
    this.label,
  });

  String get displayName => (label != null && label!.trim().isNotEmpty)
      ? label!.trim()
      : rootPath;

  int get totalSize => files.fold(0, (s, f) => s + f.size);

  ScanProject copyWith({String? label}) => ScanProject(
        id: id,
        rootPath: rootPath,
        scannedAt: scannedAt,
        files: files,
        label: label ?? this.label,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'rootPath': rootPath,
        if (label != null) 'label': label,
        'scannedAt': scannedAt.toIso8601String(),
        'files': files.map((f) => f.toJson()).toList(),
      };

  static ScanProject fromJson(Map<String, dynamic> j) => ScanProject(
        id: j['id'] as String,
        rootPath: j['rootPath'] as String,
        label: j['label'] as String?,
        scannedAt: DateTime.parse(j['scannedAt'] as String),
        files: (j['files'] as List)
            .map((e) => FileEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}