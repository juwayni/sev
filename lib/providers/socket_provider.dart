import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/models/message_model.dart';
import 'package:sevgilim_app/providers/chat_detail_provider.dart';
import 'package:sevgilim_app/providers/chats_provider.dart';
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/services/dio_service.dart';
import 'package:sevgilim_app/services/socket_service.dart';
import 'package:sevgilim_app/utils/debouncer.dart';

class PresenceInfo {
  final bool isOnline;
  final DateTime? lastSeen;

  const PresenceInfo({required this.isOnline, this.lastSeen});
}

class SocketProvider extends ChangeNotifier {
  final SocketService _socketService = SocketService();
  bool _isConnected = false;

  /// Live presence overrides received over the socket, keyed by user id.
  /// Falls back to whatever UserModel.isOnline/lastSeen the REST API
  /// returned (e.g. in the chat list) until a live update arrives.
  final Map<int, PresenceInfo> _presence = {};

  /// Returns the best known presence for [userId], or null if we have no
  /// live data yet (caller should fall back to the user's last known
  /// REST-fetched state).
  PresenceInfo? presenceOf(int userId) => _presence[userId];

  void _onPresenceEvent(dynamic payload) {
    if (payload is! Map) return;
    final userId = int.tryParse(payload['user_id']?.toString() ?? '');
    if (userId == null) return;

    final bool isOnline = payload['online'] == true;
    final DateTime? lastSeen =
        payload['last_seen'] != null ? DateTime.tryParse(payload['last_seen'].toString()) : null;

    _presence[userId] = PresenceInfo(isOnline: isOnline, lastSeen: lastSeen);
    notifyListeners();
  }

  void addMessageToActiveChat(MessageModel message) {
    final activeChatProvider = _activeChatDetailProvider;
    if (activeChatProvider != null) {
      activeChatProvider.addNewMessage(message);
    }
  }
  bool _isConnecting = false;
  bool _isPaused = false;
  bool _callbacksSetup = false;

  int? _userId;
  int? _activeRoomId;
  int? activeRoomPartnerId;

  final Debouncer _chatListDebouncer = Debouncer(const Duration(milliseconds: 500));
  final Debouncer _markAsReadDebouncer = Debouncer(const Duration(seconds: 1));
  final Debouncer _fetchMissedMessagesDebouncer = Debouncer(const Duration(seconds: 2));

  final List<ChatDetailProvider> _activeChatDetailProviders = [];
  final StreamController<void> _connectionRestoredController = StreamController<void>.broadcast();

  Timer? _fallbackTimer;

  bool get isConnected => _isConnected;
  bool get isConnecting => _isConnecting;
  bool get isPaused => _isPaused;
  int? get activeRoomId => _activeRoomId;
  Stream<void> get onConnectionRestored => _connectionRestoredController.stream;

  SocketProvider() {
    _setupCallbacks();
  }

  void _setupCallbacks() {
    if (_callbacksSetup) return;

    // Hook the service's real connection/disconnection events back to us,
    // instead of guessing state right after issuing connect().
    _socketService.onConnectedCallback = onConnected;
    _socketService.onDisconnectedCallback = onDisconnected;

    _callbacksSetup = true;
  }

  Future<void> connect(int userId) async {
    _userId = userId;
    _isPaused = false;
    _isConnecting = true;
    notifyListeners();

    try {
      await _socketService.connect();
      // onConnected() is now invoked by the service's onConnectedCallback
      // once the socket has actually connected, not optimistically here.
    } catch (e) {
      onConnectError(e);
    }
  }

  Future<void> reconnect(int userId) async {
    await disconnect();
    await connect(userId);
  }

  Future<void> disconnect() async {
    _stopFallbackPolling();
    _activeRoomId = null;
    activeRoomPartnerId = null;
    _userId = null;
    _isConnected = false;
    _isConnecting = false;
    _socketService.disconnect();
    notifyListeners();
  }

  void pause() {
    _isPaused = true;
    _isConnected = false;
    _isConnecting = false;
    _stopFallbackPolling();
    _socketService.softDisconnect();
    notifyListeners();
  }

  Future<void> joinRoom(int roomId, int partnerId) async {
    if (_activeRoomId == roomId) return;

    if (_activeRoomId != null) {
      leaveRoom();
    }

    _activeRoomId = roomId;
    activeRoomPartnerId = partnerId;

    if (_isConnected) {
      _subscribeToRoom(roomId);
    } else {
      debugPrint('[SocketProvider] Not connected, room $roomId will be joined after connect');
      _startFallbackPolling();
    }
  }

  void leaveRoom() {
    if (_activeRoomId == null) return;

    final String roomChannel = _roomChannelFor(_activeRoomId!);
    _socketService.unsubscribe(roomChannel);

    _activeRoomId = null;
    activeRoomPartnerId = null;
    _stopFallbackPolling();
    _markAsReadDebouncer.cancel();
    _chatListDebouncer.cancel();
    _fetchMissedMessagesDebouncer.cancel();
    debugPrint('[SocketProvider] Left room');
  }

  /// Builds the shared room channel name for a chat between the current
  /// user and [otherUserId]. Normalized (sorted) so BOTH sides compute the
  /// exact same channel string regardless of who's "from"/"to" — matching
  /// the backend's `room.{min}-{max}` broadcast convention.
  String _roomChannelFor(int otherUserId) {
    if (_userId == null) return 'room.$otherUserId';
    final ids = [_userId!, otherUserId]..sort();
    return 'room.${ids[0]}-${ids[1]}';
  }

  void _subscribeToRoom(int roomId) {
    final String roomChannel = _roomChannelFor(roomId);
    _socketService.subscribe(roomChannel);

    _socketService.listen(roomChannel, 'CreateMessageEvent', (payload) {
      _onCreateMessageEvent(payload);
    });

    _socketService.listen(roomChannel, 'MessageCensoredEvent', (payload) {
      _onMessageCensoredEvent(payload);
    });

    debugPrint('[SocketProvider] Listening on $roomChannel');
  }

  void onConnected() {
    _isConnected = true;
    _isConnecting = false;
    _isPaused = false;
    notifyListeners();

    debugPrint('[SocketProvider] Connected — subscribing to channels');
    _stopFallbackPolling();

    if (_userId != null) {
      _socketService.subscribe('chats.$_userId');
      _socketService.listen('chats.$_userId', 'ConversationEvent', (_) {
        _onConversationEvent();
      });
    }

    _socketService.subscribe('presence');
    _socketService.listen('presence', 'PresenceEvent', (payload) {
      _onPresenceEvent(payload);
    });

    if (_activeRoomId != null) {
      _subscribeToRoom(_activeRoomId!);
    }

    _fetchMissedMessagesDebouncer.run(() {
      _fetchMissedMessages();
    });

    _connectionRestoredController.add(null);
  }

  void onDisconnected() {
    _isConnected = false;
    _isConnecting = false;
    notifyListeners();

    debugPrint('[SocketProvider] Disconnected');
    if (!_isPaused && _activeRoomId != null) {
      _startFallbackPolling();
    }
  }

  void onConnectError(dynamic error) {
    _isConnecting = false;
    notifyListeners();
    debugPrint('[SocketProvider] Bağlantı hatası: $error');
  }

  void _onCreateMessageEvent(dynamic payload) {
    try {
      debugPrint('[SocketProvider] CreateMessageEvent received');
      final context = navigatorKey.currentContext;
      if (context == null) return;

      if (payload is Map<String, dynamic>) {
        final messageData = payload['message'];
        if (messageData == null) return;

        final MessageModel rawMessage = MessageModel.fromMap(messageData as Map<String, dynamic>);

        final userProvider = Provider.of<UserProvider>(context, listen: false);
        final MessageModel incomingMessage = rawMessage.copyWith(
          pos: rawMessage.fromId == userProvider.user?.id ? 'right' : 'left',
        );

        final activeChatProvider = _activeChatDetailProvider;
        if (activeChatProvider != null) {
          activeChatProvider.addNewMessage(incomingMessage);
        }

        _debounceMarkAsRead();
      }
    } catch (e) {
      debugPrint('[SocketProvider] Error parsing CreateMessageEvent: $e');
    }
  }

  void _onMessageCensoredEvent(dynamic payload) {
    try {
      debugPrint('[SocketProvider] MessageCensoredEvent received');
      if (payload is Map<String, dynamic>) {
        final messageId = int.tryParse(payload['message_id']?.toString() ?? '') ?? 0;
        final isCensored = payload['is_censored'] == true;

        if (messageId == 0) return;

        final activeChatProvider = _activeChatDetailProvider;
        if (activeChatProvider != null) {
          activeChatProvider.updateMessageCensor(messageId, isCensored);
        }
      }
    } catch (e) {
      debugPrint('[SocketProvider] Error parsing MessageCensoredEvent: $e');
    }
  }

  void _onConversationEvent() {
    debugPrint('[SocketProvider] ConversationEvent received');
    _chatListDebouncer.run(() {
      _refreshChatList();
    });
  }

  Future<void> _refreshChatList() async {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    try {
      final chatsProvider = Provider.of<ChatsProvider>(context, listen: false);
      await chatsProvider.getChats();
      _updateUnreadBadge(context, chatsProvider);
      debugPrint('[SocketProvider] Chat list refreshed');
    } catch (e) {
      debugPrint('[SocketProvider] Error refreshing chat list: $e');
    }
  }

  Future<void> _fetchMissedMessages() async {
    final context = navigatorKey.currentContext;
    if (context == null || _activeRoomId == null) return;

    try {
      final activeChatProvider = _activeChatDetailProvider;
      if (activeChatProvider != null) {
        await activeChatProvider.getMessages(_activeRoomId!);
        debugPrint('[SocketProvider] Fetched missed messages');
      }
    } catch (e) {
      debugPrint('[SocketProvider] Error fetching missed messages: $e');
    }
  }

  void _startFallbackPolling() {
    if (_fallbackTimer != null) return;

    debugPrint('[SocketProvider] Starting fallback polling');
    _fallbackTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      _fetchMissedMessages();
    });
  }

  void _stopFallbackPolling() {
    if (_fallbackTimer != null) {
      _fallbackTimer!.cancel();
      _fallbackTimer = null;
      debugPrint('[SocketProvider] Fallback polling stopped');
    }
  }

  void _debounceMarkAsRead() {
    _markAsReadDebouncer.run(() {
      final context = navigatorKey.currentContext;
      if (context == null || _activeRoomId == null) return;

      DioService().request('conversations/$_activeRoomId', method: Method.PUT).then((_) {
        final chatsProvider = Provider.of<ChatsProvider>(context, listen: false);
        chatsProvider.updateChatUnreadCount(_activeRoomId!);
        _updateUnreadBadge(context, chatsProvider);
      });
    });
  }

  void _updateUnreadBadge(BuildContext context, ChatsProvider chatsProvider) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final int unreadCount = chatsProvider.chats.fold(0, (sum, chat) => sum + (chat.unreadCount));
    userProvider.updateUnreadCount(unreadCount);
  }

  void registerChatDetailProvider(ChatDetailProvider provider) {
    if (!_activeChatDetailProviders.contains(provider)) {
      _activeChatDetailProviders.add(provider);
    }
  }

  void unregisterChatDetailProvider(ChatDetailProvider provider) {
    _activeChatDetailProviders.remove(provider);
  }

  void flushMarkAsRead() {
    _markAsReadDebouncer.flush();
  }

  ChatDetailProvider? get _activeChatDetailProvider {
    return _activeChatDetailProviders.isNotEmpty ? _activeChatDetailProviders.last : null;
  }

  @override
  void dispose() {
    _connectionRestoredController.close();
    _chatListDebouncer.cancel();
    _markAsReadDebouncer.cancel();
    _fetchMissedMessagesDebouncer.cancel();
    _stopFallbackPolling();
    super.dispose();
  }
}
