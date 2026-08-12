import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/services/dio_service.dart';
import 'package:sevgilim_app/services/facebook_pixel_service.dart';
import 'package:sevgilim_app/services/pending_purchase_service.dart';
import 'package:sevgilim_app/utils/extensions/currency.dart';
import 'package:sevgilim_app/utils/snackbar.dart';

class PurchasesProvider extends ChangeNotifier {
  bool _isLoading = false;
  List<StoreProduct> _products = [];

  bool get isLoading => _isLoading;
  List<StoreProduct> get products => _products;

  List<StoreProduct> get coinProducts {
    final filtered = _products.where((p) => p.identifier.startsWith('jeton.')).toList();
    filtered.sort((a, b) => a.price.compareTo(b.price));
    return filtered;
  }

  List<StoreProduct> get premiumProducts {
    final filtered = _products
        .where((p) => p.identifier.startsWith('sevgilimvip') && p.identifier != 'year_1')
        .toList();
    filtered.sort((a, b) => a.price.compareTo(b.price));
    return filtered;
  }

  Future<void> initPurchases() async {
    try {
      await Purchases.setLogLevel(LogLevel.debug);
      final configuration = PurchasesConfiguration('goog_TQeYFGiZeeBRXnELioBLIdJJWLp')
        ..verificationMode = ConfigurationEntitlementVerificationMode.informational
        ..showTeaserAfterProductClick = false
        ..observerMode = false;
      await Purchases.configure(configuration);
      print('[PURCHASE] Purchases setup done');
    } catch (e) {
      debugPrint('initPurchases error: $e');
    }
  }

  Future<void> getData() async {
    try {
      await Future.wait([
        getOfferings(),
        getCustomerInfo(),
        getProducts(),
      ]);
    } catch (e) {
      debugPrint('getData error: $e');
    }
  }

  Future<void> getOfferings() async {
    try {
      await Purchases.getOfferings();
      notifyListeners();
    } catch (e) {
      print('getOfferings error: $e');
      notifyListeners();
    }
  }

  Future<void> getCustomerInfo() async {
    try {
      await Purchases.getCustomerInfo();
      notifyListeners();
    } catch (e) {
      debugPrint('getCustomerInfo error: $e');
    }
  }

  Future<void> getProducts() async {
    try {
      final vipIds = ['sevgilimvip7', 'sevgilimvip30', 'sevgilimvip90'];
      final coinIds = [
        'jeton.250',
        'jeton.500',
        'jeton.1000',
        'jeton.2500',
        'jeton.5000',
        'jeton.10000',
      ];

      final vipProducts = await Purchases.getProducts(vipIds, productCategory: ProductCategory.subscription);
      final coinProductsList = await Purchases.getProducts(coinIds, productCategory: ProductCategory.nonSubscription);

      _products = [...vipProducts, ...coinProductsList];
      notifyListeners();
    } catch (e) {
      debugPrint('getProducts error: $e');
    }
  }

  Future<void> purchaseCoin(StoreProduct product) async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    try {
      print('[PURCHASE] Coin satin alma basliyor: ${product.identifier}');
      final customerInfo = await Purchases.purchaseStoreProduct(product);

      String transactionId;
      final activeTransaction = customerInfo.nonSubscriptionTransactions.isNotEmpty
          ? customerInfo.nonSubscriptionTransactions.last
          : null;

      if (activeTransaction != null && activeTransaction.transactionIdentifier.isNotEmpty) {
        transactionId = activeTransaction.transactionIdentifier;
        print('[PURCHASE] Gercek Google Play transaction ID: $transactionId');
      } else {
        // Fallback or deterministic generation of transaction ID
        final nonSubscriptionIds = customerInfo.nonSubscriptionTransactions
            .map((t) => t.transactionIdentifier)
            .toList();
        if (nonSubscriptionIds.isNotEmpty) {
          transactionId = 'fallback_${product.identifier}_${nonSubscriptionIds.last}';
          print('[PURCHASE] Fallback transaction ID (nonSubscription): $transactionId');
        } else {
          transactionId = _extractFallbackTransactionId(customerInfo, product.identifier);
          print('[PURCHASE] Fallback transaction ID (deterministik): $transactionId');
        }
      }

      final String parts = product.identifier.split(':').first;
      final String productIdForBackend = parts;
      print('[PURCHASE] productIdForBackend: $productIdForBackend');

      final pendingService = PendingPurchaseService();
      await pendingService.savePendingPurchase(
        productId: productIdForBackend,
        transactionId: transactionId,
        price: product.price,
        currency: product.currencyCode.getCurrencyCode(),
        purchaseType: 'coin',
      );

      final success = await _sendToBackendWithRetry(
        productId: productIdForBackend,
        transactionId: transactionId,
        price: product.price,
        currency: product.currencyCode.getCurrencyCode(),
        path: 'purchase/coin',
      );

      final context = navigatorKey.currentContext;
      if (context != null) {
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        if (success) {
          await pendingService.removePendingPurchase(transactionId);
          await userProvider.getUser();
          if (navigatorKey.currentState != null) {
            Navigator.pop(context);
          }
          MySnackbar.show('Altin satin alindi');
          print('[PURCHASE] Coin satin alma basarili: $transactionId');

          final double usdPrice = product.price; // or currency converted standard price
          await FacebookPixelService.logGoldPurchase(
            price: usdPrice,
            currency: product.currencyCode.getCurrencyCode(),
            orderId: productIdForBackend,
            eventId: transactionId,
            contentId: transactionId,
            customParams: {
              'user_id': userProvider.user?.id?.toString() ?? '0',
              'itype': 'coin',
              'credit': product.identifier,
              'price': product.price,
              'detail': 'credit_gold',
            },
          );
        } else {
          await userProvider.getUser();
          if (navigatorKey.currentState != null) {
            Navigator.pop(context);
          }
          MySnackbar.show('Odemeniz alindi, krediniz kisa surede eklenecek');
        }
      }
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        print('[PURCHASE] Kullanici satin almayi iptal etti');
      } else if (errorCode == PurchasesErrorCode.paymentPendingError) {
        print('[PURCHASE] Odeme onay bekliyor');
        MySnackbar.show('Odemeniz onay bekliyor, kisa surede islenecek');
      } else {
        print('[PURCHASE] Satin alma hatasi: $errorCode — $e');
        MySnackbar.show('Satin alma islemi basarisiz oldu');
      }
    } catch (e) {
      print('[PURCHASE] purchaseCoin exception: $e');
      MySnackbar.show('Satin alma islemi basarisiz oldu $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> purchasePremium(StoreProduct product) async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    try {
      print('[PURCHASE] Premium satin alma basliyor: ${product.identifier}');
      final customerInfo = await Purchases.purchaseStoreProduct(product);

      String transactionId;
      if (customerInfo.activeSubscriptions.isNotEmpty) {
        transactionId = customerInfo.activeSubscriptions.last;
        print('[PURCHASE] Gercek Google Play transaction ID: $transactionId');
      } else {
        transactionId = _extractSubscriptionTransactionId(customerInfo, product.identifier);
        print('[PURCHASE] Fallback transaction ID (subscription): $transactionId');
      }

      final String parts = product.identifier.split(':').first;
      final String productIdForBackend = parts;
      print('[PURCHASE] productIdForBackend: $productIdForBackend');

      final pendingService = PendingPurchaseService();
      await pendingService.savePendingPurchase(
        productId: productIdForBackend,
        transactionId: transactionId,
        price: product.price,
        currency: product.currencyCode.getCurrencyCode(),
        purchaseType: 'premium',
      );

      final success = await _sendToBackendWithRetry(
        productId: productIdForBackend,
        transactionId: transactionId,
        price: product.price,
        currency: product.currencyCode.getCurrencyCode(),
        path: 'purchase/premium',
      );

      final context = navigatorKey.currentContext;
      if (context != null) {
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        if (success) {
          await pendingService.removePendingPurchase(transactionId);
          await userProvider.getUser();
          if (navigatorKey.currentState != null) {
            Navigator.pop(context);
          }
          await Future.delayed(const Duration(seconds: 2));
          MySnackbar.show('Premium uyeligi satin alindi');
          print('[PURCHASE] Premium satin alma basarili: $transactionId');

          final double usdPrice = product.price;
          await FacebookPixelService.logPremiumPurchase(
            price: usdPrice,
            currency: product.currencyCode.getCurrencyCode(),
            orderId: productIdForBackend,
            eventId: transactionId,
            contentId: transactionId,
            customParams: {
              'user_id': userProvider.user?.id?.toString() ?? '0',
              'itype': 'premium',
              'premium': product.identifier,
              'price': product.price,
              'detail': 'premium_subscription',
            },
          );
        } else {
          await userProvider.getUser();
          if (navigatorKey.currentState != null) {
            Navigator.pop(context);
          }
          MySnackbar.show('Odemeniz alindi, premium uyeliginiz kisa surede aktif edilecek');
        }
      }
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        print('[PURCHASE] Kullanici satin almayi iptal etti');
      } else if (errorCode == PurchasesErrorCode.paymentPendingError) {
        print('[PURCHASE] Odeme onay bekliyor');
        MySnackbar.show('Odemeniz onay bekliyor, kisa surede islenecek');
      } else {
        print('[PURCHASE] Satin alma hatasi: $errorCode — $e');
        MySnackbar.show('Satin alma islemi basarisiz oldu');
      }
    } catch (e) {
      print('[PURCHASE] purchasePremium exception: $e');
      MySnackbar.show('Satin alma islemi basarisiz oldu $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _sendToBackendWithRetry({
    required String productId,
    required String transactionId,
    required double price,
    required String currency,
    required String path,
  }) async {
    final backoffs = [4, 8, 16];
    for (int retry = 0; retry < 3; retry++) {
      try {
        print('[PURCHASE] Backend istek #${retry + 1}: $productId ($path)');
        final response = await DioService().request(
          path,
          method: Method.POST,
          data: {
            'product_id': productId,
            'transaction_id': transactionId,
            'price': price,
            'currency': currency,
          },
        );

        if (response.isSuccessful) {
          if (response.data != null && response.data['already_processed'] == true) {
            print('[PURCHASE] Zaten islenmis: $transactionId');
            return true;
          }
          print('[PURCHASE] Backend basarili: ${response.data}');
          return true;
        } else {
          final int code = response.statusCode;
          if (code == 429) {
            final delay = backoffs[retry];
            print('[PURCHASE] 429 rate limit, $delay sn bekliyor...');
            await Future.delayed(Duration(seconds: delay));
          } else if (code == 400 || code == 422) {
            print('[PURCHASE] Business logic hatasi ($code): ${response.message}');
            return false;
          } else {
            final delay = backoffs[retry];
            print('[PURCHASE] Ag hatasi, $delay sn bekliyor...');
            await Future.delayed(Duration(seconds: delay));
          }
        }
      } catch (e) {
        final delay = backoffs[retry];
        print('[PURCHASE] Exception: $e, $delay sn bekliyor...');
        await Future.delayed(Duration(seconds: delay));
      }
    }
    print('[PURCHASE] 3 deneme basarisiz: $transactionId');
    return false;
  }

  String _extractFallbackTransactionId(CustomerInfo customerInfo, String productIdentifier) {
    if (customerInfo.nonSubscriptionTransactions.isNotEmpty) {
      final lastId = customerInfo.nonSubscriptionTransactions.last.transactionIdentifier;
      return 'fallback_${productIdentifier}_$lastId';
    }
    return 'fallback_unknown_$productIdentifier';
  }

  String _extractSubscriptionTransactionId(CustomerInfo customerInfo, String productIdentifier) {
    if (customerInfo.activeSubscriptions.isNotEmpty) {
      final lastId = customerInfo.activeSubscriptions.last;
      return 'sub_fallback_${productIdentifier}_$lastId';
    }
    return 'sub_fallback_unknown_$productIdentifier';
  }
}
