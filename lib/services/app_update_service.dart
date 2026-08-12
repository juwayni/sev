import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UpdateStatus {
  noUpdate,
  softUpdate,
  forceUpdate,
}

class AppUpdateResult {
  final UpdateStatus status;
  final String storeUrl;

  AppUpdateResult({
    required this.status,
    required this.storeUrl,
  });
}

abstract class AppUpdateService {
  static const String _softUpdateKey = 'soft_update_shown_at';

  static Future<void> markSoftUpdateShown() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt(_softUpdateKey, nowMs);
    } catch (e) {
      debugPrint('[AppUpdateService] Timestamp kaydetme hatası: $e');
    }
  }

  static Future<AppUpdateResult> check() async {
    try {
      final Dio dio = Dio(BaseOptions(
        baseUrl: 'https://api.sevgpanel.click/ws/',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
      ));

      final response = await dio.get('app');
      final Map<String, dynamic>? responseData = response.data;
      if (responseData == null || responseData['success'] != true) {
        return AppUpdateResult(
          status: UpdateStatus.noUpdate,
          storeUrl: '',
        );
      }

      final Map<String, dynamic>? androidData = responseData['android'];
      if (androidData == null) {
        return AppUpdateResult(
          status: UpdateStatus.noUpdate,
          storeUrl: '',
        );
      }

      final int latestVersionCode = int.tryParse(androidData['latest_version_code']?.toString() ?? '') ?? 2;
      final int minRequiredVersionCode = int.tryParse(androidData['min_required_version_code']?.toString() ?? '') ?? 2;
      final String storeUrl = androidData['store_url']?.toString() ?? '';

      final PackageInfo packageInfo = await PackageInfo.fromPlatform();
      final int currentVersionCode = int.tryParse(packageInfo.buildNumber) ?? 0;

      if (currentVersionCode < minRequiredVersionCode) {
        return AppUpdateResult(
          status: UpdateStatus.forceUpdate,
          storeUrl: storeUrl,
        );
      } else if (currentVersionCode < latestVersionCode) {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final int lastShown = prefs.getInt(_softUpdateKey) ?? 0;
        final int nowMs = DateTime.now().millisecondsSinceEpoch;

        if ((nowMs - lastShown) >= 86400000) {
          return AppUpdateResult(
            status: UpdateStatus.softUpdate,
            storeUrl: storeUrl,
          );
        } else {
          return AppUpdateResult(
            status: UpdateStatus.noUpdate,
            storeUrl: '',
          );
        }
      }

      return AppUpdateResult(
        status: UpdateStatus.noUpdate,
        storeUrl: '',
      );
    } catch (e) {
      debugPrint('[AppUpdateService] Güncelleme kontrolü hatası: $e');
      return AppUpdateResult(
        status: UpdateStatus.noUpdate,
        storeUrl: '',
      );
    }
  }
}
