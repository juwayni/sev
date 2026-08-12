import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/models/google_auth_profile.dart';
import 'package:sevgilim_app/models/user_model.dart';
import 'package:sevgilim_app/providers/socket_provider.dart';
import 'package:sevgilim_app/screens/Login/login_screen.dart';
import 'package:sevgilim_app/services/device_id_service.dart';
import 'package:sevgilim_app/services/dio_service.dart';
import 'package:sevgilim_app/services/location_service.dart';
import 'package:sevgilim_app/services/notification_service.dart';
import 'package:sevgilim_app/services/secure_storage_service.dart';

class UserProvider extends ChangeNotifier {
  UserModel? _user;
  bool _isPremium = false;
  int _unreadCount = 0;
  bool _noInternet = false;
  bool _isError = false;
  bool _isLoading = false;

  UserModel? get user => _user;
  bool get isPremium => _isPremium;
  int get unreadCount => _unreadCount;
  bool get noInternet => _noInternet;
  bool get isError => _isError;
  bool get isLoading => _isLoading;

  Future<void> getUser() async {
    if (_isLoading) return;
    _isLoading = true;
    _isError = false;
    notifyListeners();

    try {
      await _fetchUser();
    } catch (e) {
      debugPrint('getUser ilk deneme başarısız: $e');
      await Future.delayed(const Duration(seconds: 2));
      try {
        await _fetchUser();
      } catch (err) {
        debugPrint('getUser ikinci deneme başarısız: $err');
        _isError = true;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchUser() async {
    String? fcmToken;
    try {
      fcmToken = await NotificationService().getToken();
    } catch (e) {
      debugPrint('Token alma hatası: $e');
    }

    final response = await DioService().request(
      'user/my',
      queryParameters: {
        'fbtoken': fcmToken ?? '',
      },
    );

    if (response.isSuccessful && response.data != null) {
      final data = response.data;
      final info = data['info'];
      if (info != null) {
        _user = UserModel.fromMap(info as Map<String, dynamic>);
        await getPremiumDate();
        _unreadCount = int.tryParse(data['unread_count']?.toString() ?? '') ?? 0;
        await _sendDeviceAndLocationInfo(fcmToken);
      }
    } else {
      debugPrint('user/my başarısız: ${response.message}');
      throw Exception('user/my başarısız: ${response.message}');
    }
  }

  Future<void> _sendDeviceAndLocationInfo(String? fcmToken) async {
    try {
      // Get location with timeout of 10 seconds
      final position = await LocationService()
          .getLocation()
          .timeout(const Duration(seconds: 10))
          .catchError((_) => null);

      final packageInfo = await PackageInfo.fromPlatform();
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final deviceId = await DeviceIdService().getDeviceId();

      final response = await DioService().request(
        'user/device',
        method: Method.POST,
        data: {
          'platform': 'android',
          'manufacturer': androidInfo.manufacturer,
          'model': androidInfo.model,
          'os_version': androidInfo.version.release,
          'uuid': deviceId,
          'token': fcmToken ?? '',
          'app_version': packageInfo.version,
          'app_build': packageInfo.buildNumber,
        },
      );

      if (response.isSuccessful && position != null) {
        // Send lat/long to user/my
        await DioService().request(
          'user/my',
          queryParameters: {
            'fbtoken': fcmToken ?? '',
            'lat': position.latitude,
            'long': position.longitude,
          },
        );
      }
    } catch (e) {
      debugPrint('Error sending device info: $e');
    }
  }

  Future<void> getPremiumDate() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      final premiumActive = customerInfo.activeSubscriptions.isNotEmpty;
      if (_isPremium != premiumActive) {
        _isPremium = premiumActive;
        if (_user != null) {
          _user = _user!.copyWith(isPremium: premiumActive);
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('RevenueCat premium kontrol hatası: $e');
    }
  }

  /// Signs the user in with Google and exchanges the Google identity for a
  /// backend session token. Returns true on success. Centralized here (per
  /// audit recommendation) so LoginScreen and WelcomeScreen share one flow
  /// instead of each re-implementing Google auth differently.

  /// Performs native Google sign-in and returns the verified profile, or
  /// null if the user cancelled or it failed. This is the single place
  /// Google's native sign-in sheet is triggered from, shared by both the
  /// login and registration flows.
  Future<GoogleAuthProfile?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate();
      final String? idToken = googleUser.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        debugPrint('signInWithGoogle: no idToken — check serverClientId in main.dart');
        return null;
      }

      return GoogleAuthProfile(
        idToken: idToken,
        email: googleUser.email,
        name: googleUser.displayName ?? '',
      );
    } on GoogleSignInException catch (e) {
      // Includes user-cancelled sign-in; not a hard error.
      debugPrint('signInWithGoogle: cancelled or failed: $e');
      return null;
    } catch (e) {
      debugPrint('signInWithGoogle error: $e');
      return null;
    }
  }

  /// Signs the user in with Google and exchanges the verified identity for
  /// a backend session token. Centralized here (per audit recommendation)
  /// so LoginScreen and WelcomeScreen share one flow instead of each
  /// re-implementing Google auth differently.
  ///
  /// Returns [GoogleLoginResult.needsRegister] (with [GoogleLoginOutcome.profile]
  /// populated) when the Google identity is valid but has no account yet,
  /// so the caller can route to registration pre-filled with that profile
  /// instead of making the user sign in with Google twice.
  Future<GoogleLoginOutcome> googleLogin() async {
    final profile = await signInWithGoogle();
    if (profile == null) {
      return const GoogleLoginOutcome(GoogleLoginResult.failed);
    }
    return loginWithGoogleProfile(profile);
  }

  /// Attempts backend login using an already-obtained [GoogleAuthProfile]
  /// (e.g. from [signInWithGoogle]), without re-triggering the native
  /// Google sign-in sheet.
  Future<GoogleLoginOutcome> loginWithGoogleProfile(GoogleAuthProfile profile) async {
    try {
      // We send only the verifiable ID token. The backend verifies its
      // signature against Google's public keys and derives the user's
      // email/name/picture/googleid from the verified token itself —
      // never trusting client-supplied profile fields directly, since
      // those would be trivially spoofable.
      final response = await DioService().request(
        'user/login',
        method: Method.POST,
        data: {
          'google': true,
          'id_token': profile.idToken,
        },
      );

      if (response.isSuccessful && response.data != null) {
        final data = response.data;
        final String? token = data['token']?.toString();
        if (token != null && token.isNotEmpty) {
          await SecureStorageService().set('token', token);
          await getUser();
          return const GoogleLoginOutcome(GoogleLoginResult.success);
        }
      }

      if (response.data is Map && response.data['needs_register'] == true) {
        return GoogleLoginOutcome(GoogleLoginResult.needsRegister, profile: profile);
      }
      return const GoogleLoginOutcome(GoogleLoginResult.failed);
    } catch (e) {
      debugPrint('loginWithGoogleProfile error: $e');
      return const GoogleLoginOutcome(GoogleLoginResult.failed);
    }
  }

  Future<void> logout() async {
    try {
      final context = navigatorKey.currentContext;

      // Disconnect the realtime socket before wiping the session so no
      // stray events try to touch a signed-out user's state.
      if (context != null) {
        try {
          await Provider.of<SocketProvider>(context, listen: false).disconnect();
        } catch (e) {
          debugPrint('Logout: socket disconnect error: $e');
        }
      }

      try {
        await DioService().request('user/device/logout', method: Method.POST);
      } catch (e) {
        debugPrint('Logout: device logout error: $e');
      }

      await SecureStorageService().delete('token');
      await GoogleSignIn.instance.signOut();
      _user = null;
      _isPremium = false;
      _unreadCount = 0;
      notifyListeners();

      if (context != null) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint('Logout error: $e');
    }
  }

  Future<void> checkInternet() async {
    try {
      print('checkInternet');
      final result = await Connectivity().checkConnectivity();
      if (result == ConnectivityResult.none) {
        _noInternet = true;
      } else {
        _noInternet = false;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('checkInternet error: $e');
    }
  }

  void updateUnreadCount(int count) {
    if (_unreadCount != count) {
      _unreadCount = count;
      notifyListeners();
    }
  }

  void updateCredit(int count) {
    if (_user != null && _user!.credit != count) {
      _user = _user!.copyWith(credit: count);
      notifyListeners();
    }
  }

  /// Consumes [credits] for a paid feature (story, message, gift, etc).
  /// The backend is the source of truth for the balance: we only apply the
  /// deduction locally after the backend confirms it, and if the backend
  /// returns its own resulting balance we trust that over our own math.
  /// Returns true if the deduction succeeded, so callers can avoid doing
  /// the paid action (e.g. uploading a story) when it didn't.
  /// Syncs the local credit balance to a value the backend already
  /// returned from some other call (e.g. after sending a paid chat
  /// message). Unlike [useFeature], this does not itself call the backend
  /// — it just keeps the UI in sync with a balance we already received.
  void setLocalCredit(int credit) {
    if (_user == null || _user!.credit == credit) return;
    _user = _user!.copyWith(credit: credit);
    notifyListeners();
  }

  Future<bool> useFeature(int credits) async {
    if (_user == null) return false;
    if (_user!.credit < credits) return false;

    try {
      final response = await DioService().request(
        'user/credit',
        method: Method.POST,
        data: {
          'credit': credits,
        },
      );

      if (response.isSuccessful) {
        final data = response.data;
        final int? backendCredit = data != null
            ? int.tryParse(data['credit']?.toString() ?? '')
            : null;

        _user = _user!.copyWith(credit: backendCredit ?? (_user!.credit - credits));
        notifyListeners();
        return true;
      }

      debugPrint('useFeature failed: ${response.message}');
      return false;
    } catch (e) {
      debugPrint('useFeature backend update error: $e');
      return false;
    }
  }

  Future<bool> canUseFeature(int neededCredits) async {
    await getUser();
    if (_user != null && _user!.credit >= neededCredits) {
      return true;
    }
    return false;
  }
}
