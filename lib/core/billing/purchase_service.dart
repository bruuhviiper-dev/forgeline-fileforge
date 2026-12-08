import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_review/in_app_review.dart';
import 'entitlement.dart';

class PurchaseService extends ChangeNotifier {
  static const String productPro      = 'fileforge_pro';
  static const String productLifetime = 'fileforge_pro_lifetime';

  Entitlement _entitlement = const Entitlement.free();
  Entitlement get entitlement => _entitlement;
  bool get isPro => _entitlement.isPro;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<ProductDetails> _products = [];
  List<ProductDetails> get products => _products;

  ProductDetails? get subscriptionProduct =>
      _products.where((p) => p.id == productPro).firstOrNull;
  ProductDetails? get lifetimeProduct =>
      _products.where((p) => p.id == productLifetime).firstOrNull;

  StreamSubscription<List<PurchaseDetails>>? _sub;

  Future<void> init() async {
    _entitlement = await Entitlement.fromCache();
    notifyListeners();

    _sub = InAppPurchase.instance.purchaseStream.listen(_onPurchaseUpdate);
    await _loadProducts();
    await InAppPurchase.instance.restorePurchases();
  }

  Future<void> _loadProducts() async {
    final res = await InAppPurchase.instance
        .queryProductDetails({productPro, productLifetime});
    _products = res.productDetails;
    notifyListeners();
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchases) {
    for (final p in purchases) {
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _grantPro(p.productID);
          if (p.pendingCompletePurchase) {
            InAppPurchase.instance.completePurchase(p);
          }
          _isLoading = false;
        case PurchaseStatus.error:
          _errorMessage = p.error?.message ?? 'Purchase failed. Please try again.';
          _isLoading = false;
          if (kDebugMode) print('[PurchaseService] error: ${p.error}');
        case PurchaseStatus.canceled:
          _isLoading = false;
        case PurchaseStatus.pending:
          break;
      }
    }
    notifyListeners();
  }

  void _grantPro(String productId) {
    final src = productId == productLifetime
        ? EntitlementSource.lifetime
        : EntitlementSource.subscription;
    _entitlement = Entitlement.pro(source: src);
    _entitlement.persist();
    _maybeRequestReview();
    notifyListeners();
  }

  Future<void> _maybeRequestReview() async {
    final review = InAppReview.instance;
    if (await review.isAvailable()) {
      review.requestReview();
    }
  }

  Future<void> purchase(ProductDetails product) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final param = PurchaseParam(productDetails: product);
      await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> restore() => InAppPurchase.instance.restorePurchases();
  Future<void> restorePurchases() => restore();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
