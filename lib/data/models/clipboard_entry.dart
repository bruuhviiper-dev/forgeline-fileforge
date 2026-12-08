class ClipboardEntry {
  final List<String> paths;
  final bool isCut;

  const ClipboardEntry({required this.paths, required this.isCut});

  int get count => paths.length;
  String get label => isCut ? 'Move' : 'Copy';
}
