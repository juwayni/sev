import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/models/user_model.dart';
import 'package:sevgilim_app/providers/home_provider.dart';
import 'package:sevgilim_app/services/dio_service.dart';

class DataProvider extends ChangeNotifier {
  List<UserModel> _users = [];
  List<UserModel> _nearUsers = [];

  int _gender = 0; // 0, 1, or -1 for none
  String? _city;
  double _ageStart = 18.0;
  double _ageEnd = 60.0;
  double _distance = 20.0;
  bool _isAgeFiltered = false;
  bool _isDistanceFiltered = false;

  List<UserModel> get users => _users;
  List<UserModel> get nearUsers => _nearUsers;

  int get gender => _gender;
  String? get city => _city;
  double get ageStart => _ageStart;
  double get ageEnd => _ageEnd;
  double get distance => _distance;
  bool get isAgeFiltered => _isAgeFiltered;
  bool get isDistanceFiltered => _isDistanceFiltered;

  set gender(int value) {
    _gender = value;
    notifyListeners();
  }

  set city(String? value) {
    _city = value;
    notifyListeners();
  }

  set ageStart(double value) {
    _ageStart = value;
    notifyListeners();
  }

  set ageEnd(double value) {
    _ageEnd = value;
    notifyListeners();
  }

  set distance(double value) {
    _distance = value;
    notifyListeners();
  }

  set isAgeFiltered(bool value) {
    _isAgeFiltered = value;
    notifyListeners();
  }

  set isDistanceFiltered(bool value) {
    _isDistanceFiltered = value;
    notifyListeners();
  }

  Future<void> getUsers() async {
    try {
      final Map<String, dynamic> queryParameters = {
        'isbot': 2,
      };

      if (_gender != -1) {
        queryParameters['gender'] = _gender;
      }

      if (_city != null && _city!.isNotEmpty) {
        queryParameters['city'] = _city;
      }

      if (!_isAgeFiltered) {
        queryParameters['age_start'] = _ageStart;
        queryParameters['age_end'] = _ageEnd;
      }

      if (!_isDistanceFiltered) {
        queryParameters['distance'] = _distance;
      }

      final response = await DioService().request(
        'randoms',
        queryParameters: queryParameters,
      );

      if (response.isSuccessful && response.data != null) {
        final list = response.data['results'];
        if (list is List) {
          _users = list
              .map((item) => UserModel.fromMap(item as Map<String, dynamic>))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('getUsers error: $e');
    }
  }

  Future<void> getNearUsers() async {
    try {
      final response = await DioService().request('nearbys');
      if (response.isSuccessful && response.data != null) {
        final list = response.data['results'];
        if (list is List) {
          print('Nearbys get : $list');
          _nearUsers = list
              .map((item) => UserModel.fromMap(item as Map<String, dynamic>))
              .toList();
          notifyListeners();
        }
      } else {
        print('Nearbys get fail: ${response.message}');
      }
    } catch (e) {
      debugPrint('getNearUsers error: $e');
    }
  }

  void refreshStack() {
    final context = navigatorKey.currentContext;
    if (context != null) {
      Provider.of<HomeProvider>(context, listen: false).notifyListeners();
      notifyListeners();
    }
  }

  void removeUser(int userId) {
    _users.removeWhere((u) => u.id == userId);
    notifyListeners();
  }

  void clearFilters() {
    _gender = 0;
    _city = null;
    _isAgeFiltered = false;
    _isDistanceFiltered = false;
    _distance = 20.0;
    notifyListeners();
  }
}
