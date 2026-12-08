import 'dart:io';

class FileItem {
  final String path;
  final String name;
  final bool isDirectory;
  final int sizeBytes;
  final DateTime modified;

  const FileItem({
    required this.path,
    required this.name,
    required this.isDirectory,
    required this.sizeBytes,
    required this.modified,
  });

  factory FileItem.fromEntity(FileSystemEntity entity, FileStat stat) {
    final name = entity.path.split('/').last;
    return FileItem(
      path: entity.path,
      name: name,
      isDirectory: entity is Directory,
      sizeBytes: stat.size < 0 ? 0 : stat.size,
      modified: stat.modified,
    );
  }

  String get parentPath {
    final idx = path.lastIndexOf('/');
    return idx > 0 ? path.substring(0, idx) : '/';
  }

  String get extension {
    if (isDirectory) return '';
    final dot = name.lastIndexOf('.');
    return dot >= 0 ? name.substring(dot + 1).toLowerCase() : '';
  }

  String get formattedSize {
    if (isDirectory) return '';
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    if (sizeBytes < 1024 * 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(sizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
