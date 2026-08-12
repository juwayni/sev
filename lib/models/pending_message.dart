import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

enum PendingStatus {
  sending,
  success,
  failed;

  @override
  String toString() {
    return 'PendingStatus.$name';
  }
}

class PendingMessage {
  final String uuid;
  final int partnerId;
  final File file;
  PendingStatus status;
  final ValueNotifier<double> progressNotifier;
  CancelToken? cancelToken;
  File? compressedFile;
  bool isCancelled;
  final DateTime createdAt;
  final double aspectRatio;
  final String ctype;

  PendingMessage({
    required this.uuid,
    required this.partnerId,
    required this.file,
    required this.status,
    double initialProgress = 0.0,
    this.isCancelled = false,
    this.aspectRatio = 1.0,
    this.ctype = 'image',
  })  : progressNotifier = ValueNotifier<double>(initialProgress),
        createdAt = DateTime.now();

  bool get isVideo => ctype == 'video';
}
