import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:sevgilim_app/services/dio_service.dart' show apiBaseUrl;
import 'package:sevgilim_app/services/secure_storage_service.dart';

/// Realtime transport for the app.
///
/// Cloudflare Workers (this app's backend — see /backend) don't support the
/// actual Socket.IO/Engine.IO wire protocol, so this talks to the backend's
/// Durable Object over a **plain native WebSocket** with a small JSON
/// envelope instead:
///
///   Client -> Server:  {"op":"subscribe","channel":"room.3-7"}
///                       {"op":"unsubscribe","channel":"room.3-7"}
///   Server -> Client:   {"event":"CreateMessageEvent","channel":"room.3-7","data":{...}}
///
/// The public API (connect/subscribe/unsubscribe/listen/disconnect) is kept
/// identical to the previous Socket.IO-based implementation on purpose, so
/// SocketProvider didn't need to change.
class _ChannelListener {
  final String event;
  final dynamic Function(dynamic payload) handler;

  _ChannelListener(this.event, this.handler);
}

class SocketService {
  static final SocketService _instance = SocketService._internal();

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final Set<String> _channels = {};
  final Map<String, List<_ChannelListener>> _channelListeners = {};
  Completer<void>? _connectCompleter;
  Timer? _pingTimer;
  bool _isConnected = false;

  /// Called whenever the socket actually establishes (or re-establishes)
  /// a connection. SocketProvider hooks into this instead of guessing
  /// connection state from when `connect()` was merely *called*.
  void Function()? onConnectedCallback;

  /// Called whenever the socket disconnects, for any reason.
  void Function()? onDisconnectedCallback;

  SocketService._internal();

  factory SocketService() {
    return _instance;
  }

  bool get isConnected => _isConnected;

  /// Connects and resolves only once the socket has actually connected
  /// (or the connection attempt fails), so callers know the real state
  /// instead of assuming success right after issuing the command.
  Future<void> connect() async {
    if (_isConnected) {
      debugPrint('[Socket] Already connected');
      return;
    }

    final SecureStorageService storage = SecureStorageService();
    final String? token = await storage.get('token');
    if (token == null || token.isEmpty) {
      debugPrint('[Socket] No auth token, cannot connect');
      throw Exception('No auth token');
    }

    _connectCompleter = Completer<void>();

    final wsUrl = _buildWsUrl(token);

    try {
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      await _channel!.ready;
    } catch (e) {
      _connectCompleter?.completeError(Exception('Socket connect error: $e'));
      return _connectCompleter!.future.timeout(const Duration(seconds: 15));
    }

    _isConnected = true;
    _channels.clear();
    debugPrint('[Socket] Connected → $wsUrl');

    _subscription = _channel!.stream.listen(
      _onMessage,
      onDone: () {
        debugPrint('[Socket] Disconnected');
        _isConnected = false;
        _pingTimer?.cancel();
        onDisconnectedCallback?.call();
      },
      onError: (err) {
        debugPrint('[Socket] Stream error: $err');
        _isConnected = false;
        _pingTimer?.cancel();
        onDisconnectedCallback?.call();
      },
      cancelOnError: true,
    );

    _startPing();

    if (_connectCompleter != null && !_connectCompleter!.isCompleted) {
      _connectCompleter!.complete();
    }
    onConnectedCallback?.call();

    return _connectCompleter!.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw Exception('Socket connect timeout'),
    );
  }

  /// Converts the HTTP(S) API base URL into a ws(s):// URL pointing at the
  /// backend's /ws route, carrying the auth token as a query param (native
  /// WebSocket handshakes can't set custom headers from Dart/browsers).
  String _buildWsUrl(String token) {
    final apiUri = Uri.parse(apiBaseUrl);
    final scheme = apiUri.scheme == 'https' ? 'wss' : 'ws';
    return Uri(
      scheme: scheme,
      host: apiUri.host,
      port: apiUri.hasPort ? apiUri.port : null,
      path: '/ws',
      queryParameters: {'token': token},
    ).toString();
  }

  void _startPing() {
    _pingTimer?.cancel();
    // Keeps the connection (and any intermediate proxies) alive.
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_isConnected) {
        _send({'op': 'ping'});
      }
    });
  }

  void _send(Map<String, dynamic> data) {
    if (_channel == null || !_isConnected) return;
    try {
      _channel!.sink.add(json.encode(data));
    } catch (e) {
      debugPrint('[Socket] Send error: $e');
    }
  }

  void _onMessage(dynamic raw) {
    try {
      final decoded = json.decode(raw as String);
      if (decoded is! Map<String, dynamic>) return;

      final String? event = decoded['event']?.toString();
      final String? channel = decoded['channel']?.toString();
      final dynamic data = decoded['data'];

      if (event == null || event == 'pong') return;
      if (channel == null) return;

      final listeners = _channelListeners[channel] ?? [];
      for (final listener in listeners) {
        if (listener.event == event) {
          listener.handler(data);
        }
      }
    } catch (e) {
      debugPrint('[Socket] Error handling message: $e');
    }
  }

  void subscribe(String channelName) {
    _channels.add(channelName);
    _send({'op': 'subscribe', 'channel': channelName});
    debugPrint('[Socket] Subscribed → $channelName');
  }

  void unsubscribe(String channelName) {
    _send({'op': 'unsubscribe', 'channel': channelName});
    _channels.remove(channelName);
    _channelListeners.remove(channelName);
    debugPrint('[Socket] Unsubscribed ← $channelName');
  }

  void listen(String channelName, String eventName, dynamic Function(dynamic payload) handler) {
    final listener = _ChannelListener(eventName, handler);
    _channelListeners.putIfAbsent(channelName, () => []).add(listener);
  }

  void softDisconnect() {
    _subscription?.cancel();
    _channel?.sink.close();
    _pingTimer?.cancel();
    _isConnected = false;
    _channels.clear();
    _channelListeners.clear();
    debugPrint('[Socket] Soft disconnected');
  }

  void disconnect() {
    _subscription?.cancel();
    _channel?.sink.close();
    _pingTimer?.cancel();
    _channel = null;
    _isConnected = false;
    _channels.clear();
    _channelListeners.clear();
    debugPrint('[Socket] Disconnected & cleaned up');
  }
}
