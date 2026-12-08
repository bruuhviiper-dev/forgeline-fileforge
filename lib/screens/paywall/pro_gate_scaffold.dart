import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class ProGateScaffold extends StatelessWidget {
  final String toolName;

  const ProGateScaffold({super.key, required this.toolName});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(toolName)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withValues(alpha: 0.7),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.crown, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 20),
              Text(
                'Pro Feature',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700, fontSize: 20),
              ),
              const SizedBox(height: 8),
              Text(
                'Upgrade to FileForge Pro to use $toolName',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => context.push('/paywall'),
                  icon: const Icon(LucideIcons.crown, size: 18),
                  label: Text(
                    'Upgrade to Pro',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
