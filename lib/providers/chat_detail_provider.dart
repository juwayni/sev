import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/models/message_model.dart';
import 'package:sevgilim_app/models/pending_message.dart';
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/services/cache_manager.dart';
import 'package:sevgilim_app/services/image_compress_service.dart';
import 'package:sevgilim_app/services/dio_service.dart';
import 'package:sevgilim_app/utils/image_helper.dart';

class ChatDetailProvider extends ChangeNotifier {
  List<MessageModel> _messages = [];
  List<PendingMessage> _pendingMessages = [];
  bool _isLoading = false;
  bool _isSending = false;
  int? _conversationId;
  dio.CancelToken? _cancelToken;
  bool _isDisposed = false;

  final TextEditingController textController = TextEditingController();

  List<MessageModel> get messages => _messages;
  List<PendingMessage> get pendingMessages => _pendingMessages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  int? get conversationId => _conversationId;

  void addNewMessage(MessageModel message) {
    if (message.conversationId != _conversationId) {
      debugPrint('[ChatDetailProvider] Message conversationId mismatch');
      return;
    }

    final exists = _messages.any((m) => m.id == message.id);
    if (!exists) {
      _messages.add(message);
      notifyListeners();
    }
  }

  void updateMessageCensor(int messageId, bool isCensored) {
    final idx = _messages.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      _messages[idx] = _messages[idx].copyWith(isCensored: isCensored);
      notifyListeners();
    }
  }

  Future<void> getMessages(int convId) async {
    if (_cancelToken != null) {
      _cancelToken!.cancel('Sohbet degistirildi');
    }
    _cancelToken = dio.CancelToken();
    _conversationId = convId;

    if (_messages.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      final response = await DioService().request(
        'conversations/$convId',
        cancelToken: _cancelToken,
      );

      _isLoading = false;
      notifyListeners();

      if (response.isSuccessful && response.data != null) {
        final list = response.data['results'];
        if (list is List) {
          final int? myId = _currentUserId();
          _messages = list.map((item) {
            final msg = MessageModel.fromMap(item as Map<String, dynamic>);
            return msg.copyWith(pos: (myId != null && msg.fromId == myId) ? 'right' : 'left');
          }).toList();
          notifyListeners();
        }
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('getMessages error: $e');
    }
  }

  /// Sends the plain-text message currently in [textController] to
  /// [partnerId]'s conversation. Clears the field on success and leaves the
  /// text intact (so the user can retry) on failure.
  Future<void> sendMessage(int partnerId) async {
    final String text = textController.text.trim();
    if (text.isEmpty || _isSending) return;

    _isSending = true;
    notifyListeners();

    try {
      final response = await DioService().request(
        'conversations/$partnerId',
        method: Method.POST,
        data: {
          'ctype': 'text',
          'message': text,
        },
      );

      _isSending = false;

      if (response.isSuccessful && response.data != null) {
        final data = response.data;
        _updateCreditFromResponse(data);

        final info = data['info'];
        if (info != null) {
          final msgModel = MessageModel.fromMap(info as Map<String, dynamic>).copyWith(pos: 'right');
          _messages.add(msgModel);
        }
        textController.clear();
        notifyListeners();
      } else {
        notifyListeners();
        debugPrint('sendMessage failed: ${response.message}');
      }
    } catch (e) {
      _isSending = false;
      notifyListeners();
      debugPrint('sendMessage error: $e');
    }
  }

  /// Sends an image or video file to [partnerId]'s conversation.
  /// Images are compressed client-side before upload; videos arrive
  /// already compressed from [MyImagePicker.pickVideo].
  Future<void> sendMediaMessage(int partnerId, File file, {bool isVideo = false}) async {
    await _cleanupStalePendings();

    final String ctype = isVideo ? 'video' : 'image';
    final double aspectRatio = isVideo ? 16 / 9 : await ImageCompressService.getAspectRatio(file);

    final String uuid = 'pending_${DateTime.now().microsecondsSinceEpoch}';
    final pending = PendingMessage(
      uuid: uuid,
      partnerId: partnerId,
      file: file,
      status: PendingStatus.sending,
      aspectRatio: aspectRatio,
      ctype: ctype,
    );

    _pendingMessages.add(pending);
    notifyListeners();

    try {
      // Videos are pre-compressed by the picker; only images need it here.
      final File? fileToSend = isVideo ? file : await ImageCompressService.compressForChat(file, uuid);

      if (fileToSend == null || _isDisposed || pending.isCancelled) {
        _cleanupPending(pending);
        return;
      }

      pending.compressedFile = fileToSend;
      await _uploadPending(pending, ctype);
    } catch (e) {
      pending.status = PendingStatus.failed;
      notifyListeners();
      debugPrint('sendMediaMessage error: $e');
    }
  }

  /// Sends a recorded voice note. No client-side compression needed —
  /// flutter_sound's AAC output is already small.
  Future<void> sendVoiceMessage(int partnerId, File file) async {
    await _cleanupStalePendings();

    final String uuid = 'pending_${DateTime.now().microsecondsSinceEpoch}';
    final pending = PendingMessage(
      uuid: uuid,
      partnerId: partnerId,
      file: file,
      status: PendingStatus.sending,
      ctype: 'voice',
    );
    pending.compressedFile = file;

    _pendingMessages.add(pending);
    notifyListeners();

    try {
      await _uploadPending(pending, 'voice');
    } catch (e) {
      pending.status = PendingStatus.failed;
      notifyListeners();
      debugPrint('sendVoiceMessage error: $e');
    }
  }

  /// Sends a gift to [partnerId]. [giftId] must be a key from [Gifts.giftData]
  /// (e.g. 'gift-3'); [price] is that gift's credit cost. Credits are only
  /// spent if the backend confirms the send — never charged speculatively.
  /// Uses the `GIFT_{id}` message-text convention the chat bubble UI already
  /// recognizes (see chat_detail.dart's `msg.startsWith('GIFT_')` check).
  Future<bool> sendGift(BuildContext context, int partnerId, String giftId, int price) async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    if ((userProvider.user?.credit ?? 0) < price) {
      return false;
    }

    try {
      final response = await DioService().request(
        'conversations/$partnerId',
        method: Method.POST,
        data: {
          'ctype': 'text',
          'message': 'GIFT_$giftId',
        },
      );

      if (response.isSuccessful && response.data != null) {
        final data = response.data;

        // Only spend credits once the gift has actually been delivered.
        final spent = await userProvider.useFeature(price);
        if (!spent) {
          // Backend accepted the message but credit deduction failed —
          // still show the message (it was sent) but surface the balance
          // mismatch via a refreshed profile fetch.
          await userProvider.getUser();
        } else {
          _updateCreditFromResponse(data);
        }

        final info = data['info'];
        if (info != null) {
          final msgModel = MessageModel.fromMap(info as Map<String, dynamic>).copyWith(pos: 'right');
          _messages.add(msgModel);
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('sendGift error: $e');
      return false;
    }
  }

  @Deprecated('Use sendMediaMessage(partnerId, file) instead')
  Future<void> sendImageMessage(File file, int partnerId) {
    return sendMediaMessage(partnerId, file);
  }

  Future<void> retryImageMessage(PendingMessage pending) => retryMediaMessage(pending);

  Future<void> retryMediaMessage(PendingMessage pending) async {
    pending.status = PendingStatus.sending;
    pending.progressNotifier.value = 0.0;
    pending.isCancelled = false;
    notifyListeners();

    try {
      await _uploadPending(pending, pending.ctype);
    } catch (e) {
      pending.status = PendingStatus.failed;
      notifyListeners();
      debugPrint('retryMediaMessage error: $e');
    }
  }

  /// Shared upload path used by both the first send attempt and retries.
  Future<void> _uploadPending(PendingMessage pending, String ctype) async {
    final File fileToUpload = pending.compressedFile ?? pending.file;

    final cancelToken = dio.CancelToken();
    pending.cancelToken = cancelToken;

    final formData = dio.FormData.fromMap({
      'ctype': ctype,
      'media': await dio.MultipartFile.fromFile(fileToUpload.path),
    });

    // Videos are larger, so give them a longer upload timeout than images.
    final timer = Timer(Duration(seconds: ctype == 'video' ? 300 : 180), () {
      cancelToken.cancel('Upload zaman asimi');
    });

    final response = await DioService().request(
      'conversations/${pending.partnerId}',
      method: Method.POST,
      data: formData,
      cancelToken: cancelToken,
      options: dio.Options(contentType: 'multipart/form-data'),
    );

    timer.cancel();

    if (_isDisposed) {
      _cleanupPending(pending);
      return;
    }

    if (response.isSuccessful && response.data != null) {
      _cleanupPending(pending);

      final data = response.data;
      _updateCreditFromResponse(data);

      final info = data['info'];
      if (info != null) {
        final msgModel = MessageModel.fromMap(info as Map<String, dynamic>).copyWith(pos: 'right');
        _messages.add(msgModel);
        notifyListeners();

        // Inject into cache to prevent image flickering on re-render.
        if (ctype == 'image') {
          await _injectIntoCache(msgModel.media, fileToUpload);
        }
      }
    } else {
      pending.status = PendingStatus.failed;
      notifyListeners();
    }
  }

  void cancelPendingMessage(PendingMessage pending) {
    pending.isCancelled = true;
    if (pending.status == PendingStatus.sending && pending.cancelToken != null) {
      pending.cancelToken!.cancel('Kullanici iptal etti');
    }
    _cleanupPending(pending);
  }

  List<PendingMessage> pendingsForChat(int partnerId) {
    return _pendingMessages.where((p) => p.partnerId == partnerId).toList();
  }

  void clearMessages() {
    if (_cancelToken != null) {
      _cancelToken!.cancel('Mesajlar temizlendi');
      _cancelToken = null;
    }
    _messages.clear();
    _pendingMessages.clear();
    notifyListeners();
  }

  Future<void> _injectIntoCache(String? mediaUrl, File file) async {
    if (mediaUrl == null || mediaUrl.isEmpty) return;
    try {
      final cacheKey = ImageHelper.chatThumbnail(mediaUrl);
      await SevgilimCacheManager.instance.putFile(cacheKey, await file.readAsBytes());
      await SevgilimCacheManager.instance.putFile(mediaUrl, await file.readAsBytes());
    } catch (e) {
      debugPrint('injectIntoCache error: $e');
    }
  }

  int? _currentUserId() {
    final context = navigatorKey.currentContext;
    if (context == null) return null;
    try {
      return Provider.of<UserProvider>(context, listen: false).user?.id;
    } catch (e) {
      return null;
    }
  }

  /// Whenever sending a message costs credits, the backend includes the
  /// user's resulting balance in the response (`credit`). We sync that
  /// straight into UserProvider so the credit shown in the UI (top bar,
  /// profile, etc.) never drifts out of sync with what was actually spent.
  void _updateCreditFromResponse(Map<String, dynamic> data) {
    final dynamic creditRaw = data['credit'] ?? data['user_credit'] ?? data['balance'];
    if (creditRaw == null) return;

    final int? newCredit = int.tryParse(creditRaw.toString());
    if (newCredit == null) return;

    final context = navigatorKey.currentContext;
    if (context == null) return;

    try {
      Provider.of<UserProvider>(context, listen: false).setLocalCredit(newCredit);
    } catch (e) {
      debugPrint('_updateCreditFromResponse error: $e');
    }
  }

  void _cleanupPending(PendingMessage pending) {
    _safeDeleteFile(pending.compressedFile);
    _pendingMessages.removeWhere((p) => p.uuid == pending.uuid);
    pending.progressNotifier.dispose();
    notifyListeners();
  }

  Future<void> _cleanupStalePendings() async {
    _pendingMessages.removeWhere((p) {
      if (p.status == PendingStatus.failed) {
        _safeDeleteFile(p.compressedFile);
        p.progressNotifier.dispose();
        return true;
      }
      return false;
    });
  }

  Future<void> _safeDeleteFile(File? file) async {
    if (file != null && await file.exists()) {
      try {
        await file.delete();
      } catch (e) {
        debugPrint('safeDeleteFile error: $e');
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (_cancelToken != null) {
      _cancelToken!.cancel('Provider dispose edildi');
    }
    for (var pending in _pendingMessages) {
      pending.cancelToken?.cancel('Provider dispose edildi');
      _safeDeleteFile(pending.compressedFile);
      pending.progressNotifier.dispose();
    }
    textController.dispose();
    super.dispose();
  }
}
