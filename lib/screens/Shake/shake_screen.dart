import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lottie/lottie.dart';
import '../../models/user_model.dart';
import '../../models/chat_model.dart';
import '../../models/message_model.dart';
import '../../providers/data_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/blurred_progress_indicator.dart';
import '../../widgets/pulse_loading.dart';
import '../../widgets/gradient_text.dart';
import '../../widgets/buttons/default_button.dart';
import '../ChatDetail/chat_detail.dart';
import '../../providers/chat_detail_provider.dart';

class ShakeScreen extends StatefulWidget {
  const ShakeScreen({super.key});

  @override
  State<ShakeScreen> createState() => _ShakeScreenState();
}

class _ShakeScreenState extends State<ShakeScreen> {
  bool _isMatching = false;
  UserModel? _matchedUser;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _matchAUser();
    });
  }

  void _matchAUser() async {
    setState(() {
      _isMatching = true;
      _matchedUser = null;
    });

    // Romantically simulate matchmaking delay
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final currentUser = userProvider.user;

    List<UserModel> pool = [];

    // Attempt to match from near users first
    if (dataProvider.users.isNotEmpty) {
      pool = List<UserModel>.from(dataProvider.users);
    } else {
      await dataProvider.getUsers();
      if (mounted && dataProvider.users.isNotEmpty) {
        pool = List<UserModel>.from(dataProvider.users);
      }
    }

    // Filter out current user from pool
    if (currentUser != null) {
      pool.removeWhere((user) => user.id == currentUser.id);
    }

    if (pool.isNotEmpty) {
      final random = Random();
      final index = random.nextInt(pool.length);
      setState(() {
        _matchedUser = pool[index];
        _isMatching = false;
      });
    } else {
      setState(() {
        _matchedUser = null;
        _isMatching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final currentUser = userProvider.user;

    return BlurredProgressIndicator(
      isLoading: _isMatching,
      text: 'Eşleşme sağlanıyor...',
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: _matchedUser != null
              ? _buildMatchFoundScreen(currentUser!)
              : _buildNoMatchScreen(),
        ),
      ),
    );
  }

  Widget _buildMatchFoundScreen(UserModel currentUser) {
    final images = _matchedUser!.images.isNotEmpty ? _matchedUser!.images : [_matchedUser!.avatar];

    return Stack(
      children: [
        // Romantic background overlay
        Positioned.fill(
          child: Image.asset(
            'lib/assets/images/bg.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: Colors.pink.shade50.withOpacity(0.5),
            ),
          ),
        ),

        // Main match UI content
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),

                // Match Header Title
                const Center(
                  child: GradientText(
                    'EŞLEŞMEN BULUNDU!',
                    style: TextStyle(
                      fontSize: 26.0,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 50.0),

                // Beautiful overlapping profile pictures with tilt rotation
                Center(
                  child: SizedBox(
                    height: 180.0,
                    width: 300.0,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Left User avatar (Logged-in User) tilted left
                        Transform.rotate(
                          angle: -0.1745, // -10 degrees
                          child: _buildAvatarFrame(currentUser.avatar),
                        ),

                        // Right User avatar (Matched User) tilted right
                        Transform.rotate(
                          angle: 0.1745, // 10 degrees
                          child: _buildAvatarFrame(images[0]),
                        ),

                        // Centered Love Heart Badge Overlay
                        Positioned(
                          bottom: 0,
                          child: Image.asset(
                            'lib/assets/images/kalp.png',
                            height: 35.0,
                            errorBuilder: (context, error, stackTrace) => const Icon(
                              Icons.favorite,
                              color: Color(0xFFFE3C72),
                              size: 35.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40.0),

                // Match user text label
                Text(
                  '${_matchedUser!.name}, ${_matchedUser!.getAge()}',
                  style: GoogleFonts.inter(
                    fontSize: 20.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  _matchedUser!.city,
                  style: GoogleFonts.inter(
                    fontSize: 14.0,
                    color: Colors.grey,
                  ),
                ),

                const Spacer(),

                // "Mesaj Gönder" Button
                DefaultButton(
                  text: 'Mesaj Gönder',
                  onPressed: () {
                    final ChatModel chat = ChatModel(
                      id: _matchedUser!.id,
                      user1: currentUser.id,
                      user2: _matchedUser!.id,
                      unreadCount: 0,
                      createdAtHuman: '',
                      user: _matchedUser!,
                      last: MessageModel(
                        id: 0,
                        conversationId: _matchedUser!.id,
                        fromId: currentUser.id,
                        toId: _matchedUser!.id,
                        ctype: 'text',
                        message: '',
                        media: '',
                        createdAtHuman: '',
                        pos: 'right',
                        createdAt: DateTime.now(),
                        isCensored: false,
                      ),
                    );

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChangeNotifierProvider<ChatDetailProvider>(
                          create: (_) => ChatDetailProvider(),
                          child: ChatDetail(chat: chat),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12.0),

                // "Sonraki Eşleşme" Button
                GestureDetector(
                  onTap: _matchAUser,
                  child: Container(
                    height: 56.0,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(5.0),
                      border: Border.all(color: Colors.grey.shade200, width: 1.0),
                    ),
                    child: Center(
                      child: Text(
                        'Sonraki Eşleşme',
                        style: GoogleFonts.inter(
                          color: Colors.black87,
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30.0),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoMatchScreen() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          Lottie.asset(
            'lib/assets/lottie/empty-2.json',
            height: 300.0,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.people_outline,
              size: 100.0,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20.0),
          Text(
            'Kimseyle eşleşemedin.',
            style: GoogleFonts.inter(
              fontSize: 18.0,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
          ),
          const Spacer(),
          DefaultButton(
            text: 'Tekrar Dene',
            onPressed: _matchAUser,
          ),
          const SizedBox(height: 50.0),
        ],
      ),
    );
  }

  Widget _buildAvatarFrame(String url) {
    return Container(
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8.0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: 60.0,
        backgroundColor: Colors.grey.shade100,
        backgroundImage: CachedNetworkImageProvider(url),
      ),
    );
  }
}
