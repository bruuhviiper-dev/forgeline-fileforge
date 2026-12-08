import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';
import '../../data/services/storage_service.dart';
import '../tools/compress_screen.dart';
import '../tools/bulk_rename_screen.dart';
import 'file_browser_state.dart';
import 'widgets/breadcrumb_bar.dart';
import 'widgets/file_action_sheet.dart';
import 'widgets/file_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FileBrowserState>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final browser = context.watch<FileBrowserState>();

    return PopScope(
      canPop: browser.isAtRoot && !browser.isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (browser.isSelecting) {
            browser.clearSelection();
          } else if (!browser.isAtRoot) {
            browser.navigateUp();
          }
        }
      },
      child: Scaffold(
        appBar: _buildAppBar(context, browser),
        body: _buildBody(context, browser),
        floatingActionButton: _buildFab(context, browser),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext context, FileBrowserState browser) {
    if (browser.isSelecting) {
      return AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.x),
          onPressed: browser.clearSelection,
        ),
        title: Text(
          '${browser.selected.length} selected',
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.share2),
            tooltip: 'Share selected',
            onPressed: () async {
              final err = await browser.shareSelected();
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(err)));
              }
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.copy),
            tooltip: 'Copy',
            onPressed: () => browser.copyToClipboard(browser.selected.toList()),
          ),
          IconButton(
            icon: const Icon(LucideIcons.scissors),
            tooltip: 'Cut',
            onPressed: () => browser.cutToClipboard(browser.selected.toList()),
          ),
          if (context.read<PurchaseService>().isPro) ...[
            IconButton(
              icon: const Icon(LucideIcons.archiveRestore),
              tooltip: 'Compress to ZIP',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CompressScreen()),
              ),
            ),
            IconButton(
              icon: const Icon(LucideIcons.penLine),
              tooltip: 'Bulk Rename',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BulkRenameScreen()),
              ),
            ),
          ],
          IconButton(
            icon: const Icon(LucideIcons.checkSquare),
            tooltip: 'Select all',
            onPressed: browser.selectAll,
          ),
          IconButton(
            icon: const Icon(LucideIcons.trash2),
            tooltip: 'Delete selected',
            onPressed: () => _confirmDeleteSelected(context, browser),
          ),
        ],
        bottom: browser.pathStack.isNotEmpty
            ? PreferredSize(
                preferredSize: const Size.fromHeight(40),
                child: BreadcrumbBar(
                  pathStack: browser.pathStack,
                  onSegmentTap: (i) => _navigateToIndex(browser, i),
                ),
              )
            : null,
      );
    }

    return AppBar(
      leading: !browser.isAtRoot
          ? IconButton(
              icon: const Icon(LucideIcons.arrowLeft),
              onPressed: browser.navigateUp,
            )
          : null,
      title: Text(
        browser.currentPath == null
            ? 'FileForge'
            : browser.currentPath == StorageService.internalRoot
                ? 'Internal Storage'
                : browser.currentPath!.split('/').last,
        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
      ),
      actions: [
        IconButton(
          icon: const Icon(LucideIcons.arrowUpDown),
          tooltip: 'Sort',
          onPressed: () => _showSortSheet(context, browser),
        ),
        if (browser.currentPath != null)
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: 'Refresh',
            onPressed: browser.refresh,
          ),
      ],
      bottom: browser.pathStack.isNotEmpty
          ? PreferredSize(
              preferredSize: const Size.fromHeight(40),
              child: BreadcrumbBar(
                pathStack: browser.pathStack,
                onSegmentTap: (i) => _navigateToIndex(browser, i),
              ),
            )
          : null,
    );
  }

  Widget _buildBody(BuildContext context, FileBrowserState browser) {
    if (!browser.permissionChecked) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!browser.hasPermission) {
      return _PermissionView(onRequest: browser.requestPermission);
    }
    if (browser.currentPath == null) {
      return _RootView(onLocationTap: browser.navigateTo);
    }
    if (browser.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (browser.error != null) {
      return _ErrorView(message: browser.error!, onRetry: browser.refresh);
    }

    return Column(
      children: [
        if (browser.hasClipboard)
          _ClipboardBar(browser: browser, onPaste: () => _doPaste(context, browser)),
        Expanded(
          child: browser.items.isEmpty
              ? _EmptyFolderView()
              : RefreshIndicator(
                  onRefresh: browser.refresh,
                  child: ListView.separated(
                    itemCount: browser.items.length,
                    separatorBuilder: (ctx, i) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (ctx, i) {
                      final item = browser.items[i];
                      final isCut = browser.clipboard?.isCut == true &&
                          browser.clipboard!.paths.contains(item.path);
                      final selected = browser.selected.contains(item.path);
                      return FileTile(
                        key: ValueKey(item.path),
                        item: item,
                        selected: selected,
                        isSelecting: browser.isSelecting,
                        isCut: isCut,
                        onTap: () {
                          if (browser.isSelecting) {
                            browser.toggleSelect(item.path);
                          } else if (item.isDirectory) {
                            browser.navigateTo(item.path);
                          } else {
                            _openFile(context, browser, item.path);
                          }
                        },
                        onLongPress: () => browser.toggleSelect(item.path),
                        onMenuTap: () => showFileActionSheet(
                          context: context,
                          item: item,
                          state: browser,
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _openFile(
      BuildContext context, FileBrowserState browser, String path) async {
    final err = await browser.openFile(path);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _doPaste(BuildContext context, FileBrowserState browser) async {
    final entry = browser.clipboard!;
    final count = entry.count;
    final verb = entry.isCut ? 'Move' : 'Copy';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$verb here'),
        content: Text(
            '$verb $count item${count > 1 ? 's' : ''} to "${browser.currentPath!.split('/').last}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(verb)),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final err = await browser.paste();
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Widget? _buildFab(BuildContext context, FileBrowserState browser) {
    if (!browser.hasPermission || browser.currentPath == null || browser.isSelecting) {
      return null;
    }
    if (browser.hasClipboard) {
      return FloatingActionButton.extended(
        onPressed: () => _doPaste(context, browser),
        icon: const Icon(LucideIcons.clipboard),
        label: Text('Paste ${browser.clipboard!.count} item${browser.clipboard!.count > 1 ? 's' : ''}'),
      );
    }
    return FloatingActionButton.extended(
      onPressed: () => _showNewFolderDialog(context, browser),
      icon: const Icon(LucideIcons.folderPlus),
      label: const Text('New Folder'),
    );
  }

  void _navigateToIndex(FileBrowserState browser, int index) {
    final target = browser.pathStack[index];
    while (!browser.isAtRoot && browser.currentPath != target) {
      browser.navigateUp();
    }
  }

  void _showSortSheet(BuildContext context, FileBrowserState browser) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SortSheet(browser: browser),
    );
  }

  void _showNewFolderDialog(BuildContext context, FileBrowserState browser) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Folder'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Folder name',
          ),
          onSubmitted: (_) => _doCreateFolder(ctx, ctrl.text.trim(), browser),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => _doCreateFolder(ctx, ctrl.text.trim(), browser),
              child: const Text('Create')),
        ],
      ),
    );
  }

  Future<void> _doCreateFolder(
      BuildContext context, String name, FileBrowserState browser) async {
    if (name.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final err = await browser.createFolder(name);
    if (context.mounted) Navigator.pop(context);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    }
  }

  void _confirmDeleteSelected(BuildContext context, FileBrowserState browser) {
    final count = browser.selected.length;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete'),
        content: Text('Delete $count item${count > 1 ? 's' : ''}? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await browser.deleteSelected();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ── Clipboard bar ─────────────────────────────────────────────────────────────

class _ClipboardBar extends StatelessWidget {
  final FileBrowserState browser;
  final VoidCallback onPaste;
  const _ClipboardBar({required this.browser, required this.onPaste});

  @override
  Widget build(BuildContext context) {
    final entry = browser.clipboard!;
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: colorScheme.primaryContainer,
      child: Row(
        children: [
          Icon(
            entry.isCut ? LucideIcons.scissors : LucideIcons.copy,
            size: 16,
            color: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${entry.count} item${entry.count > 1 ? 's' : ''} ready to ${entry.isCut ? 'move' : 'copy'}',
              style: GoogleFonts.inter(
                  fontSize: 13, color: colorScheme.onPrimaryContainer),
            ),
          ),
          TextButton(
            onPressed: browser.clearClipboard,
            style: TextButton.styleFrom(
                foregroundColor: colorScheme.onPrimaryContainer),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

// ── Root location picker ──────────────────────────────────────────────────────

class _RootView extends StatelessWidget {
  final void Function(String) onLocationTap;
  const _RootView({required this.onLocationTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Storage',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        ...StorageService.rootLocations.map((loc) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(loc.icon, color: colorScheme.onPrimaryContainer, size: 22),
                ),
                title: Text(loc.name,
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => onLocationTap(loc.path),
              ),
            )),
      ],
    );
  }
}

// ── Permission view ───────────────────────────────────────────────────────────

class _PermissionView extends StatelessWidget {
  final Future<void> Function() onRequest;
  const _PermissionView({required this.onRequest});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.folderOpen,
                size: 64, color: colorScheme.primary),
            const SizedBox(height: 20),
            Text(
              'Storage access needed',
              style: GoogleFonts.inter(
                  fontSize: 20, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'FileForge needs access to your files to browse, manage, and organize them. All processing happens on your device.',
              style: GoogleFonts.inter(
                  fontSize: 14, color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRequest,
                icon: const Icon(LucideIcons.shieldCheck),
                label: const Text('Allow Access'),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: StorageService.openSettings,
              child: const Text('Open App Settings'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty folder ──────────────────────────────────────────────────────────────

class _EmptyFolderView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.folderOpen,
              size: 56,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text('Empty folder',
              style: GoogleFonts.inter(
                  fontSize: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ── Error view ────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.alertCircle,
                size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text('Could not read this folder',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: 8),
            Text(message,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.refreshCw),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sort sheet ────────────────────────────────────────────────────────────────

class _SortSheet extends StatelessWidget {
  final FileBrowserState browser;
  const _SortSheet({required this.browser});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text('Sort by',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600, fontSize: 16)),
          ),
          ...SortMode.values.map((mode) {
            final labels = {
              SortMode.name: 'Name',
              SortMode.size: 'Size',
              SortMode.date: 'Date modified',
            };
            final icons = {
              SortMode.name: LucideIcons.caseSensitive,
              SortMode.size: LucideIcons.hardDrive,
              SortMode.date: LucideIcons.clock,
            };
            final selected = browser.sortMode == mode;
            return ListTile(
              leading: Icon(icons[mode]),
              title: Text(labels[mode]!,
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              trailing: selected
                  ? Icon(
                      browser.sortAscending
                          ? LucideIcons.arrowUp
                          : LucideIcons.arrowDown,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              selected: selected,
              onTap: () {
                final ascending =
                    selected ? !browser.sortAscending : true;
                browser.setSortMode(mode, ascending: ascending);
                Navigator.pop(context);
              },
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
