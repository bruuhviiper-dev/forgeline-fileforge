import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/billing/purchase_service.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  int _selectedPlan = 1; // 0=weekly, 1=annual, 2=lifetime

  static const _benefits = [
    (icon: LucideIcons.archiveRestore, text: 'Compress & extract ZIP files'),
    (icon: LucideIcons.copyMinus,      text: 'Find and remove duplicates'),
    (icon: LucideIcons.penLine,        text: 'Bulk rename files at once'),
    (icon: LucideIcons.shield,         text: 'No ads, ever'),
    (icon: LucideIcons.infinity,       text: 'All future Pro tools'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PurchaseService>().addListener(_onPurchaseChanged);
    });
  }

  @override
  void dispose() {
    context.read<PurchaseService>().removeListener(_onPurchaseChanged);
    super.dispose();
  }

  void _onPurchaseChanged() {
    final purchase = context.read<PurchaseService>();
    if (!mounted) return;
    final err = purchase.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
      purchase.clearError();
    }
    if (purchase.isPro) Navigator.of(context).pop();
  }

  void _startPurchase(PurchaseService purchase) {
    final product = _selectedPlan == 2
        ? purchase.lifetimeProduct
        : purchase.subscriptionProduct;
    if (product == null) return;
    purchase.purchase(product);
  }

  String _buttonLabel() {
    switch (_selectedPlan) {
      case 0: return 'Subscribe Weekly';
      case 2: return 'Buy Lifetime Access';
      default: return 'Start 7-Day Free Trial';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final purchase = context.watch<PurchaseService>();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 200,
            leading: IconButton(
              icon: const Icon(LucideIcons.x),
              onPressed: () => Navigator.of(context).pop(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withValues(alpha: 0.7),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.crown, color: Colors.white, size: 48),
                      const SizedBox(height: 8),
                      Text('FileForge Pro',
                          style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700)),
                      Text('Supercharge your file manager',
                          style: GoogleFonts.inter(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._benefits.map((b) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(b.icon,
                                  size: 18, color: theme.colorScheme.onPrimaryContainer),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(b.text,
                                  style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500)),
                            ),
                            const Icon(LucideIcons.check,
                                size: 18, color: Colors.green),
                          ],
                        ),
                      )),
                  const SizedBox(height: 20),
                  _PlanSelector(
                    selectedIndex: _selectedPlan,
                    products: purchase.products,
                    onSelect: (i) => setState(() => _selectedPlan = i),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: (purchase.isLoading ||
                              (_selectedPlan == 2
                                  ? purchase.lifetimeProduct == null
                                  : purchase.subscriptionProduct == null))
                          ? null
                          : () => _startPurchase(purchase),
                      child: purchase.isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              _buttonLabel(),
                              style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600, fontSize: 16),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      _selectedPlan == 1
                          ? 'Cancel anytime in Google Play · No charge during trial'
                          : 'Cancel anytime in Google Play',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => purchase.restorePurchases(),
                      child: Text('Restore Purchases',
                          style: GoogleFonts.inter(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (purchase.products.isEmpty)
                    Center(
                      child: Text(
                        'Connect to internet to start trial\nAll free features work offline',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanSelector extends StatelessWidget {
  final int selectedIndex;
  final List<ProductDetails> products;
  final ValueChanged<int> onSelect;

  const _PlanSelector({
    required this.selectedIndex,
    required this.products,
    required this.onSelect,
  });

  String _priceFor(int index) {
    if (index == 2) return products.where((p) => p.id == PurchaseService.productLifetime).firstOrNull?.price ?? '—';
    return products.where((p) => p.id == PurchaseService.productPro).firstOrNull?.price ?? '—';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plans = [
      (label: 'Weekly', hint: '/week', badge: ''),
      (label: 'Annual', hint: '/year · 7-day free trial', badge: 'BEST VALUE'),
      (label: 'Lifetime', hint: ' one-time', badge: 'ONE-TIME'),
    ];

    return Column(
      children: plans.asMap().entries.map((e) {
        final i = e.key;
        final plan = e.value;
        final selected = i == selectedIndex;
        return GestureDetector(
          onTap: () => onSelect(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
              color: selected
                  ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  selected ? LucideIcons.checkCircle : LucideIcons.circle,
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.label,
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600, fontSize: 15)),
                      Text('${_priceFor(i)}${plan.hint}',
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (plan.badge.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(plan.badge,
                        style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
