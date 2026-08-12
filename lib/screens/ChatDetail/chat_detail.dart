import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/chat_model.dart';
import '../../models/message_model.dart';
import '../../models/pending_message.dart';
import '../../providers/chat_detail_provider.dart';
import '../../providers/socket_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/voice_record_provider.dart';
import '../../utils/image_picker.dart';
import '../../utils/presence_helper.dart';
import '../../utils/snackbar.dart';
import '../../widgets/my_textfield.dart';
import 'components/voice_message.dart';
import 'components/video_message.dart';
import 'components/image_message.dart';
import 'components/other_options.dart';
import 'components/confirm_image.dart';
import 'components/pending_image_message.dart';
import 'components/gift_picker.dart';

class ChatDetail extends StatefulWidget {
  final ChatModel chat;

  const ChatDetail({
    super.key,
    required this.chat,
  });

  @override
  _ChatDetailState createState() => _ChatDetailState();
}

class _ChatDetailState extends State<ChatDetail> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final chatDetailProvider = Provider.of<ChatDetailProvider>(context, listen: false);
      final socketProvider = Provider.of<SocketProvider>(context, listen: false);

      await chatDetailProvider.getMessages(widget.chat.id);
      _scrollToBottom();

      if (!mounted) return;
      // roomId and partnerId are both "the other user's id" in this app's
      // convention (see ChatModel.id / conversations/:id addressing).
      socketProvider.joinRoom(widget.chat.id, widget.chat.id);
    });
  }

  @override
  void dispose() {
    Provider.of<SocketProvider>(context, listen: false).leaveRoom();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showOtherOptions(BuildContext context, ChatDetailProvider chatDetailProvider) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => const OtherOptions(),
    );

    if (result == 'gallery') {
      final file = await MyImagePicker.pickGallery();
      if (file != null && mounted) {
        final confirm = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => ConfirmImage(file: file, isVideo: false),
          ),
        );
        if (confirm == true) {
          await chatDetailProvider.sendMediaMessage(widget.chat.id, file);
          _scrollToBottom();
        }
      }
    } else if (result == 'video') {
      final file = await MyImagePicker.pickVideo();
      if (file != null && mounted) {
        final confirm = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => ConfirmImage(file: file, isVideo: true),
          ),
        );
        if (confirm == true) {
          await chatDetailProvider.sendMediaMessage(widget.chat.id, file, isVideo: true);
          _scrollToBottom();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final chatDetailProvider = Provider.of<ChatDetailProvider>(context);

    // Listen to messages change to auto-scroll
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && chatDetailProvider.messages.isNotEmpty) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leadingWidth: 70.0,
        leading: Row(
          children: [
            const SizedBox(width: 8.0),
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18.0,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: CachedNetworkImageProvider(widget.chat.user.avatar),
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.chat.user.name,
                    style: const TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2.0),
                  Consumer<SocketProvider>(
                    builder: (context, socketProvider, _) {
                      final presence = formatPresence(
                        live: socketProvider.presenceOf(widget.chat.user.id),
                        fallbackOnline: widget.chat.user.isOnline,
                        fallbackLastSeen: widget.chat.user.lastSeen,
                      );
                      final bool isOnline = presence == 'Aktif';
                      return Text(
                        presence,
                        style: TextStyle(
                          fontSize: 11.0,
                          color: isOnline ? Colors.green : Colors.grey,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('lib/assets/images/chat_background.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(15.0),
                itemCount: chatDetailProvider.messages.length + chatDetailProvider.pendingMessages.length,
                itemBuilder: (context, index) {
                  if (index < chatDetailProvider.messages.length) {
                    final message = chatDetailProvider.messages[index];
                    final isMe = message.fromId == userProvider.user?.id;
                    return _buildMessageBubble(message, isMe);
                  } else {
                    final pendingIndex = index - chatDetailProvider.messages.length;
                    final pending = chatDetailProvider.pendingMessages[pendingIndex];
                    return _buildPendingMessageBubble(pending);
                  }
                },
              ),
            ),
            _buildInputBar(context, chatDetailProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe) {
    Widget bubbleContent;

    if (message.isCensored) {
      bubbleContent = const Text(
        'Bu mesaj güvenlik gereği silindi.',
        style: TextStyle(
          fontStyle: FontStyle.italic,
          color: Colors.grey,
        ),
      );
    } else if (message.ctype == 'media' || message.ctype == 'imageurl') {
      bubbleContent = ImageMessage(message: message, isMe: isMe);
    } else if (message.ctype == 'voice') {
      bubbleContent = VoiceMessage(message: message, isMe: isMe);
    } else if (message.ctype == 'video') {
      bubbleContent = VideoMessage(message: message, isMe: isMe);
    } else {
      final msg = message.message ?? '';
      if (msg.startsWith('GIFT_')) {
        bubbleContent = Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.card_giftcard, color: Color(0xFFFE3C72)),
            SizedBox(width: 8.0),
            Text(
              'Sana bir hediye gönderdi!',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        );
      } else {
        bubbleContent = Text(
          msg,
          style: TextStyle(
            color: isMe ? Colors.white : Colors.black87,
            fontSize: 15.0,
          ),
        );
      }
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: isMe
              ? const Color(0xFFFE3C72)
              : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15.0),
            topRight: const Radius.circular(15.0),
            bottomLeft: Radius.circular(isMe ? 15.0 : 0.0),
            bottomRight: Radius.circular(isMe ? 0.0 : 15.0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 3.0,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            bubbleContent,
            const SizedBox(height: 4.0),
            Text(
              message.createdAtHuman ?? '',
              style: TextStyle(
                fontSize: 10.0,
                color: isMe ? Colors.white70 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingMessageBubble(PendingMessage pending) {
    Widget content;
    if (pending.ctype == 'image') {
      content = PendingImageMessage(file: pending.compressedFile ?? pending.file);
    } else if (pending.ctype == 'video') {
      content = _buildPendingMediaPlaceholder(Icons.videocam, 'Video gönderiliyor');
    } else if (pending.ctype == 'voice') {
      content = _buildPendingMediaPlaceholder(Icons.mic, 'Ses kaydı gönderiliyor');
    } else {
      content = Text(
        pending.file.path,
        style: const TextStyle(color: Colors.white70),
      );
    }

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        padding: const EdgeInsets.all(12.0),
        decoration: const BoxDecoration(
          color: Color(0x9EFE3C72),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(15.0),
            topRight: Radius.circular(15.0),
            bottomLeft: Radius.circular(15.0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            content,
            const SizedBox(height: 4.0),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (pending.status == PendingStatus.failed) ...[
                  const Icon(Icons.error_outline, size: 12.0, color: Colors.white),
                  const SizedBox(width: 4.0),
                  const Text(
                    'Gönderilemedi',
                    style: TextStyle(fontSize: 10.0, color: Colors.white),
                  ),
                ] else ...[
                  const SizedBox(
                    width: 10.0,
                    height: 10.0,
                    child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white54),
                  ),
                  const SizedBox(width: 4.0),
                  const Text(
                    'Gönderiliyor...',
                    style: TextStyle(fontSize: 10.0, color: Colors.white54),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingMediaPlaceholder(IconData icon, String label) {
    return Container(
      width: 160.0,
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28.0),
          const SizedBox(height: 6.0),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 11.0),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(BuildContext context, ChatDetailProvider chatDetailProvider) {
    final voiceProvider = Provider.of<VoiceRecordProvider>(context);

    if (voiceProvider.isRecording) {
      return _buildRecordingBar(context, voiceProvider, chatDetailProvider);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
      color: Colors.white,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.card_giftcard, color: Color(0xFFFE3C72)),
            onPressed: () => _showGiftPicker(context, chatDetailProvider),
          ),
          IconButton(
            icon: Image.asset(
              'lib/assets/images/gallery.png',
              width: 24.0,
              height: 24.0,
              errorBuilder: (context, error, stackTrace) => const Icon(Icons.add, color: Colors.grey),
            ),
            onPressed: () => _showOtherOptions(context, chatDetailProvider),
          ),
          Expanded(
            child: MyTextField(
              controller: chatDetailProvider.textController,
              hintText: 'Mesajınızı yazınız...',
              margin: EdgeInsets.zero,
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: chatDetailProvider.textController,
            builder: (context, value, _) {
              if (value.text.trim().isNotEmpty) {
                return IconButton(
                  icon: Image.asset(
                    'lib/assets/images/chat-send.png',
                    width: 24.0,
                    height: 24.0,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.send, color: Color(0xFFFE3C72)),
                  ),
                  onPressed: () async {
                    await chatDetailProvider.sendMessage(widget.chat.id);
                    _scrollToBottom();
                  },
                );
              }

              return GestureDetector(
                onLongPressStart: (_) => _startRecording(context, voiceProvider),
                child: IconButton(
                  icon: const Icon(Icons.mic, color: Color(0xFFFE3C72)),
                  onPressed: () {}, // hold to record; tapping alone does nothing
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingBar(
    BuildContext context,
    VoiceRecordProvider voiceProvider,
    ChatDetailProvider chatDetailProvider,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      color: Colors.white,
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              voiceProvider.clear();
            },
            child: const Icon(Icons.delete_outline, color: Colors.grey),
          ),
          const SizedBox(width: 12.0),
          const Icon(Icons.fiber_manual_record, color: Colors.red, size: 14.0),
          const SizedBox(width: 8.0),
          Text(
            voiceProvider.recorderTxt,
            style: const TextStyle(fontSize: 15.0, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          const Text(
            'Göndermek için bırakın',
            style: TextStyle(fontSize: 12.0, color: Colors.grey),
          ),
          const SizedBox(width: 12.0),
          GestureDetector(
            onTap: () => _stopAndSendRecording(context, voiceProvider, chatDetailProvider),
            child: Container(
              padding: const EdgeInsets.all(10.0),
              decoration: const BoxDecoration(
                color: Color(0xFFFE3C72),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send, color: Colors.white, size: 18.0),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startRecording(BuildContext context, VoiceRecordProvider voiceProvider) async {
    try {
      await voiceProvider.init();
      await voiceProvider.startRecorder();
    } catch (e) {
      if (mounted) {
        MySnackbar.show('Mikrofon izni gerekiyor');
      }
    }
  }

  Future<void> _stopAndSendRecording(
    BuildContext context,
    VoiceRecordProvider voiceProvider,
    ChatDetailProvider chatDetailProvider,
  ) async {
    await voiceProvider.stopRecorder();
    final String? path = voiceProvider.recordedPaths[11];

    if (path != null && await voiceProvider.fileExists(path)) {
      await chatDetailProvider.sendVoiceMessage(widget.chat.id, File(path));
      _scrollToBottom();
    }
    voiceProvider.clear();
  }

  void _showGiftPicker(BuildContext context, ChatDetailProvider chatDetailProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => GiftPicker(
        onGiftSelected: (giftId, price) async {
          Navigator.pop(context);
          final success = await chatDetailProvider.sendGift(context, widget.chat.id, giftId, price);
          if (!context.mounted) return;
          if (success) {
            _scrollToBottom();
          } else {
            MySnackbar.show('Hediye gönderilemedi. Krediniz yetersiz olabilir.');
          }
        },
      ),
    );
  }
}
