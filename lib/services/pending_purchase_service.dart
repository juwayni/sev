import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/services/dio_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingPurchaseService {
  static final PendingPurchaseService _instance = PendingPurchaseService._internal();
  bool _isRetrying = false;

  PendingPurchaseService._internal();

  factory PendingPurchaseService() {
    return _instance;
  }

  static const String _storageKey = 'pending_purchases';

  Future<void> removePendingPurchase(String transactionId) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<String> list = prefs.getStringList(_storageKey) ?? [];

      list.removeWhere((item) {
        try {
          final map = json.decode(item);
          return map['transactionId'] == transactionId;
        } catch (_) {
          return false;
        }
      });

      await prefs.setStringList(_storageKey, list);
      debugPrint('[PURCHASE] Pending purchase silindi: $transactionId');
    } catch (e) {
      debugPrint('[PURCHASE] Pending purchase silme hatası: $e');
    }
  }

  Future<void> savePendingPurchase({
    required String transactionId,
    required String productId,
    required double price,
    required String currency,
    required String purchaseType,
  }) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<String> list = prefs.getStringList(_storageKey) ?? [];

      final Map<String, dynamic> purchaseMap = {
        'transactionId': transactionId,
        'productId': productId,
        'price': price,
        'currency': currency,
        'purchaseType': purchaseType,
        'createdAt': DateTime.now().toIso8601String(),
        'retryCount': 0,
      };

      list.add(json.encode(purchaseMap));
      await prefs.setStringList(_storageKey, list);
      debugPrint('[PURCHASE] Pending purchase kaydedildi: $productId ($transactionId)');
    } catch (e) {
      debugPrint('[PURCHASE] Pending purchase kaydetme hatası: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getPendingPurchases() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<String> list = prefs.getStringList(_storageKey) ?? [];
      return list.map((item) {
        try {
          return Map<String, dynamic>.from(json.decode(item));
        } catch (_) {
          return <String, dynamic>{};
        }
      }).toList();
    } catch (e) {
      debugPrint('[PURCHASE] Pending purchases listeleme hatası: $e');
      return [];
    }
  }

  Future<void> retryPendingPurchases() async {
    if (_isRetrying) return;
    _isRetrying = true;

    try {
      final List<Map<String, dynamic>> pending = await getPendingPurchases();
      if (pending.isEmpty) {
        debugPrint('[PURCHASE] Bekleyen satin alma yok');
        _isRetrying = false;
        return;
      }

      debugPrint('[PURCHASE] ${pending.length} bekleyen satin alma bulundu, retry basliyor...');

      for (var purchase in pending) {
        final String transactionId = purchase['transactionId']?.toString() ?? '';
        final String productId = purchase['productId']?.toString() ?? '';
        final double price = double.tryParse(purchase['price']?.toString() ?? '') ?? 0.0;
        final String currency = purchase['currency']?.toString() ?? 'USD';
        final String purchaseType = purchase['purchaseType']?.toString() ?? '';

        if (transactionId.isEmpty) continue;

        final String path = (purchaseType == 'coin') ? 'purchase/coin' : 'purchase/premium';

        debugPrint('[PURCHASE] Retry: $productId ($transactionId) -> $path');

        final bool success = await _sendWithRetry(
          path: path,
          productId: productId,
          transactionId: transactionId,
          price: price,
          currency: currency,
        );

        if (success) {
          await removePendingPurchase(transactionId);
          final context = navigatorKey.currentContext;
          if (context != null) {
            final userProvider = Provider.of<UserProvider>(context, listen: false);
            await userProvider.getUser();
            debugPrint('[PURCHASE] UI state guncellendi (retry sonrasi)');
          } else {
            debugPrint('[PURCHASE] UI state guncellenemedi: context null');
          }
        }
      }
    } catch (e) {
      debugPrint('[PURCHASE] Pending purchases retry hatası: $e');
    } finally {
      _isRetrying = false;
    }
  }

  Future<bool> _sendWithRetry({
    required String path,
    required String productId,
    required String transactionId,
    required double price,
    required String currency,
  }) async {
    final List<int> delays = [4, 8, 16];

    for (int retryCount = 0; retryCount < 3; retryCount++) {
      try {
        final dioService = DioService();
        final response = await dioService.request(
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
          debugPrint('[PURCHASE] Backend basarili: $transactionId');
          return true;
        }

        if (response.data['already_processed'] == true) {
          debugPrint('[PURCHASE] Zaten islenmis: $transactionId');
          return true;
        }

        final int statusCode = response.statusCode;
        if (statusCode == 429) {
          final int delay = delays[retryCount];
          debugPrint('[PURCHASE] 429 rate limit, retry bekliyor... (${delay}sn)');
          await Future.delayed(Duration(seconds: delay));
          continue;
        }

        if (statusCode == 400 || statusCode == 422) {
          debugPrint('[PURCHASE] Business logic hatasi ($statusCode), retry yapilmiyor: ${response.message}');
          return false;
        }

        // Other status codes or standard network exceptions
        final int delay = delays[retryCount];
        debugPrint('[PURCHASE] Ag hatasi, retry bekliyor... (${delay}sn)');
        await Future.delayed(Duration(seconds: delay));

      } catch (e) {
        final int delay = delays[retryCount];
        debugPrint('[PURCHASE] Exception: $e, retry bekliyor... (${delay}sn)');
        await Future.delayed(Duration(seconds: delay));
      }
    }

    debugPrint('[PURCHASE] 3 deneme basarisiz, pending olarak birakildi: $transactionId');
    return false;
  }
}
