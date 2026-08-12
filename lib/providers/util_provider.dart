import 'package:flutter/material.dart';
import 'package:sevgilim_app/services/dio_service.dart';

class UtilProvider extends ChangeNotifier {
  List<dynamic> _desireds = [];
  List<dynamic> _interests = [];

  int messageCost = 2;
  int imageShowCost = 25;
  int imageSendCost = 50;
  int videoShowCost = 20;
  int videoSendCost = 40;

  List<dynamic> get desireds => _desireds;
  List<dynamic> get interests => _interests;

  Future<void> getDesireds() async {
    try {
      final response = await DioService().request('desireds');
      print('dioResponse: ${response.data}');
      if (response.isSuccessful && response.data != null) {
        final results = response.data['results'];
        if (results is List) {
          _desireds = results;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('getDesireds error: $e');
    }
  }

  Future<void> getInterests() async {
    try {
      final response = await DioService().request('interests');
      if (response.isSuccessful && response.data != null) {
        final results = response.data['results'];
        if (results is List) {
          _interests = results;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('getInterests error: $e');
    }
  }

  Future<void> getAppSettings() async {
    try {
      final response = await DioService().request('app');
      if (response.isSuccessful && response.data != null) {
        final costs = response.data['costs'];
        if (costs != null) {
          messageCost = int.tryParse(costs['message_cost']?.toString() ?? '') ?? 2;
          imageShowCost = int.tryParse(costs['image_show_cost']?.toString() ?? '') ?? 25;
          imageSendCost = int.tryParse(costs['image_send_cost']?.toString() ?? '') ?? 50;
          videoShowCost = int.tryParse(costs['video_show_cost']?.toString() ?? '') ?? 20;
          videoSendCost = int.tryParse(costs['video_send_cost']?.toString() ?? '') ?? 40;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('getAppSettings error: $e');
    }
  }
}
