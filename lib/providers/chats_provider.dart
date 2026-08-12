import 'package:flutter/material.dart';
import 'package:sevgilim_app/models/chat_model.dart';
import 'package:sevgilim_app/services/dio_service.dart';

class ChatsProvider extends ChangeNotifier {
  List<ChatModel> _chats = [];
  bool _isLoading = false;
  String _testStr = '';

  List<ChatModel> get chats => _chats;
  bool get isLoading => _isLoading;
  String get testStr => _testStr;

  Future<void> getChats() async {
    if (_chats.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      final response = await DioService().request('conversations');
      _isLoading = false;
      notifyListeners();

      if (response.isSuccessful && response.data != null) {
        final list = response.data['results'];
        if (list is List) {
          final parsedChats = list
              .where((item) => (item as Map<String, dynamic>)['user'] != null)
              .map((item) => ChatModel.fromMap(item as Map<String, dynamic>))
              .toList();

          // Sort descending by last message created_at
          parsedChats.sort((a, b) {
            final aTime = a.last?.createdAt;
            final bTime = b.last?.createdAt;
            if (aTime == null && bTime == null) return 0;
            if (aTime == null) return 1;
            if (bTime == null) return -1;
            return bTime.compareTo(aTime);
          });

          _chats = parsedChats;
          notifyListeners();
        }
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('getChats error: $e');
    }
  }

  void updateChatUnreadCount(int roomId) {
    bool updated = false;
    for (var chat in _chats) {
      if (chat.id == roomId) {
        if (chat.unreadCount != 0) {
          chat.unreadCount = 0;
          updated = true;
        }
        break;
      }
    }
    if (updated) {
      notifyListeners();
    }
  }
}
