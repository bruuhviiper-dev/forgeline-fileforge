import 'dart:io';
import 'package:open_file_plus/open_file_plus.dart';
import 'package:share_plus/share_plus.dart' show Share, XFile;

class FileOpsService {
  // ── Open with external app ────────────────────────────────────────────────

  Future<String?> openFile(String path) async {
    try {
      final result = await OpenFile.open(path);
      if (result.type == ResultType.noAppToOpen) {
        return 'No app found to open this file type';
      }
      if (result.type == ResultType.fileNotFound) {
        return 'File not found';
      }
      if (result.type == ResultType.permissionDenied) {
        return 'Permission denied';
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Share ─────────────────────────────────────────────────────────────────

  Future<void> shareFiles(List<String> paths) async {
    final xFiles = paths.map((p) => XFile(p)).toList();
    await Share.shareXFiles(xFiles);
  }

  // ── Copy ──────────────────────────────────────────────────────────────────

  Future<String?> copy(String srcPath, String destPath) async {
    try {
      final isDir = await FileSystemEntity.isDirectory(srcPath);
      if (isDir) {
        await _copyDirectory(Directory(srcPath), Directory(destPath));
      } else {
        await File(srcPath).copy(destPath);
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> _copyDirectory(Directory src, Directory dest) async {
    await dest.create(recursive: true);
    await for (final entity in src.list()) {
      final name = entity.path.split('/').last;
      if (entity is Directory) {
        await _copyDirectory(entity, Directory('${dest.path}/$name'));
      } else if (entity is File) {
        await entity.copy('${dest.path}/$name');
      }
    }
  }

  // ── Move ──────────────────────────────────────────────────────────────────

  Future<String?> move(String srcPath, String destPath) async {
    try {
      // Try atomic rename first (same filesystem)
      if (await FileSystemEntity.isDirectory(srcPath)) {
        await Directory(srcPath).rename(destPath);
      } else {
        await File(srcPath).rename(destPath);
      }
      return null;
    } catch (_) {
      // Cross-filesystem: copy then delete
      final err = await copy(srcPath, destPath);
      if (err != null) return err;
      try {
        if (await FileSystemEntity.isDirectory(srcPath)) {
          await Directory(srcPath).delete(recursive: true);
        } else {
          await File(srcPath).delete();
        }
      } catch (e) {
        return e.toString();
      }
      return null;
    }
  }

  // ── Unique destination name ────────────────────────────────────────────────

  Future<String> uniqueDestPath(String destDir, String name) async {
    var target = '$destDir/$name';
    if (!await FileSystemEntity.isDirectory(target) &&
        !await File(target).exists()) {
      return target;
    }
    final dotIdx = name.lastIndexOf('.');
    final base = dotIdx > 0 ? name.substring(0, dotIdx) : name;
    final ext  = dotIdx > 0 ? name.substring(dotIdx) : '';
    var i = 2;
    while (true) {
      target = '$destDir/$base ($i)$ext';
      if (!await FileSystemEntity.isDirectory(target) &&
          !await File(target).exists()) {
        return target;
      }
      i++;
    }
  }
}
