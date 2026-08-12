import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/models/chat_model.dart';
import 'package:sevgilim_app/models/message_model.dart';
import 'package:sevgilim_app/providers/chats_provider.dart';
import 'package:sevgilim_app/providers/socket_provider.dart';
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/providers/chat_detail_provider.dart';
import 'package:sevgilim_app/screens/ChatDetail/chat_detail.dart';
import 'package:sevgilim_app/utils/snackbar.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class NotificationService {
  static final NotificationService instance = NotificationService._internal();

  late final FirebaseMessaging _messaging;
  GlobalKey<NavigatorState>? _navigatorKey;
  bool _initialized = false;
  RemoteMessage? _pendingMessage;

  NotificationService._internal() {
    _messaging = FirebaseMessaging.instance;
  }

  factory NotificationService() {
    return instance;
  }

  Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;
    if (_initialized) return;

    try {
      await _messaging.requestPermission();
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      FirebaseMessaging.onMessage.listen((message) {
        _handleMessage(message, openedFromNotification: false);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _handleMessage(message, openedFromNotification: true);
      });

      _messaging.onTokenRefresh.listen((token) {
        _onTokenRefresh(token);
      });

      final RemoteMessage? initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        _pendingMessage = initialMessage;
      }

      await getToken();
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('FCM token alınamadı: $e');
      return null;
    }
  }

  Future<void> _onTokenRefresh(String token) async {
    try {
      final context = _navigatorKey?.currentContext;
      if (context == null) return;

      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.getUser(); // Updates token in backend or refreshes user
    } catch (e) {
      debugPrint('Yenilenen token backend ile paylaşılamadı: $e');
    }
  }

  Future<void> _handleMessage(RemoteMessage message, {bool openedFromNotification = false}) async {
    try {
      final Map<String, dynamic> data = message.data;
      final Map<String, dynamic>? messageData = _parseDynamicMap(data['message']);
      final Map<String, dynamic>? senderUser = _parseDynamicMap(data['sender_user']);

      if (messageData == null || senderUser == null) return;

      final String senderName = senderUser['name']?.toString() ?? 'Yeni bildirim';
      final String type = messageData['ctype']?.toString() ?? '';

      String msgContent = '';
      if (type == 'media' || type == 'imageurl') {
        msgContent = 'Medya gönderdi';
      } else if (type == 'voice') {
        msgContent = 'Sesli mesaj gönderdi';
      } else if (type == 'story') {
        msgContent = 'Hikayenize yanıt verdi';
      } else {
        msgContent = messageData['message']?.toString() ?? 'Yeni mesajınız var';
      }

      final context = _navigatorKey?.currentContext;
      final bool inBackground = _navigatorKey?.currentState == null;

      if (openedFromNotification || inBackground) {
        await _navigateToChat(senderUser, messageData);
      } else {
        // Foreground message
        if (context != null) {
          final String? avatarUrl = senderUser['avatar']?.toString();
          MySnackbar.showMessage(
            msgContent,
            senderName,
            avatarUrl,
            () => _navigateToChat(senderUser, messageData),
          );
        }
      }

      if (type == 'new-message') {
        await _pushMessageToProviders(messageData);
      }
    } catch (e) {
      debugPrint('Push message handling error: $e');
    }
  }

  Future<void> _pushMessageToProviders(Map<String, dynamic> messageData) async {
    try {
      final context = _navigatorKey?.currentContext;
      if (context == null) return;

      final MessageModel messageModel = MessageModel.fromMap(messageData);
      // Ensure local message alignment is left (incoming)
      final incomingMessage = MessageModel(
        id: messageModel.id,
        conversationId: messageModel.conversationId,
        fromId: messageModel.fromId,
        toId: messageModel.toId,
        ctype: messageModel.ctype,
        message: messageModel.message,
        media: messageModel.media,
        createdAtHuman: messageModel.createdAtHuman,
        pos: 'left',
        readAt: messageModel.readAt,
        createdAt: messageModel.createdAt,
        isCensored: messageModel.isCensored,
      );

      final socketProvider = Provider.of<SocketProvider>(context, listen: false);
      socketProvider.addMessageToActiveChat(incomingMessage);
    } catch (e) {
      debugPrint('ChatDetailProvider mesaj güncelleme hatası: $e');
    }
  }

  Future<void> _navigateToChat(Map<String, dynamic> senderUser, Map<String, dynamic> messageData) async {
    final context = _navigatorKey?.currentContext;
    if (context == null) return;

    final int senderId = int.tryParse(senderUser['id']?.toString() ?? '') ?? 0;
    if (senderId == 0) return;

    final chatsProvider = Provider.of<ChatsProvider>(context, listen: false);

    bool chatExists = chatsProvider.chats.any((chat) => chat.user.id == senderId);
    if (!chatExists) {
      await chatsProvider.getChats();
    }

    final ChatModel activeChat = chatsProvider.chats.firstWhere(
      (chat) => chat.user.id == senderId,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChangeNotifierProvider<ChatDetailProvider>(
          create: (context) => ChatDetailProvider(),
          child: ChatDetail(chat: activeChat),
        ),
      ),
    );
  }

  Future<void> subscribeToRelated() async {
    try {
      final context = _navigatorKey?.currentContext;
      if (context == null) {
        debugPrint('NotificationService: navigatorKey mevcut değil, topic aboneliği atlandı.');
        return;
      }

      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final user = userProvider.user;
      if (user == null) return;

      String genderTopic = 'other';
      if (user.gender == 0) {
        genderTopic = 'female';
      } else if (user.gender == 1) {
        genderTopic = 'male';
      }

      await _messaging.subscribeToTopic(genderTopic);
    } catch (e) {
      debugPrint('FCM topic abonelik hatası: $e');
    }
  }

  Future<void> processPendingNotification() async {
    if (_pendingMessage != null) {
      final message = _pendingMessage!;
      _pendingMessage = null;
      await _handleMessage(message, openedFromNotification: true);
    }
  }

  Map<String, dynamic>? _parseDynamicMap(dynamic val) {
    if (val == null) return null;
    if (val is Map<String, dynamic>) return val;
    try {
      final decoded = json.decode(val.toString());
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (e) {
      debugPrint('Push payload parse edilemedi: $e');
    }
    return null;
  }
}
