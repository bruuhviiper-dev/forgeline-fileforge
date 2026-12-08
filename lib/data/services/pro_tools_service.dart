import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import '../models/file_item.dart';

class BulkRenameOptions {
  final String? prefix;
  final String? suffix;        // inserted before extension
  final bool useSequence;
  final int startNumber;
  final int digits;

  const BulkRenameOptions({
    this.prefix,
    this.suffix,
    this.useSequence = false,
    this.startNumber = 1,
    this.digits = 2,
  });
}

class ProToolsService {
  // ── ZIP compress ──────────────────────────────────────────────────────────

  Future<String?> compressToZip(
      List<String> paths, String outputZipPath) async {
    try {
      final encoder = ZipFileEncoder();
      encoder.create(outputZipPath);
      for (final p in paths) {
        final entity = FileSystemEntity.typeSync(p);
        if (entity == FileSystemEntityType.directory) {
          await encoder.addDirectory(Directory(p));
        } else if (entity == FileSystemEntityType.file) {
          encoder.addFile(File(p));
        }
      }
      encoder.close();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── ZIP extract ───────────────────────────────────────────────────────────

  Future<String?> extractZip(String zipPath, String outputDir) async {
    try {
      await Directory(outputDir).create(recursive: true);
      extractFileToDisk(zipPath, outputDir);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Duplicate finder ──────────────────────────────────────────────────────

  Future<List<List<FileItem>>> findDuplicates(
    String dirPath, {
    void Function(int found, int total)? onProgress,
  }) async {
    final allFiles = <FileItem>[];
    await _collectFiles(dirPath, allFiles);

    final total = allFiles.length;
    var processed = 0;

    // Group by size (fast pre-filter)
    final bySize = <int, List<FileItem>>{};
    for (final f in allFiles) {
      bySize.putIfAbsent(f.sizeBytes, () => []).add(f);
    }

    final candidates = bySize.values.where((g) => g.length > 1).toList();

    // Within same-size groups, compare by MD5
    final duplicateGroups = <List<FileItem>>[];
    for (final group in candidates) {
      final byHash = <String, List<FileItem>>{};
      for (final f in group) {
        try {
          final hash = await _md5(f.path);
          byHash.putIfAbsent(hash, () => []).add(f);
        } catch (_) {}
        processed++;
        onProgress?.call(processed, total);
      }
      for (final hashGroup in byHash.values.where((g) => g.length > 1)) {
        duplicateGroups.add(hashGroup);
      }
    }

    return duplicateGroups;
  }

  Future<void> _collectFiles(String dir, List<FileItem> out) async {
    try {
      await for (final entity in Directory(dir).list(recursive: true)) {
        if (entity is File) {
          final stat = await entity.stat();
          if (stat.size > 0) {
            out.add(FileItem.fromEntity(entity, stat));
          }
        }
      }
    } catch (_) {}
  }

  Future<String> _md5(String path) async {
    final bytes = await File(path).readAsBytes();
    return md5.convert(bytes).toString();
  }

  // ── Bulk rename ───────────────────────────────────────────────────────────

  List<String> previewBulkRename(
      List<FileItem> items, BulkRenameOptions opts) {
    return _buildNewNames(items, opts);
  }

  Future<String?> bulkRename(
      List<FileItem> items, BulkRenameOptions opts) async {
    final newNames = _buildNewNames(items, opts);
    for (var i = 0; i < items.length; i++) {
      try {
        final item = items[i];
        final newPath = '${item.parentPath}/${newNames[i]}';
        if (item.path != newPath) {
          if (item.isDirectory) {
            await Directory(item.path).rename(newPath);
          } else {
            await File(item.path).rename(newPath);
          }
        }
      } catch (e) {
        return 'Failed at "${items[i].name}": $e';
      }
    }
    return null;
  }

  List<String> _buildNewNames(List<FileItem> items, BulkRenameOptions opts) {
    final names = <String>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final ext = item.isDirectory ? '' : (item.extension.isEmpty ? '' : '.${item.extension}');
      final baseName = item.isDirectory
          ? item.name
          : item.name.substring(0, item.name.length - ext.length);

      final numStr = opts.useSequence
          ? (opts.startNumber + i).toString().padLeft(opts.digits, '0')
          : null;

      var newBase = '';
      if (opts.prefix != null && opts.prefix!.isNotEmpty) newBase += opts.prefix!;
      if (opts.useSequence && numStr != null) {
        newBase += numStr;
      } else {
        newBase += baseName;
      }
      if (opts.suffix != null && opts.suffix!.isNotEmpty) newBase += opts.suffix!;

      names.add('$newBase$ext');
    }
    return names;
  }
}
