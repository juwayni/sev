import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:sevgilim_app/models/user_model.dart';
import 'package:sevgilim_app/models/message_model.dart';

class ChatModel {
  final int id;
  final int user1;
  final int user2;
  int unreadCount;
  final String createdAtHuman;
  final UserModel user;
  final MessageModel last;

  ChatModel({
    required this.id,
    required this.user1,
    required this.user2,
    required this.unreadCount,
    required this.createdAtHuman,
    required this.user,
    required this.last,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user1': user1,
      'user2': user2,
      'unreadCount': unreadCount,
      'createdAtHuman': createdAtHuman,
      'user': user.toMap(),
      'last': last.toMap(),
    };
  }

  factory ChatModel.fromMap(Map<String, dynamic> map) {
    return ChatModel(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? '') ?? 0,
      user1: map['user1'] is int ? map['user1'] : int.tryParse(map['user1']?.toString() ?? '') ?? 0,
      user2: map['user2'] is int ? map['user2'] : int.tryParse(map['user2']?.toString() ?? '') ?? 0,
      unreadCount: map['unread_count'] is int ? map['unread_count'] : int.tryParse(map['unread_count']?.toString() ?? '') ?? 0,
      createdAtHuman: map['created_at_human'] ?? '',
      user: UserModel.fromMap(map['user'] ?? {}),
      last: map['last'] != null
          ? MessageModel.fromMap(map['last'])
          : MessageModel(
              id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? '') ?? 0,
              conversationId: 0,
              fromId: 0,
              toId: 0,
              ctype: 'text',
              message: '',
              media: '',
              createdAtHuman: '',
              pos: '',
              createdAt: DateTime.now(),
              isCensored: false,
            ),
    );
  }

  String toJson() => json.encode(toMap());

  factory ChatModel.fromJson(String source) => ChatModel.fromMap(json.decode(source));

  Widget getLastMessageWidget() {
    final messageModel = last;
    final ctype = messageModel.ctype;

    if (ctype == 'media' || ctype == 'imageurl') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: const [
          Icon(Icons.image, size: 16.0, color: Colors.grey),
          SizedBox(width: 4.0),
          Text(
            'Medya',
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    } else if (ctype == 'voice') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: const [
          Icon(Icons.mic, size: 16.0, color: Colors.grey),
          SizedBox(width: 4.0),
          Text(
            'Sesli Mesaj',
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    } else {
      final msg = messageModel.message;
      if (msg != null && msg.startsWith('GIFT_')) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: const [
            Icon(Icons.card_giftcard, size: 16.0, color: Colors.grey),
            SizedBox(width: 4.0),
            Text(
              'Hediye',
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );
      }
      return Text(
        msg ?? '',
        overflow: TextOverflow.ellipsis,
      );
    }
  }

  String getDate() {
    final messageModel = last;
    final localTime = messageModel.createdAt.toLocal();
    final difference = DateTime.now().difference(localTime);

    if (difference.inDays >= 7) {
      final String day = localTime.day.toString().padLeft(2, '0');
      final String month = localTime.month.toString().padLeft(2, '0');
      final String year = localTime.year.toString();
      return '$day.$month.$year';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} gün önce';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} saat önce';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} dk önce';
    } else {
      return 'biraz önce';
    }
  }

  @override
  String toString() {
    return 'ChatModel(id: $id, user1: $user1, user2: $user2, unreadCount: $unreadCount, createdAtHuman: $createdAtHuman, user: $user, last: $last)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatModel &&
        other.id == id &&
        other.user1 == user1 &&
        other.user2 == user2 &&
        other.unreadCount == unreadCount &&
        other.createdAtHuman == createdAtHuman &&
        other.user == user &&
        other.last == last;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        user1.hashCode ^
        user2.hashCode ^
        unreadCount.hashCode ^
        createdAtHuman.hashCode ^
        user.hashCode ^
        last.hashCode;
  }
}
