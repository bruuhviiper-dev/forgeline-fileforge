import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

Future<void> showProGateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _ProGateSheet(
      onUpgrade: () {
        Navigator.of(ctx).pop();
        context.push('/paywall');
      },
    ),
  );
}

class _ProGateSheet extends StatelessWidget {
  final VoidCallback onUpgrade;

  static const _bullets = [
    (icon: LucideIcons.archiveRestore, text: 'Compress & extract ZIP files'),
    (icon: LucideIcons.copyMinus,      text: 'Find and remove duplicate files'),
    (icon: LucideIcons.penLine,        text: 'Bulk rename files at once'),
  ];

  const _ProGateSheet({required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: 0.7),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.crown, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              'FileForge Pro',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const SizedBox(height: 4),
            Text(
              'Unlock all Pro tools with one upgrade',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            ..._bullets.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(b.icon,
                            size: 16, color: theme.colorScheme.onPrimaryContainer),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        b.text,
                        style: GoogleFonts.inter(
                            fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: onUpgrade,
                icon: const Icon(LucideIcons.crown, size: 18),
                label: Text(
                  'Upgrade to Pro',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
