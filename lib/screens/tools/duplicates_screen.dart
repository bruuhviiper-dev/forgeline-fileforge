import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';
import '../../data/models/file_item.dart';
import '../../data/services/pro_tools_service.dart';
import '../../data/repositories/file_repository.dart';
import '../../screens/home/file_browser_state.dart';
import '../paywall/pro_gate_scaffold.dart';

enum _ScanState { idle, scanning, done, error }

class DuplicatesScreen extends StatefulWidget {
  const DuplicatesScreen({super.key});

  @override
  State<DuplicatesScreen> createState() => _DuplicatesScreenState();
}

class _DuplicatesScreenState extends State<DuplicatesScreen> {
  final _service = ProToolsService();
  final _repo = FileRepository();

  _ScanState _state = _ScanState.idle;
  String? _scanDir;
  int _progress = 0;
  int _total = 0;
  List<List<FileItem>> _groups = [];
  String? _error;
  final Set<String> _toDelete = {};

  @override
  void initState() {
    super.initState();
    _scanDir = context.read<FileBrowserState>().currentPath;
  }

  Future<void> _scan() async {
    if (_scanDir == null) return;
    setState(() {
      _state = _ScanState.scanning;
      _progress = 0;
      _total = 0;
      _groups = [];
      _toDelete.clear();
      _error = null;
    });

    final groups = await _service.findDuplicates(
      _scanDir!,
      onProgress: (found, total) {
        if (mounted) setState(() { _progress = found; _total = total; });
      },
    );

    if (mounted) {
      setState(() {
        _groups = groups;
        _state = _ScanState.done;
        // Auto-select all but the first in each group
        for (final g in groups) {
          for (var i = 1; i < g.length; i++) {
            _toDelete.add(g[i].path);
          }
        }
      });
    }
  }

  Future<void> _deleteSelected() async {
    final paths = List<String>.from(_toDelete);
    for (final p in paths) {
      try {
        await _repo.delete(p);
      } catch (_) {}
    }
    final deleted = paths.length;
    if (mounted) {
      context.read<FileBrowserState>().refresh();
      await _scan();
      if (mounted && deleted > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Deleted $deleted duplicate${deleted > 1 ? 's' : ''}')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<PurchaseService>().isPro) {
      return const ProGateScaffold(toolName: 'Find Duplicates');
    }
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Duplicates'),
        actions: [
          if (_state == _ScanState.done && _toDelete.isNotEmpty)
            TextButton.icon(
              onPressed: _deleteSelected,
              icon: const Icon(LucideIcons.trash2, size: 18),
              label: Text('Delete ${_toDelete.length}'),
              style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error),
            ),
        ],
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    return switch (_state) {
      _ScanState.idle    => _IdleView(dir: _scanDir, onScan: _scan),
      _ScanState.scanning => _ScanningView(progress: _progress, total: _total),
      _ScanState.error   => Center(child: Text(_error ?? 'Unknown error')),
      _ScanState.done    => _groups.isEmpty
          ? _NoDupesView(onRescan: _scan)
          : _ResultsView(
              groups: _groups,
              toDelete: _toDelete,
              onToggle: (path) => setState(() {
                if (_toDelete.contains(path)) {
                  _toDelete.remove(path);
                } else {
                  _toDelete.add(path);
                }
              }),
              onRescan: _scan,
            ),
    };
  }
}

// ── Idle ──────────────────────────────────────────────────────────────────────

class _IdleView extends StatelessWidget {
  final String? dir;
  final VoidCallback onScan;
  const _IdleView({required this.dir, required this.onScan});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.copyMinus,
              size: 72, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 20),
          Text('Find Duplicates',
              style: GoogleFonts.inter(
                  fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            'Scan a folder to find files with identical content — same bytes, different names or locations.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          if (dir != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.folder, size: 16),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(dir!.split('/').last,
                        style: GoogleFonts.inter(fontSize: 13),
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onScan,
              icon: const Icon(LucideIcons.scanSearch),
              label: const Text('Start Scan'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Scanning ──────────────────────────────────────────────────────────────────

class _ScanningView extends StatelessWidget {
  final int progress;
  final int total;
  const _ScanningView({required this.progress, required this.total});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 24),
            Text('Scanning files…',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 8),
            if (total > 0)
              Text('$progress / $total files',
                  style: GoogleFonts.inter(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

// ── No duplicates ─────────────────────────────────────────────────────────────

class _NoDupesView extends StatelessWidget {
  final VoidCallback onRescan;
  const _NoDupesView({required this.onRescan});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.circleCheck,
              size: 64, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text('No duplicates found!',
              style: GoogleFonts.inter(
                  fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: onRescan,
            icon: const Icon(LucideIcons.refreshCw),
            label: const Text('Scan again'),
          ),
        ],
      ),
    );
  }
}

// ── Results ───────────────────────────────────────────────────────────────────

class _ResultsView extends StatelessWidget {
  final List<List<FileItem>> groups;
  final Set<String> toDelete;
  final void Function(String) onToggle;
  final VoidCallback onRescan;

  const _ResultsView({
    required this.groups,
    required this.toDelete,
    required this.onToggle,
    required this.onRescan,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalDupes = groups.fold(0, (s, g) => s + g.length - 1);
    return ListView(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Found $totalDupes duplicate${totalDupes > 1 ? 's' : ''} in ${groups.length} group${groups.length > 1 ? 's' : ''}.\nKeep at least one file per group.',
            style: GoogleFonts.inter(fontSize: 13),
          ),
        ),
        for (var gi = 0; gi < groups.length; gi++) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Group ${gi + 1} — ${groups[gi].length} identical files',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          ...groups[gi].asMap().entries.map((e) {
            final item = e.value;
            final isFirst = e.key == 0;
            final marked = toDelete.contains(item.path);
            return CheckboxListTile(
              value: marked,
              onChanged: (v) => onToggle(item.path),
              title: Text(item.name,
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w500, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              subtitle: Text(item.parentPath.split('/').last,
                  style: GoogleFonts.inter(fontSize: 11)),
              secondary: isFirst
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('KEEP',
                          style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    )
                  : null,
            );
          }),
        ],
        const SizedBox(height: 80),
      ],
    );
  }
}
