import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart' show Share, XFile;
import '../../../core/billing/purchase_service.dart';
import '../../../data/models/file_item.dart';
import '../file_browser_state.dart';
import '../../tools/extract_screen.dart';

Future<void> showFileActionSheet({
  required BuildContext context,
  required FileItem item,
  required FileBrowserState state,
}) {
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _FileActionSheet(item: item, state: state),
  );
}

class _FileActionSheet extends StatelessWidget {
  final FileItem item;
  final FileBrowserState state;

  const _FileActionSheet({required this.item, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(
                  item.isDirectory
                      ? LucideIcons.folder
                      : LucideIcons.file,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name,
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600, fontSize: 15),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      if (!item.isDirectory)
                        Text(item.formattedSize,
                            style: GoogleFonts.inter(
                                fontSize: 12,
                                color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 20),
          if (!item.isDirectory)
            _ActionTile(
              icon: LucideIcons.externalLink,
              label: 'Open with…',
              onTap: () async {
                Navigator.pop(context);
                final err = await state.openFile(item.path);
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(err)));
                }
              },
            ),
          if (!item.isDirectory)
            _ActionTile(
              icon: LucideIcons.share2,
              label: 'Share',
              onTap: () {
                Navigator.pop(context);
                Share.shareXFiles([XFile(item.path)]);
              },
            ),
          _ActionTile(
            icon: LucideIcons.copy,
            label: 'Copy',
            onTap: () {
              Navigator.pop(context);
              state.copyToClipboard([item.path]);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Copied — navigate to destination and tap Paste'),
                    duration: Duration(seconds: 2)),
              );
            },
          ),
          _ActionTile(
            icon: LucideIcons.scissors,
            label: 'Cut',
            onTap: () {
              Navigator.pop(context);
              state.cutToClipboard([item.path]);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Cut — navigate to destination and tap Paste'),
                    duration: Duration(seconds: 2)),
              );
            },
          ),
          if (!item.isDirectory && item.extension == 'zip') ...[
            Builder(builder: (ctx) {
              final isPro = ctx.read<PurchaseService>().isPro;
              return _ActionTile(
                icon: LucideIcons.packageOpen,
                label: isPro ? 'Extract ZIP' : 'Extract ZIP (Pro)',
                onTap: () {
                  Navigator.pop(context);
                  if (isPro) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExtractScreen(zipPath: item.path),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Upgrade to Pro to extract ZIP files')),
                    );
                  }
                },
              );
            }),
          ],
          _ActionTile(
            icon: LucideIcons.penLine,
            label: 'Rename',
            onTap: () {
              Navigator.pop(context);
              _showRenameDialog(context, item, state);
            },
          ),
          _ActionTile(
            icon: LucideIcons.trash2,
            label: 'Delete',
            color: theme.colorScheme.error,
            onTap: () {
              Navigator.pop(context);
              _showDeleteConfirm(context, item, state);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return ListTile(
      leading: Icon(icon, color: c, size: 22),
      title: Text(label,
          style: GoogleFonts.inter(
              color: c, fontWeight: FontWeight.w500, fontSize: 14)),
      onTap: onTap,
    );
  }
}

void _showRenameDialog(
    BuildContext context, FileItem item, FileBrowserState state) {
  final ctrl = TextEditingController(text: item.name);
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Rename'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'New name',
        ),
        onSubmitted: (_) => _doRename(ctx, item, ctrl.text.trim(), state),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
            onPressed: () => _doRename(ctx, item, ctrl.text.trim(), state),
            child: const Text('Rename')),
      ],
    ),
  );
}

Future<void> _doRename(BuildContext context, FileItem item, String newName,
    FileBrowserState state) async {
  if (newName.isEmpty || newName == item.name) {
    Navigator.pop(context);
    return;
  }
  final err = await state.renameItem(item, newName);
  if (context.mounted) Navigator.pop(context);
  if (err != null && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(err)));
  }
}

void _showDeleteConfirm(
    BuildContext context, FileItem item, FileBrowserState state) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete'),
      content: Text(
          'Delete "${item.name}"? This cannot be undone.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error),
          onPressed: () async {
            Navigator.pop(ctx);
            final err = await state.deleteItem(item);
            if (err != null && context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(err)));
            }
          },
          child: const Text('Delete'),
        ),
      ],
    ),
  );
}
