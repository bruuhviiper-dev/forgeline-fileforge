import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/billing/purchase_service.dart';
import '../../core/common/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();
    final purchase = context.watch<PurchaseService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          if (!purchase.isPro) ...[
            _ProBanner(theme: theme, onTap: () => context.push('/paywall')),
            const Divider(height: 1),
          ],
          _SectionHeader('Appearance'),
          _ThemeTile(appState: appState),
          const Divider(height: 1),
          _SectionHeader('Account'),
          ListTile(
            leading: const Icon(LucideIcons.crown),
            title: Text(
              purchase.isPro ? 'FileForge Pro' : 'Upgrade to Pro',
              style: GoogleFonts.inter(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              purchase.isPro ? 'All features unlocked' : 'Zip, duplicates, bulk rename',
              style: GoogleFonts.inter(fontSize: 12),
            ),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: purchase.isPro ? null : () => context.push('/paywall'),
          ),
          ListTile(
            leading: const Icon(LucideIcons.refreshCw),
            title: Text('Restore Purchases',
                style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
            onTap: () async {
              await purchase.restorePurchases();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(purchase.isPro
                      ? 'Purchases restored!'
                      : 'No active subscription found'),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
          ),
          const Divider(height: 1),
          _SectionHeader('More from Forgeline'),
          _MoreAppsSection(),
          const Divider(height: 1),
          _SectionHeader('Support'),
          ListTile(
            leading: const Icon(LucideIcons.shieldCheck),
            title: Text('Privacy Policy',
                style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
            onTap: () => launchUrl(Uri.parse(
                'https://bruuhviiper-dev.github.io/politicas/fileforge-privacy-policy.html')),
          ),
          ListTile(
            leading: const Icon(LucideIcons.fileText),
            title: Text('Terms of Service',
                style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
            onTap: () => launchUrl(Uri.parse(
                'https://bruuhviiper-dev.github.io/politicas/fileforge-terms.html')),
          ),
          ListTile(
            leading: const Icon(LucideIcons.star),
            title: Text('Rate FileForge',
                style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
            onTap: () => launchUrl(Uri.parse(
                'https://play.google.com/store/apps/details?id=com.forgelinelabs.fileforge')),
          ),
          const SizedBox(height: 32),
          Center(
            child: Text(
              'FileForge v1.0.0 · Forgeline Labs',
              style: GoogleFonts.inter(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _ProBanner extends StatelessWidget {
  final ThemeData theme;
  final VoidCallback onTap;
  const _ProBanner({required this.theme, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.primary.withValues(alpha: 0.75),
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
                  Text('Go Pro',
                      style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                  Text('Unlock all tools and features',
                      style: GoogleFonts.inter(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12)),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  final AppState appState;
  const _ThemeTile({required this.appState});

  @override
  Widget build(BuildContext context) {
    final labels = {
      ThemeMode.system: 'System default',
      ThemeMode.light: 'Light',
      ThemeMode.dark: 'Dark',
    };
    return ListTile(
      leading: const Icon(LucideIcons.sun),
      title: Text('Theme', style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<ThemeMode>(
          value: appState.themeMode,
          onChanged: (m) {
            if (m != null) appState.setThemeMode(m);
          },
          items: ThemeMode.values
              .map((m) => DropdownMenuItem(
                    value: m,
                    child: Text(labels[m]!,
                        style: GoogleFonts.inter(fontSize: 13)),
                  ))
              .toList(),
        ),
      ),
    );
  }
}

class _MoreAppsSection extends StatelessWidget {
  static const _apps = [
    (
      name: 'ScanForge',
      sub: 'PDF Scanner & OCR',
      icon: LucideIcons.scanLine,
      pkg: 'com.forgelinelabs.scanforge',
    ),
    (
      name: 'PDFForge',
      sub: 'PDF Reader & Editor',
      icon: LucideIcons.fileText,
      pkg: 'com.forgelinelabs.pdfforge',
    ),
    (
      name: 'QRForge',
      sub: 'QR Code Scanner & Generator',
      icon: LucideIcons.qrCode,
      pkg: 'com.forgelinelabs.qrforge',
    ),
    (
      name: 'SignForge',
      sub: 'Document Signing & PDF Signer',
      icon: LucideIcons.penLine,
      pkg: 'com.forgelinelabs.signforge',
    ),
  ];

  const _MoreAppsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _apps
          .map((a) => ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(a.icon,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                title: Text(a.name,
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14)),
                subtitle: Text(a.sub,
                    style: GoogleFonts.inter(fontSize: 12)),
                trailing: const Icon(LucideIcons.externalLink, size: 16),
                onTap: () => launchUrl(Uri.parse(
                    'https://play.google.com/store/apps/details?id=${a.pkg}')),
              ))
          .toList(),
    );
  }
}
