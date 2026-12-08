import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';
import '../../data/models/file_item.dart';
import '../../data/services/pro_tools_service.dart';
import '../../screens/home/file_browser_state.dart';
import '../paywall/pro_gate_scaffold.dart';

class BulkRenameScreen extends StatefulWidget {
  const BulkRenameScreen({super.key});

  @override
  State<BulkRenameScreen> createState() => _BulkRenameScreenState();
}

class _BulkRenameScreenState extends State<BulkRenameScreen> {
  final _prefixCtrl  = TextEditingController();
  final _suffixCtrl  = TextEditingController();
  final _startCtrl   = TextEditingController(text: '1');

  bool _useSequence = false;
  int _digits = 2;

  late List<FileItem> _items;
  List<String> _previews = [];
  bool _running = false;
  bool _done = false;
  String? _error;

  final _service = ProToolsService();

  @override
  void initState() {
    super.initState();
    final browser = context.read<FileBrowserState>();
    _items = browser.selected.isNotEmpty
        ? browser.items
            .where((i) => browser.selected.contains(i.path))
            .toList()
        : browser.items;
    _updatePreview();

    _prefixCtrl.addListener(_updatePreview);
    _suffixCtrl.addListener(_updatePreview);
    _startCtrl.addListener(_updatePreview);
  }

  @override
  void dispose() {
    _prefixCtrl.dispose();
    _suffixCtrl.dispose();
    _startCtrl.dispose();
    super.dispose();
  }

  void _updatePreview() {
    setState(() {
      _previews = _service.previewBulkRename(_items, _buildOptions());
    });
  }

  BulkRenameOptions _buildOptions() => BulkRenameOptions(
        prefix: _prefixCtrl.text.isEmpty ? null : _prefixCtrl.text,
        suffix: _suffixCtrl.text.isEmpty ? null : _suffixCtrl.text,
        useSequence: _useSequence,
        startNumber: int.tryParse(_startCtrl.text) ?? 1,
        digits: _digits,
      );

  Future<void> _apply() async {
    if (_items.isEmpty) return;
    setState(() { _running = true; _error = null; });
    final err = await _service.bulkRename(_items, _buildOptions());
    if (mounted) {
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
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<PurchaseService>().isPro) {
      return const ProGateScaffold(toolName: 'Bulk Rename');
    }
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Bulk Rename')),
      body: _done ? _SuccessView(count: _items.length) : _buildContent(theme),
      bottomNavigationBar: _done
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: (_running || _items.isEmpty) ? null : _apply,
                  icon: _running
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(LucideIcons.penLine),
                  label: Text(
                      _running ? 'Renaming…' : 'Rename ${_items.length} files'),
                ),
              ),
            ),
    );
  }

  Widget _buildContent(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Options
        Text('Pattern',
            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _prefixCtrl,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Prefix',
                hintText: 'e.g. vacation_',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _suffixCtrl,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Suffix',
                hintText: 'e.g. _2026',
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _useSequence,
          title: Text('Replace names with sequence',
              style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
          subtitle: Text('Files become prefix+number+suffix',
              style: GoogleFonts.inter(fontSize: 12)),
          onChanged: (v) {
            setState(() { _useSequence = v; });
            _updatePreview();
          },
        ),
        if (_useSequence) ...[
          Row(children: [
            Expanded(
              child: TextField(
                controller: _startCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Start number',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InputDecorator(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Digits',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _digits,
                    isDense: true,
                    items: [1, 2, 3, 4]
                        .map((d) => DropdownMenuItem(
                            value: d, child: Text('$d (${_padExample(d)})')))
                        .toList(),
                    onChanged: (d) {
                      if (d != null) {
                        setState(() { _digits = d; });
                        _updatePreview();
                      }
                    },
                  ),
                ),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 20),
        // Preview
        Text('Preview (${_items.length} files)',
            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 8),
        ..._items.asMap().entries.map((e) {
          final i = e.key;
          final item = e.value;
          final newName = i < _previews.length ? _previews[i] : item.name;
          final changed = newName != item.name;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(item.name,
                      style: GoogleFonts.inter(fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                if (changed) ...[
                  const SizedBox(width: 6),
                  Icon(LucideIcons.arrowRight,
                      size: 14, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(newName,
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                ] else
                  Expanded(
                    child: Text('(unchanged)',
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant)),
                  ),
              ],
            ),
          );
        }),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!,
              style: GoogleFonts.inter(
                  color: theme.colorScheme.error, fontSize: 13)),
        ],
        const SizedBox(height: 80),
      ],
    );
  }

  String _padExample(int d) => '1'.padLeft(d, '0');
}

class _SuccessView extends StatelessWidget {
  final int count;
  const _SuccessView({required this.count});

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
            Text('$count file${count > 1 ? 's' : ''} renamed!',
                style: GoogleFonts.inter(
                    fontSize: 20, fontWeight: FontWeight.w600)),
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
