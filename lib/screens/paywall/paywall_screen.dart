import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';

enum PaywallTrigger { onboarding, featureTapped, limitReached, settings }

class PaywallScreen extends StatefulWidget {
  final PaywallTrigger trigger;
  const PaywallScreen({super.key, this.trigger = PaywallTrigger.featureTapped});

  /// Abre o paywall como PÁGINA INTEIRA. Antes usava showModalBottomSheet +
  /// DraggableScrollableSheet; quando a rota `/paywall` empurrava esta tela, o
  /// DraggableScrollableSheet sem andaime de bottom-sheet renderizava em branco.
  static Future<void> show(BuildContext context,
      {PaywallTrigger trigger = PaywallTrigger.featureTapped}) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PaywallScreen(trigger: trigger)),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  ProductDetails? _selected;
  bool _purchasing = false;
  bool _restoring = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  static const _benefits = [
    (LucideIcons.archiveRestore, 'Compress & extract ZIP files'),
    (LucideIcons.copyMinus,      'Find and remove duplicates'),
    (LucideIcons.penLine,        'Bulk rename files at once'),
    (LucideIcons.shield,         'No ads, ever'),
    (LucideIcons.infinity,       'All future Pro tools'),
  ];

  @override
  Widget build(BuildContext context) {
    final service = context.watch<PurchaseService>();
    final products = service.products;
    final theme = Theme.of(context);
    if (_selected == null && products.isNotEmpty) {
      _selected = _pickDefault(products);
    }
    // Página inteira (rota `/paywall`). _buildSheet já é uma Column com
    // cabeçalho + Expanded/scroll, então funciona direto no corpo do Scaffold.
    return Scaffold(
      body: SafeArea(
        child: _buildSheet(context, _scrollController, theme, service, products),
      ),
    );
  }

  // Loop explícito em vez de firstWhere(orElse:): a lista em runtime é
  // List<GooglePlayProductDetails>, e o orElse `() => products.first` tinha tipo
  // `() => ProductDetails`, que NÃO é subtipo de `() => GooglePlayProductDetails?`
  // → lançava TypeError no build (tela branca/ErrorWidget). O loop evita isso.
  ProductDetails _pickDefault(List<ProductDetails> products) {
    for (final p in products) {
      if (p.id.contains('annual') || p.id.contains('yearly')) return p;
    }
    return products.first;
  }

  Widget _buildSheet(BuildContext context, ScrollController controller,
      ThemeData theme, PurchaseService service, List<ProductDetails> products) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
          child: Row(
            children: [
              Container(
                width: 36, height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(LucideIcons.x),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHero(theme),
                const SizedBox(height: 24),
                ...(_benefits.map((b) => _Benefit(icon: b.$1, label: b.$2, theme: theme))),
                const SizedBox(height: 28),
                if (products.isEmpty)
                  _OfflineBanner(theme: theme)
                else ...[
                  ...products.map((p) => _ProductCard(
                    product: p,
                    selected: _selected?.id == p.id,
                    onSelect: () => setState(() => _selected = p),
                    theme: theme,
                  )),
                  const SizedBox(height: 20),
                  if (_selected != null &&
                      (_selected!.id.contains('annual') ||
                          _selected!.id.contains('yearly')))
                    _buildTrialTermsBox(theme, _selected),
                  _buildCtaButton(context, service),
                  const SizedBox(height: 12),
                  _buildDisclosure(theme),
                ],
                const SizedBox(height: 16),
                _buildRestoreLink(context, service),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHero(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(LucideIcons.crown, color: theme.colorScheme.primary, size: 28),
        ),
        const SizedBox(height: 16),
        Text('FileForge Pro',
            style: GoogleFonts.inter(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
          _heroSubtitle,
          style: GoogleFonts.inter(fontSize: 15, color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  String get _heroSubtitle => switch (widget.trigger) {
    PaywallTrigger.limitReached => "You've reached the free limit. Upgrade to continue.",
    PaywallTrigger.onboarding => 'Start your 7-day free trial. Cancel anytime.',
    _ => 'Supercharge your file manager — no limits, no ads.',
  };

  Widget _buildTrialTermsBox(ThemeData theme, ProductDetails? annualProduct) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.4)),
      ),
      child: Text(
        annualProduct != null
            ? '7-day free trial, then ${annualProduct.price}/year. Cancel anytime in Google Play before the trial ends.'
            : '7-day free trial. Cancel anytime before the trial ends to avoid charges.',
        style: GoogleFonts.inter(
            fontSize: 12,
            color: theme.colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w500),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildCtaButton(BuildContext context, PurchaseService service) {
    final product = _selected;
    final isTrial = product?.id.contains('annual') ?? false;
    final label = _purchasing
        ? 'Processing...'
        : isTrial
            ? 'Start 7-Day Free Trial'
            : 'Subscribe — ${product?.price ?? ''}';
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: product == null || _purchasing ? null : () => _purchase(service, product),
        child: _purchasing
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(label,
                style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16)),
      ),
    );
  }

  Widget _buildDisclosure(ThemeData theme) {
    final product = _selected;
    if (product == null) return const SizedBox.shrink();
    final isTrial = product.id.contains('annual');
    return Text(
      isTrial
          ? '7-day free trial, then ${product.price}/year. Cancel anytime in Google Play.'
          : '${product.price}. Cancel anytime in Google Play.',
      style: GoogleFonts.inter(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildRestoreLink(BuildContext context, PurchaseService service) {
    return Center(
      child: TextButton(
        onPressed: _restoring ? null : () => _restore(context, service),
        child: _restoring
            ? const SizedBox(
                width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Restore purchases'),
      ),
    );
  }

  Future<void> _purchase(PurchaseService service, ProductDetails product) async {
    setState(() => _purchasing = true);
    try {
      await service.purchase(product);
      if (mounted && service.isPro) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Purchase failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _purchasing = false);
    }
  }

  Future<void> _restore(BuildContext context, PurchaseService service) async {
    setState(() => _restoring = true);
    await service.restore();
    if (!mounted) return;
    setState(() => _restoring = false);
    if (service.isPro) {
      if (mounted) Navigator.pop(context);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No active subscription found.')),
        );
      }
    }
  }
}

class _Benefit extends StatelessWidget {
  final IconData icon;
  final String label;
  final ThemeData theme;
  const _Benefit({required this.icon, required this.label, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Text(label,
              style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14)),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductDetails product;
  final bool selected;
  final VoidCallback onSelect;
  final ThemeData theme;

  const _ProductCard({
    required this.product,
    required this.selected,
    required this.onSelect,
    required this.theme,
  });

  bool get _isAnnual => product.id.contains('annual') || product.id.contains('yearly');
  bool get _isLifetime => product.id.contains('lifetime');

  String get _planLabel {
    if (_isLifetime) return 'Lifetime';
    if (_isAnnual) return 'Annual';
    if (product.id.contains('monthly')) return 'Monthly';
    if (product.id.contains('weekly')) return 'Weekly';
    return product.title;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelect,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
          color: selected
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
              : theme.colorScheme.surface,
        ),
        child: Row(
          children: [
            Container(
              width: 20, height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10, height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(_planLabel,
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                      if (_isAnnual) ...[
                        const SizedBox(width: 8),
                        _Badge(label: 'BEST VALUE', color: theme.colorScheme.primary),
                      ],
                      if (_isLifetime) ...[
                        const SizedBox(width: 8),
                        _Badge(label: 'ONE TIME', color: const Color(0xFF059669)),
                      ],
                    ],
                  ),
                  if (_isAnnual)
                    Text('7-day free trial included',
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Text(product.price,
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
      child: Text(label,
          style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5)),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final ThemeData theme;
  const _OfflineBanner({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.wifiOff, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Connect to the internet to start your trial — all free features work offline.',
              style: GoogleFonts.inter(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
