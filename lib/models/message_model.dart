import 'dart:convert';
import 'package:flutter/material.dart';

class MessageModel {
  final int id;
  final int conversationId;
  final int fromId;
  final int toId;
  final String ctype;
  final String? message;
  final String? media;
  final String createdAtHuman;
  final String pos;
  final DateTime? readAt;
  final DateTime createdAt;
  final bool isCensored;

  MessageModel({
    required this.id,
    required this.conversationId,
    required this.fromId,
    required this.toId,
    required this.ctype,
    this.message,
    this.media,
    required this.createdAtHuman,
    required this.pos,
    this.readAt,
    required this.createdAt,
    required this.isCensored,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conversationId': conversationId,
      'fromId': fromId,
      'toId': toId,
      'ctype': ctype,
      if (message != null) 'message': message,
      if (media != null) 'media': media,
      'createdAtHuman': createdAtHuman,
      'pos': pos,
      if (readAt != null) 'read_at': readAt!.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'isCensored': isCensored,
    };
  }

  factory MessageModel.fromMap(Map<String, dynamic> map) {
    return MessageModel(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? '') ?? 0,
      conversationId: map['conversation_id'] is int
          ? map['conversation_id']
          : int.tryParse(map['conversation_id']?.toString() ?? '') ?? 0,
      fromId: map['from_id'] is int ? map['from_id'] : int.tryParse(map['from_id']?.toString() ?? '') ?? 0,
      toId: map['to_id'] is int ? map['to_id'] : int.tryParse(map['to_id']?.toString() ?? '') ?? 0,
      ctype: map['ctype'] ?? '',
      message: map['message'],
      media: map['media'],
      createdAtHuman: map['created_at_human'] ?? '',
      pos: map['pos'] ?? '',
      readAt: map['read_at'] != null ? DateTime.tryParse(map['read_at'].toString()) : null,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
      isCensored: map['is_censored'] == true || map['is_censored'] == 1 || map['is_censored'] == '1',
    );
  }

  String toJson() => json.encode(toMap());

  factory MessageModel.fromJson(String source) => MessageModel.fromMap(json.decode(source));

  MessageModel copyWith({
    int? id,
    int? conversationId,
    int? fromId,
    int? toId,
    String? ctype,
    String? message,
    String? media,
    String? createdAtHuman,
    String? pos,
    DateTime? readAt,
    DateTime? createdAt,
    bool? isCensored,
  }) {
    return MessageModel(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      fromId: fromId ?? this.fromId,
      toId: toId ?? this.toId,
      ctype: ctype ?? this.ctype,
      message: message ?? this.message,
      media: media ?? this.media,
      createdAtHuman: createdAtHuman ?? this.createdAtHuman,
      pos: pos ?? this.pos,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
      isCensored: isCensored ?? this.isCensored,
    );
  }

  String getHours() {
    final DateTime local = createdAt.toLocal();
    final String hour = local.hour.toString().padLeft(2, '0');
    final String minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  MainAxisAlignment mainAxisAlignment() {
    return isMe() ? MainAxisAlignment.end : MainAxisAlignment.start;
  }

  CrossAxisAlignment crossAxisAlignment() {
    return isMe() ? CrossAxisAlignment.end : CrossAxisAlignment.start;
  }

  Alignment align() {
    return isMe() ? Alignment.centerRight : Alignment.centerLeft;
  }

  bool isMe() {
    return pos == 'right';
  }

  @override
  String toString() {
    return 'MessageModel(id: $id, conversationId: $conversationId, fromId: $fromId, toId: $toId, ctype: $ctype, message: $message, media: $media, createdAtHuman: $createdAtHuman, pos: $pos, isCensored: $isCensored)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MessageModel &&
        other.id == id &&
        other.conversationId == conversationId &&
        other.fromId == fromId &&
        other.toId == toId &&
        other.ctype == ctype &&
        other.message == message &&
        other.media == media &&
        other.createdAtHuman == createdAtHuman &&
        other.pos == pos &&
        other.isCensored == isCensored;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        conversationId.hashCode ^
        fromId.hashCode ^
        toId.hashCode ^
        ctype.hashCode ^
        message.hashCode ^
        media.hashCode ^
        createdAtHuman.hashCode ^
        pos.hashCode ^
        isCensored.hashCode;
  }
}
