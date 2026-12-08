import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';
import '../../data/services/pro_tools_service.dart';
import '../../data/services/storage_service.dart';
import '../../screens/home/file_browser_state.dart';
import '../paywall/pro_gate_scaffold.dart';

class CompressScreen extends StatefulWidget {
  /// Paths to compress. If null, uses FileBrowserState selected items.
  final List<String>? initialPaths;

  const CompressScreen({super.key, this.initialPaths});

  @override
  State<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends State<CompressScreen> {
  late List<String> _paths;
  late TextEditingController _nameCtrl;
  String? _outputDir;
  bool _running = false;
  String? _error;
  bool _done = false;
  final _service = ProToolsService();

  @override
  void initState() {
    super.initState();
    final browser = context.read<FileBrowserState>();
    _paths = widget.initialPaths ??
        (browser.selected.isNotEmpty
            ? browser.selected.toList()
            : browser.items.map((i) => i.path).toList());
    _outputDir = browser.currentPath ?? StorageService.internalRoot;
    _nameCtrl = TextEditingController(text: 'archive');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String get _outputPath => '$_outputDir/${_nameCtrl.text.trim()}.zip';

  Future<void> _run() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter a name for the ZIP file');
      return;
    }
    if (_paths.isEmpty) {
      setState(() => _error = 'Nothing to compress');
      return;
    }
    if (await File(_outputPath).exists()) {
      setState(() => _error = 'A file with this name already exists');
      return;
    }
    setState(() { _running = true; _error = null; });
    final err = await _service.compressToZip(_paths, _outputPath);
    if (!mounted) return;
    setState(() { _running = false; });
    if (err != null) {
      setState(() => _error = err);
    } else {
      setState(() => _done = true);
      context.read<FileBrowserState>()
        ..clearSelection()
        ..refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<PurchaseService>().isPro) {
      return const ProGateScaffold(toolName: 'Compress to ZIP');
    }
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Compress to ZIP')),
      body: _done ? _SuccessView(outputPath: _outputPath) : _buildForm(theme),
      bottomNavigationBar: _done
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _running ? null : _run,
                  icon: _running
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(LucideIcons.archiveRestore),
                  label: Text(_running ? 'Compressing…' : 'Create ZIP'),
                ),
              ),
            ),
    );
  }

  Widget _buildForm(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionLabel('ZIP name'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'archive',
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text('.zip',
                style: GoogleFonts.inter(
                    fontSize: 14, color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
        const SizedBox(height: 20),
        _SectionLabel('Files to compress (${_paths.length})'),
        const SizedBox(height: 8),
        ..._paths.map((p) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                FileSystemEntity.isDirectorySync(p)
                    ? LucideIcons.folder
                    : StorageService.iconForExtension(
                        p.split('.').last.toLowerCase()),
                color: theme.colorScheme.onSurfaceVariant,
              ),
              title: Text(p.split('/').last,
                  style: GoogleFonts.inter(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            )),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style: GoogleFonts.inter(
                  color: theme.colorScheme.error, fontSize: 13)),
        ],
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  final String outputPath;
  const _SuccessView({required this.outputPath});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.circleCheck,
                size: 64, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text('ZIP created!',
                style: GoogleFonts.inter(
                    fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(outputPath.split('/').last,
                style: GoogleFonts.inter(fontSize: 13),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13));
}
