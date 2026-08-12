import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/chats_provider.dart';
import '../../widgets/chat_tile.dart';
import '../../widgets/pulse_loading.dart';
import 'components/chat_header.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ChatsProvider>(context, listen: false).getChats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatsProvider = Provider.of<ChatsProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const ChatHeader(),
            Expanded(
              child: chatsProvider.isLoading && chatsProvider.chats.isEmpty
                  ? const Center(child: PulseLoading(size: 60.0))
                  : chatsProvider.chats.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(
                                  'lib/assets/images/sorry.png',
                                  height: 100.0,
                                  errorBuilder: (context, error, stackTrace) => const Icon(
                                    Icons.chat_bubble_outline,
                                    size: 60.0,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 20.0),
                                const Text(
                                  'Üzgünüz.',
                                  style: TextStyle(
                                    fontSize: 20.0,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 10.0),
                                const Text(
                                  'Henüz mesajiniz yok.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16.0,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () async {
                            await chatsProvider.getChats();
                          },
                          color: const Color(0xFFFE3C72),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(15.0),
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: chatsProvider.chats.length,
                            itemBuilder: (context, index) {
                              final chat = chatsProvider.chats[index];
                              return ChatTile(chat: chat);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
