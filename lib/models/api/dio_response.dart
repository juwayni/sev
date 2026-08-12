import 'dart:convert';
import 'package:flutter/foundation.dart';

class DioResponse {
  final Map<String, dynamic> data;
  final bool isSuccessful;
  final int statusCode;
  final String message;

  DioResponse({
    required this.data,
    required this.isSuccessful,
    required this.statusCode,
    required this.message,
  });

  DioResponse copyWith({
    Map<String, dynamic>? data,
    bool? isSuccessful,
    int? statusCode,
    String? message,
  }) {
    return DioResponse(
      data: data ?? this.data,
      isSuccessful: isSuccessful ?? this.isSuccessful,
      statusCode: statusCode ?? this.statusCode,
      message: message ?? this.message,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'data': data,
      'isSuccessful': isSuccessful,
      'statusCode': statusCode,
      'message': message,
    };
  }

  factory DioResponse.fromMap(Map<String, dynamic> map) {
    return DioResponse(
      data: Map<String, dynamic>.from(map['data'] ?? {}),
      isSuccessful: map['isSuccessful'] ?? false,
      statusCode: map['statusCode'] ?? 0,
      message: map['message'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory DioResponse.fromJson(String source) => DioResponse.fromMap(json.decode(source));

  @override
  String toString() {
    return 'DioResponse(data: $data, isSuccessful: $isSuccessful, statusCode: $statusCode, message: $message)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DioResponse &&
        mapEquals(other.data, data) &&
        other.isSuccessful == isSuccessful &&
        other.statusCode == statusCode &&
        other.message == message;
  }

  @override
  int get hashCode {
    return data.hashCode ^ isSuccessful.hashCode ^ statusCode.hashCode ^ message.hashCode;
  }
}
