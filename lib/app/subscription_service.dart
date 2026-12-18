import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SubscriptionService extends ChangeNotifier {
  static const String weeklyProductId = 'krakion.trivia.weekly';
  static const String _kIsPremium = 'krakio_is_premium_v2';

  final SharedPreferences _prefs;
  InAppPurchase? _iapInstance;
  InAppPurchase get _iap => _iapInstance ??= InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? _weeklyProduct;
  bool _isPremium = false;
  bool _isLoading = false;
  bool _storeAvailable = false;
  String? _errorMessage;

  SubscriptionService(this._prefs) {
    _isPremium = _prefs.getBool(_kIsPremium) ?? false;
  }

  bool get isPremium => _isPremium;
  bool get isLoading => _isLoading;
  bool get storeAvailable => _storeAvailable;
  ProductDetails? get weeklyProduct => _weeklyProduct;
  String? get errorMessage => _errorMessage;

  String get weeklyPriceLabel =>
      _weeklyProduct != null ? '${_weeklyProduct!.price}/week' : r'$9.99/week';

  Future<void> initialize() async {
    try {
      _storeAvailable = await _iap.isAvailable();
      if (!_storeAvailable) return;

      _sub = _iap.purchaseStream.listen(
        _onPurchasesUpdated,
        onError: (Object err) {
          _errorMessage = err.toString();
          _isLoading = false;
          notifyListeners();
        },
      );

      final response = await _iap.queryProductDetails({weeklyProductId});
      if (response.productDetails.isNotEmpty) {
        _weeklyProduct = response.productDetails.first;
        notifyListeners();
      }
    } catch (_) {
      // Gracefully handle unavailable StoreKit in unit tests or offline CI.
    }
  }

  Future<void> buyWeekly() async {
    _errorMessage = null;
    if (!_storeAvailable) {
      _errorMessage = 'App Store is unavailable on this device.';
      notifyListeners();
      return;
    }

    if (_weeklyProduct == null) {
      final response = await _iap.queryProductDetails({weeklyProductId});
      if (response.productDetails.isNotEmpty) {
        _weeklyProduct = response.productDetails.first;
      }
    }

    final product = _weeklyProduct;
    if (product == null) {
      _errorMessage =
          'Subscription product "$weeklyProductId" not found in App Store Connect.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();
    final param = PurchaseParam(productDetails: product);
    await _iap.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases() async {
    _errorMessage = null;
    if (!_storeAvailable) {
      _errorMessage = 'App Store is unavailable on this device.';
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();
    await _iap.restorePurchases();
  }

  Future<void> _onPurchasesUpdated(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != weeklyProductId) continue;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _isLoading = true;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _setPremium(true);
          _isLoading = false;
        case PurchaseStatus.error:
          _errorMessage = purchase.error?.message ?? 'Purchase failed.';
          _isLoading = false;
        case PurchaseStatus.canceled:
          _isLoading = false;
      }

      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
    notifyListeners();
  }

  Future<void> _setPremium(bool value) async {
    _isPremium = value;
    await _prefs.setBool(_kIsPremium, value);
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
