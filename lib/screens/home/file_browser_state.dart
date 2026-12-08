import 'package:flutter/foundation.dart';
import '../../data/models/clipboard_entry.dart';
import '../../data/models/file_item.dart';
import '../../data/repositories/file_repository.dart';
import '../../data/services/file_ops_service.dart';
import '../../data/services/storage_service.dart';

enum SortMode { name, size, date }

class FileBrowserState extends ChangeNotifier {
  final FileRepository _repo;

  final List<String> _pathStack = [];
  List<FileItem> _items = [];
  SortMode _sortMode = SortMode.name;
  bool _sortAscending = true;
  bool _isLoading = false;
  String? _error;
  bool _hasPermission = false;
  bool _permissionChecked = false;

  final Set<String> _selected = {};
  ClipboardEntry? _clipboard;
  final _ops = FileOpsService();

  FileBrowserState(this._repo);

  String? get currentPath => _pathStack.isEmpty ? null : _pathStack.last;
  List<FileItem> get items => List.unmodifiable(_items);
  SortMode get sortMode => _sortMode;
  bool get sortAscending => _sortAscending;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasPermission => _hasPermission;
  bool get permissionChecked => _permissionChecked;
  bool get isAtRoot => _pathStack.isEmpty;
  List<String> get pathStack => List.unmodifiable(_pathStack);
  Set<String> get selected => Set.unmodifiable(_selected);
  bool get isSelecting => _selected.isNotEmpty;
  ClipboardEntry? get clipboard => _clipboard;
  bool get hasClipboard => _clipboard != null;

  Future<void> init() async {
    _hasPermission = await StorageService.hasPermission();
    _permissionChecked = true;
    notifyListeners();
  }

  Future<void> requestPermission() async {
    _hasPermission = await StorageService.requestPermission();
    _permissionChecked = true;
    notifyListeners();
  }

  Future<void> navigateTo(String path) async {
    clearSelection();
    _pathStack.add(path);
    await _load();
  }

  Future<void> navigateUp() async {
    if (_pathStack.length <= 1) return;
    clearSelection();
    _pathStack.removeLast();
    await _load();
  }

  void navigateToRoot() {
    clearSelection();
    _pathStack.clear();
    _items = [];
    _error = null;
    notifyListeners();
  }

  Future<void> refresh() => _load();

  Future<void> _load() async {
    if (currentPath == null) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final raw = await _repo.listDirectory(currentPath!);
      _items = _sort(raw);
    } catch (e) {
      _error = 'Could not read folder: $e';
      _items = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  List<FileItem> _sort(List<FileItem> items) {
    var dirs  = items.where((i) => i.isDirectory).toList();
    var files = items.where((i) => !i.isDirectory).toList();

    int Function(FileItem, FileItem) cmp;
    switch (_sortMode) {
      case SortMode.name:
        cmp = (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
      case SortMode.size:
        cmp = (a, b) => a.sizeBytes.compareTo(b.sizeBytes);
      case SortMode.date:
        cmp = (a, b) => a.modified.compareTo(b.modified);
    }

    dirs.sort(cmp);
    files.sort(cmp);
    if (!_sortAscending) {
      dirs  = dirs.reversed.toList();
      files = files.reversed.toList();
    }
    return [...dirs, ...files];
  }

  void setSortMode(SortMode mode, {bool ascending = true}) {
    _sortMode = mode;
    _sortAscending = ascending;
    _items = _sort(_items);
    notifyListeners();
  }

  // ── Selection ─────────────────────────────────────────────────────────────

  void toggleSelect(String path) {
    if (_selected.contains(path)) {
      _selected.remove(path);
    } else {
      _selected.add(path);
    }
    notifyListeners();
  }

  void clearSelection() {
    _selected.clear();
    notifyListeners();
  }

  void selectAll() {
    _selected.addAll(_items.map((i) => i.path));
    notifyListeners();
  }

  // ── CRUD ──────────────────────────────────────────────────────────────────

  Future<String?> createFolder(String name) async {
    if (currentPath == null) return 'No folder open';
    final newPath = '$currentPath/$name';
    if (await _repo.exists(newPath)) return 'A folder with this name already exists';
    try {
      await _repo.createDirectory(newPath);
      await _load();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> renameItem(FileItem item, String newName) async {
    final newPath = '${item.parentPath}/$newName';
    if (await _repo.exists(newPath)) return 'Name already in use';
    try {
      await _repo.rename(item.path, newPath);
      _selected.remove(item.path);
      await _load();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteItem(FileItem item) async {
    try {
      await _repo.delete(item.path);
      _selected.remove(item.path);
      await _load();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteSelected() async {
    final paths = List<String>.from(_selected);
    for (final path in paths) {
      try {
        await _repo.delete(path);
      } catch (_) {}
    }
    _selected.clear();
    await _load();
    return null;
  }

  // ── Clipboard ─────────────────────────────────────────────────────────────

  void copyToClipboard(List<String> paths) {
    _clipboard = ClipboardEntry(paths: paths, isCut: false);
    clearSelection();
  }

  void cutToClipboard(List<String> paths) {
    _clipboard = ClipboardEntry(paths: paths, isCut: true);
    clearSelection();
  }

  void clearClipboard() {
    _clipboard = null;
    notifyListeners();
  }

  Future<String?> paste() async {
    if (_clipboard == null || currentPath == null) return 'Nothing to paste';
    final entry = _clipboard!;
    for (final src in entry.paths) {
      final name = src.split('/').last;
      final dest = await _ops.uniqueDestPath(currentPath!, name);
      String? err;
      if (entry.isCut) {
        err = await _ops.move(src, dest);
      } else {
        err = await _ops.copy(src, dest);
      }
      if (err != null) return err;
    }
    if (entry.isCut) _clipboard = null;
    await _load();
    notifyListeners();
    return null;
  }

  // ── Share ─────────────────────────────────────────────────────────────────

  Future<String?> shareItem(String path) async {
    await _ops.shareFiles([path]);
    return null;
  }

  Future<String?> shareSelected() async {
    if (_selected.isEmpty) return null;
    await _ops.shareFiles(_selected.toList());
    return null;
  }

  // ── Open file ─────────────────────────────────────────────────────────────

  Future<String?> openFile(String path) => _ops.openFile(path);
}
