import 'dart:convert';
import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:sevgilim_app/services/secure_storage_service.dart';

class DeviceIdService {
  static final DeviceIdService _singleton = DeviceIdService._internal();

  DeviceIdService._internal();

  factory DeviceIdService() {
    return _singleton;
  }

  static const String _storageKey = 'device_unique_identity_v5';

  Future<String> getDeviceId() async {
    final SecureStorageService storage = SecureStorageService();
    try {
      final String? cachedId = await storage.get(_storageKey);
      if (cachedId != null && cachedId.isNotEmpty) {
        return cachedId;
      }
    } catch (_) {}

    String? id;
    try {
      id = await const AndroidId().getId();
    } catch (_) {}

    if (id == null || id.isEmpty) {
      id = await _getFallbackAndroidId();
    }

    try {
      await storage.set(_storageKey, id);
    } catch (_) {}

    return id;
  }

  Future<String> _getFallbackAndroidId() async {
    try {
      final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;

      final String brand = androidInfo.brand;
      final String model = androidInfo.model;
      final String deviceId = androidInfo.id;

      final String combined = '${brand}_${model}_$deviceId';
      return combined.hashCode.toString();
    } catch (_) {
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      return 'unknown_android_$nowMs';
    }
  }
}
