import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';
import '../../data/services/pro_tools_service.dart';
import '../../screens/home/file_browser_state.dart';
import '../paywall/pro_gate_scaffold.dart';

class ExtractScreen extends StatefulWidget {
  final String zipPath;
  const ExtractScreen({super.key, required this.zipPath});

  @override
  State<ExtractScreen> createState() => _ExtractScreenState();
}

class _ExtractScreenState extends State<ExtractScreen> {
  late TextEditingController _dirCtrl;
  bool _running = false;
  String? _error;
  bool _done = false;
  final _service = ProToolsService();

  @override
  void initState() {
    super.initState();
    final parent = widget.zipPath.substring(0, widget.zipPath.lastIndexOf('/'));
    final zipName = widget.zipPath.split('/').last.replaceAll('.zip', '');
    _dirCtrl = TextEditingController(text: '$parent/$zipName');
  }

  @override
  void dispose() {
    _dirCtrl.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final outDir = _dirCtrl.text.trim();
    if (outDir.isEmpty) {
      setState(() => _error = 'Enter a destination folder');
      return;
    }
    setState(() { _running = true; _error = null; });
    final err = await _service.extractZip(widget.zipPath, outDir);
    if (!mounted) return;
    setState(() { _running = false; });
    if (err != null) {
      setState(() => _error = err);
    } else {
      setState(() => _done = true);
      context.read<FileBrowserState>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<PurchaseService>().isPro) {
      return const ProGateScaffold(toolName: 'Extract ZIP');
    }
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Extract ZIP')),
      body: _done ? _SuccessView(outputDir: _dirCtrl.text) : _buildForm(theme),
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
                      : const Icon(LucideIcons.packageOpen),
                  label: Text(_running ? 'Extracting…' : 'Extract'),
                ),
              ),
            ),
    );
  }

  Widget _buildForm(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(LucideIcons.archiveRestore,
                color: theme.colorScheme.primary),
          ),
          title: Text(widget.zipPath.split('/').last,
              style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          subtitle: Text(
            _formatSize(File(widget.zipPath).statSync().size),
            style: GoogleFonts.inter(fontSize: 12),
          ),
        ),
        const SizedBox(height: 20),
        Text('Extract to',
            style: GoogleFonts.inter(
                fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 8),
        TextField(
          controller: _dirCtrl,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: '/storage/emulated/0/...',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style: GoogleFonts.inter(
                  color: theme.colorScheme.error, fontSize: 13)),
        ],
      ],
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _SuccessView extends StatelessWidget {
  final String outputDir;
  const _SuccessView({required this.outputDir});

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
            Text('Extracted!',
                style: GoogleFonts.inter(
                    fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(outputDir,
                style: GoogleFonts.inter(fontSize: 12),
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
