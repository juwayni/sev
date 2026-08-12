import 'package:facebook_app_events/facebook_app_events.dart';

abstract class FacebookPixelService {
  static final FacebookAppEvents _facebookAppEvents = FacebookAppEvents();

  static Future<void> logGoldPurchase({
    required double price,
    required String currency,
    required String orderId,
    required String eventId,
    required String contentId,
    Map<String, dynamic>? customParams,
  }) async {
    final Map<String, dynamic> parameters = {
      'fb_currency': currency,
      '_valueToSum': price,
      'order_id': orderId,
      'event_id': eventId,
      'content_id': contentId,
      'product_type': 'gold',
    };
    if (customParams != null) {
      parameters.addAll(customParams);
    }

    await _facebookAppEvents.logPurchase(
      amount: price,
      currency: currency,
      parameters: parameters,
    );
  }

  static Future<void> logPremiumPurchase({
    required double price,
    required String currency,
    required String orderId,
    required String eventId,
    required String contentId,
    Map<String, dynamic>? customParams,
  }) async {
    final Map<String, dynamic> parameters = {
      'fb_currency': currency,
      '_valueToSum': price,
      'order_id': orderId,
      'event_id': eventId,
      'content_id': contentId,
      'product_type': 'premium',
    };
    if (customParams != null) {
      parameters.addAll(customParams);
    }

    await _facebookAppEvents.logPurchase(
      amount: price,
      currency: currency,
      parameters: parameters,
    );
  }
}
