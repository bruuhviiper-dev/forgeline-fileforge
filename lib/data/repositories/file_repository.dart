import 'dart:io';
import '../models/file_item.dart';

class FileRepository {
  Future<List<FileItem>> listDirectory(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) return [];

    final entities = await dir.list().toList();
    final items = <FileItem>[];

    for (final entity in entities) {
      try {
        final name = entity.path.split('/').last;
        if (name.startsWith('.')) continue;
        final stat = await entity.stat();
        items.add(FileItem.fromEntity(entity, stat));
      } catch (_) {
        // skip unreadable entries
      }
    }
    return items;
  }

  Future<void> createDirectory(String path) async {
    await Directory(path).create(recursive: false);
  }

  Future<void> rename(String oldPath, String newPath) async {
    if (await FileSystemEntity.isDirectory(oldPath)) {
      await Directory(oldPath).rename(newPath);
    } else {
      await File(oldPath).rename(newPath);
    }
  }

  Future<void> delete(String path) async {
    if (await FileSystemEntity.isDirectory(path)) {
      await Directory(path).delete(recursive: true);
    } else {
      await File(path).delete();
    }
  }

  Future<bool> exists(String path) async =>
      await FileSystemEntity.type(path) != FileSystemEntityType.notFound;

  Future<int> countChildren(String path) async {
    try {
      return await Directory(path).list().length;
    } catch (_) {
      return 0;
    }
  }
}
