import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/chat_model.dart';
import '../providers/chats_provider.dart';
import '../providers/user_provider.dart';
import '../providers/chat_detail_provider.dart';
import '../screens/ChatDetail/chat_detail.dart';
import 'cached_avatar.dart';

class ChatTile extends StatelessWidget {
  final ChatModel chat;

  const ChatTile({
    super.key,
    required this.chat,
  });

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final isMyMessage = chat.last.fromId == userProvider.user?.id;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChangeNotifierProvider<ChatDetailProvider>(
              create: (context) => ChatDetailProvider()..getMessages(chat.id),
              child: ChatDetail(chat: chat),
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20.0),
        child: Row(
          children: [
            CachedAvatar(
              imageUrl: chat.user.avatar,
              radius: 48.0,
            ),
            const SizedBox(width: 15.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    chat.user.name,
                    style: const TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 5.0),
                  chat.getLastMessageWidget(),
                ],
              ),
            ),
            const SizedBox(width: 10.0),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  chat.getDate(),
                  style: const TextStyle(
                    fontSize: 12.0,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 5.0),
                if (chat.unreadCount > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(6.0),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFE3C72),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${chat.unreadCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ] else if (isMyMessage) ...[
                  Image.asset(
                    'lib/assets/images/seen.png',
                    width: 16.0,
                    height: 16.0,
                  ),
                ] else ...[
                  const SizedBox(height: 16.0),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
