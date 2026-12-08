import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';
import '../paywall/pro_gate_sheet.dart';
import 'compress_screen.dart';
import 'duplicates_screen.dart';
import 'bulk_rename_screen.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPro = context.watch<PurchaseService>().isPro;

    return Scaffold(
      appBar: AppBar(title: const Text('Tools')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!isPro) ...[
            _UpgradeBanner(theme: theme),
            const SizedBox(height: 16),
          ],
          _ToolTile(
            icon: LucideIcons.archiveRestore,
            label: 'Compress to ZIP',
            subtitle: 'Zip files and folders',
            locked: !isPro,
            onTap: () => isPro
                ? Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const CompressScreen()))
                : showProGateSheet(context),
          ),
          _ToolTile(
            icon: LucideIcons.packageOpen,
            label: 'Extract ZIP',
            subtitle: 'Long-press a .zip in the Files tab',
            locked: !isPro,
            onTap: () => isPro
                ? ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Long-press a .zip file in the Files tab and choose Extract'),
                      duration: Duration(seconds: 3),
                    ),
                  )
                : showProGateSheet(context),
          ),
          _ToolTile(
            icon: LucideIcons.copyMinus,
            label: 'Find Duplicates',
            subtitle: 'Free up storage space',
            locked: !isPro,
            onTap: () => isPro
                ? Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const DuplicatesScreen()))
                : showProGateSheet(context),
          ),
          _ToolTile(
            icon: LucideIcons.penLine,
            label: 'Bulk Rename',
            subtitle: 'Select files in Files tab first',
            locked: !isPro,
            onTap: () => isPro
                ? Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const BulkRenameScreen()))
                : showProGateSheet(context),
          ),
        ],
      ),
    );
  }
}

class _UpgradeBanner extends StatelessWidget {
  final ThemeData theme;
  const _UpgradeBanner({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withValues(alpha: 0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.crown, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Unlock Pro Tools',
                    style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15)),
                Text('ZIP, duplicates, bulk rename and more',
                    style: GoogleFonts.inter(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Theme.of(context).colorScheme.primary,
              minimumSize: const Size(80, 36),
              textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            onPressed: () => context.push('/paywall'),
            child: const Text('Upgrade'),
          ),
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool locked;
  final VoidCallback? onTap;

  const _ToolTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.locked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: theme.colorScheme.onPrimaryContainer, size: 22),
        ),
        title: Text(label,
            style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14)),
        subtitle: Text(subtitle,
            style: GoogleFonts.inter(
                fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
        trailing: locked
            ? Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('PRO',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary)),
              )
            : const Icon(LucideIcons.chevronRight, size: 18),
        onTap: onTap,
      ),
    );
  }
}
