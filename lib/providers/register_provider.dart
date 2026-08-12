import 'dart:io';
import 'package:dio/dio.dart' as dio;
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/material.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/screens/BottomNavBar/bottom_nav_bar.dart';
import 'package:sevgilim_app/services/device_id_service.dart';
import 'package:sevgilim_app/services/dio_service.dart';
import 'package:sevgilim_app/services/secure_storage_service.dart';
import 'package:sevgilim_app/utils/snackbar.dart';

class RegisterProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool _isAgree = true;

  File? _profileImage;
  DateTime? _birthDate;
  int _gender = 0; // 0: female, 1: male (standard mapping)
  String? _googleIdToken;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController telephoneController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController countryController = TextEditingController();

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final GlobalKey<FormState> formKey2 = GlobalKey<FormState>();

  bool get isLoading => _isLoading;
  bool get isAgree => _isAgree;
  File? get profileImage => _profileImage;
  DateTime? get birthDate => _birthDate;
  int get gender => _gender;
  String? get googleIdToken => _googleIdToken;

  set profileImage(File? value) {
    _profileImage = value;
    notifyListeners();
  }

  set birthDate(DateTime? value) {
    _birthDate = value;
    notifyListeners();
  }

  set gender(int value) {
    _gender = value;
    notifyListeners();
  }

  set googleIdToken(String? value) {
    _googleIdToken = value;
    notifyListeners();
  }

  set isAgree(bool value) {
    _isAgree = value;
    notifyListeners();
  }

  Future<void> quickRegister({bool google = false}) async {
    final bool isGoogleSignup = google || _googleIdToken != null;

    if (!isGoogleSignup) {
      if (formKey.currentState != null && !formKey.currentState!.validate()) {
        return;
      }
    }

    if (_profileImage == null) {
      MySnackbar.show('Lütfen profil resmi seçiniz', title: 'Uyarı!');
      return;
    }

    if (_birthDate == null) {
      MySnackbar.show('Lütfen doğum tarihinizi seçiniz', title: 'Uyarı!');
      return;
    }

    final deviceId = await DeviceIdService().getDeviceId();
    print('deviceIdentifier: $deviceId');

    try {
      final dio.MultipartFile avatarFile = dio.MultipartFile.fromFileSync(_profileImage!.path);

      final Map<String, dynamic> dataMap = {
        'device_id': deviceId,
        'device_id_real': deviceId,
        'name': nameController.text,
        'email': emailController.text,
        'google_id_token': _googleIdToken ?? '',
        'password': passwordController.text,
        'telephone': telephoneController.text,
        'gender': _gender,
        'like_gender': _gender == 0 ? 1 : 0, // opposite gender usually preferred
        'desireds': ['1'],
        'about': 'Merhaba, ben de Sevgilim\'e katıldım.',
        'avatar': avatarFile,
        'city': cityController.text.isNotEmpty ? cityController.text : 'Türkiye',
        'country': countryController.text.isNotEmpty ? countryController.text : 'Türkiye',
        'birth_date': _birthDate!.toString(),
        'interests': ['1'],
        'images[]': [],
        'company': 'package:sevgilim_app',
      };

      print('data : $dataMap');
      final dio.FormData formData = dio.FormData.fromMap(dataMap);
      print('formData: $formData');

      _isLoading = true;
      notifyListeners();

      final response = await DioService().request(
        'user/create',
        method: Method.POST,
        data: formData,
      );

      _isLoading = false;
      notifyListeners();

      print(response.statusCode);
      print(response.message);

      if (response.isSuccessful && response.data != null) {
        final data = response.data;
        if (data['ex'] != null) {
          final String exStr = data['ex'].toString();
          if (exStr.contains('Bu cihaz')) {
            MySnackbar.show(
              'Bu cihazdan en fazla 1 hesap oluşturabilirsiniz.',
              title: 'Hata',
            );
            return;
          }
        }

        final token = data['token']?.toString();
        if (token != null && token.isNotEmpty) {
          await SecureStorageService().set('token', token);
          final context = navigatorKey.currentContext;
          if (context != null) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const BottomNavBar()),
              (route) => false,
            );
          }

          final msg = data['message']?.toString() ?? 'Kayıt başarılı';
          MySnackbar.show(msg, title: 'Başarılı');

          // Log registration event to Facebook analytics
          await FacebookAppEvents().logEvent(
            name: 'register',
            parameters: {
              'name': nameController.text,
            },
          );
        }
      } else {
        MySnackbar.show(response.message, title: 'Hata');
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('quickRegister error: $e');
      MySnackbar.show('Kayıt sırasında bir hata oluştu: $e', title: 'Hata');
    }
  }
}
