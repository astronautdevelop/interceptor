class FileEntry {
  final String name;
  final String path;
  final int size;
  final String extension;
  final DateTime? modified;
  final String? hash; // SHA-256 opzionale, calcolato on-demand

  const FileEntry({
    required this.name,
    required this.path,
    required this.size,
    required this.extension,
    this.modified,
    this.hash,
  });

  FileEntry copyWith({String? hash}) => FileEntry(
        name: name,
        path: path,
        size: size,
        extension: extension,
        modified: modified,
        hash: hash ?? this.hash,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'path': path,
        'size': size,
        'extension': extension,
        if (modified != null) 'modified': modified!.toIso8601String(),
        if (hash != null) 'hash': hash,
      };

  static FileEntry fromJson(Map<String, dynamic> m) => FileEntry(
        name: m['name'] as String,
        path: m['path'] as String,
        size: (m['size'] as num).toInt(),
        extension: (m['extension'] as String?) ?? '',
        modified: m['modified'] != null
            ? DateTime.tryParse(m['modified'] as String)
            : null,
        hash: m['hash'] as String?,
      );
}