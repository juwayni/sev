import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/user_model.dart';
import '../../models/chat_model.dart';
import '../../models/message_model.dart';
import '../../providers/chat_detail_provider.dart';
import '../../providers/like_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/dio_service.dart';
import '../../widgets/pulse_loading.dart';
import '../../widgets/buy_premium_dialog.dart';
import '../../utils/snackbar.dart';
import '../ChatDetail/chat_detail.dart';

class UserProfile extends StatefulWidget {
  final UserModel user;

  const UserProfile({
    super.key,
    required this.user,
  });

  @override
  State<UserProfile> createState() => _UserProfileState();
}

class _UserProfileState extends State<UserProfile> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _recordVisit();
  }

  void _recordVisit() async {
    try {
      await DioService().request('visit/${widget.user.id}', method: Method.POST);
    } catch (e) {
      debugPrint('Error recording visit: $e');
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      final images = widget.user.images.isNotEmpty ? widget.user.images : [widget.user.avatar];
      if (images.length <= 1) return;

      if (_pageController.hasClients) {
        final double? currentPage = _pageController.page;
        if (currentPage != null) {
          final int nextPage = (currentPage.round() + 1) % images.length;
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _showActionSheet(BuildContext context, UserModel user, UserModel? currentUser) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => UserBottomActionSheet(
        user: user,
        currentUser: currentUser,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final currentUser = userProvider.user;
    final bool isPremium = currentUser?.isPremium ?? false;

    final images = widget.user.images.isNotEmpty ? widget.user.images : [widget.user.avatar];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20.0),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.user.name,
          style: GoogleFonts.inter(
            color: Colors.black,
            fontSize: 18.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Image.asset(
              'lib/assets/images/ucnokta.png',
              height: 24.0,
              width: 24.0,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.more_horiz,
                color: Colors.black,
              ),
            ),
            onPressed: () => _showActionSheet(context, widget.user, currentUser),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image PageView with Dots Indicator
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                SizedBox(
                  height: 350.0,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: images.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentPageIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      return CachedNetworkImage(
                        imageUrl: images[index],
                        fit: BoxFit.cover,
                        placeholder: (context, url) => const Center(
                          child: PulseLoading(size: 50.0),
                        ),
                        errorWidget: (context, url, error) => Image.asset(
                          'lib/assets/images/default_profile.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, err, st) => Container(
                            color: Colors.grey.shade200,
                            child: const Icon(
                              Icons.person,
                              size: 100.0,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (images.length > 1)
                  Positioned(
                    bottom: 15.0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(images.length, (index) {
                        return Container(
                          width: 8.0,
                          height: 8.0,
                          margin: const EdgeInsets.symmetric(horizontal: 4.0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _currentPageIndex == index
                                ? const Color(0xFFFE3C72)
                                : Colors.white.withOpacity(0.6),
                          ),
                        );
                      }),
                    ),
                  ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Basic Info Header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${widget.user.name}, ${widget.user.getAge()}',
                          style: GoogleFonts.inter(
                            fontSize: 22.0,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      if (widget.user.usergroup == 'verified' || widget.user.verified == 1)
                        Image.asset(
                          'lib/assets/images/verified.png',
                          height: 24.0,
                          width: 24.0,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.verified,
                            color: Colors.blue,
                            size: 24.0,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4.0),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Colors.grey,
                        size: 16.0,
                      ),
                      const SizedBox(width: 4.0),
                      Text(
                        widget.user.city,
                        style: GoogleFonts.inter(
                          fontSize: 14.0,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 30.0, thickness: 1.0),

                  // About Me Section
                  Text(
                    'Hakkımda',
                    style: GoogleFonts.inter(
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    widget.user.about.isEmpty
                        ? 'Bu kullanıcı hakkında bilgi eklemedi.'
                        : widget.user.about,
                    style: GoogleFonts.inter(
                      fontSize: 14.0,
                      color: Colors.black87,
                      height: 1.4,
                    ),
                  ),
                  const Divider(height: 30.0, thickness: 1.0),

                  // Contact / Social info
                  InstagramWidget(user: widget.user),
                  const SizedBox(height: 12.0),
                  PhoneWidget(user: widget.user),
                  const Divider(height: 40.0, thickness: 1.0),

                  // Interests Wrap
                  if (widget.user.interests.isNotEmpty) ...[
                    Text(
                      'İlgi Alanları',
                      style: GoogleFonts.inter(
                        fontSize: 16.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 12.0),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: widget.user.interests.map((interest) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20.0),
                            border: Border.all(color: Colors.grey.shade200, width: 1.0),
                          ),
                          child: Text(
                            interest.toString(),
                            style: GoogleFonts.inter(
                              fontSize: 13.0,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20.0),
                  ],

                  // Action buttons: like + chat
                  const SizedBox(height: 10.0),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _handleLike(context),
                          child: Container(
                            height: 50.0,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15.0),
                              color: Colors.grey.shade100,
                              border: Border.all(color: const Color(0xFFFE3C72), width: 1.5),
                            ),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.favorite, color: Color(0xFFFE3C72), size: 18.0),
                                  const SizedBox(width: 6.0),
                                  Text(
                                    'Beğen',
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFFFE3C72),
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        flex: 2,
                        child: GestureDetector(
                    onTap: () {
                      final ChatModel chat = ChatModel(
                        id: widget.user.id,
                        user1: currentUser?.id ?? 0,
                        user2: widget.user.id,
                        unreadCount: 0,
                        createdAtHuman: '',
                        user: widget.user,
                        last: MessageModel(
                          id: 0,
                          conversationId: widget.user.id,
                          fromId: currentUser?.id ?? 0,
                          toId: widget.user.id,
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
                    child: Container(
                      height: 50.0,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15.0),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFF5A5F),
                            Color(0xFFFE3C72),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFE3C72).withOpacity(0.3),
                            blurRadius: 8.0,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'Sohbet Et',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 16.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20.0),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleLike(BuildContext context) async {
    final likeProvider = Provider.of<LikeProvider>(context, listen: false);
    final result = await likeProvider.likeUser(widget.user.id);
    if (!mounted) return;

    if (result.isMatch) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
          title: const Text(
            'Eşleştiniz! 🎉',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFFE3C72)),
          ),
          content: Text(
            '${widget.user.name} de seni beğendi. Şimdi mesajlaşabilirsiniz!',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Devam Et'),
            ),
          ],
        ),
      );
    } else if (result.success) {
      MySnackbar.show('Beğenildi');
    } else if (result.message.isNotEmpty) {
      MySnackbar.show(result.message);
    }
  }
}

// Instagram Widget with lock mechanic
class InstagramWidget extends StatefulWidget {
  final UserModel user;

  const InstagramWidget({
    super.key,
    required this.user,
  });

  @override
  State<InstagramWidget> createState() => _InstagramWidgetState();
}

class _InstagramWidgetState extends State<InstagramWidget> {
  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final currentUser = userProvider.user;
    final bool isPremium = currentUser?.isPremium ?? false;

    final String handle = widget.user.instagram ?? '';
    final String displayText = isPremium
        ? (handle.isEmpty ? 'Bu kullanıcı bilgi eklemedi.' : handle)
        : '*********';

    return GestureDetector(
      onTap: () {
        if (isPremium) {
          // If empty, do nothing, otherwise could copy or launch
        } else {
          showDialog(
            context: context,
            builder: (context) => const BuyPremiumDialog(),
          );
        }
      },
      child: Container(
        height: 60.0,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(color: Colors.grey.shade100, width: 1.0),
        ),
        child: Row(
          children: [
            Image.asset(
              'lib/assets/images/instagram.png',
              height: 24.0,
              width: 24.0,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.camera_alt,
                color: Colors.pink,
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(
                displayText,
                style: GoogleFonts.inter(
                  color: Colors.black87,
                  fontSize: 14.0,
                ),
              ),
            ),
            if (!isPremium)
              const Icon(
                Icons.lock,
                color: Colors.grey,
                size: 18.0,
              ),
          ],
        ),
      ),
    );
  }
}

// Telephone Widget with lock mechanic
class PhoneWidget extends StatefulWidget {
  final UserModel user;

  const PhoneWidget({
    super.key,
    required this.user,
  });

  @override
  State<PhoneWidget> createState() => _PhoneWidgetState();
}

class _PhoneWidgetState extends State<PhoneWidget> {
  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final currentUser = userProvider.user;
    final bool isPremium = currentUser?.isPremium ?? false;

    final String telephone = widget.user.telephone;
    final String displayText = isPremium
        ? (telephone.isEmpty ? 'Bu kullanıcı bilgi eklemedi.' : telephone)
        : '05*********';

    return GestureDetector(
      onTap: () {
        if (isPremium) {
          // Actions for premium: call or copy
        } else {
          showDialog(
            context: context,
            builder: (context) => const BuyPremiumDialog(),
          );
        }
      },
      child: Container(
        height: 60.0,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(color: Colors.grey.shade100, width: 1.0),
        ),
        child: Row(
          children: [
            Image.asset(
              'lib/assets/images/call.png',
              height: 24.0,
              width: 24.0,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.phone,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(
                displayText,
                style: GoogleFonts.inter(
                  color: Colors.black87,
                  fontSize: 14.0,
                ),
              ),
            ),
            if (!isPremium)
              const Icon(
                Icons.lock,
                color: Colors.grey,
                size: 18.0,
              ),
          ],
        ),
      ),
    );
  }
}

// Custom CupertinoActionSheet for Reporting & Blocking
class UserBottomActionSheet extends StatelessWidget {
  final UserModel user;
  final UserModel? currentUser;

  const UserBottomActionSheet({
    super.key,
    required this.user,
    required this.currentUser,
  });

  void _reportUser(BuildContext context) async {
    try {
      final response = await DioService().request('report/profile/${user.id}', method: Method.POST);
      if (context.mounted) {
        Navigator.pop(context); // Close bottom sheet
        final message = response.data?['message'] ?? 'Kullanıcı rapor edildi.';
        MySnackbar.show(message);
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        MySnackbar.show('Hata oluştu, lütfen tekrar deneyin.');
      }
    }
  }

  void _blockUser(BuildContext context) async {
    try {
      final response = await DioService().request(
        'report/user/banned',
        method: Method.POST,
        data: {
          'ban_id': user.id,
          'type': 'add',
        },
      );
      if (context.mounted) {
        Navigator.pop(context); // Close action sheet
        Navigator.pop(context); // Close UserProfile screen
        final message = response.data?['message'] ?? 'Kullanıcı engellendi.';
        MySnackbar.show(message);
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        MySnackbar.show('Hata oluştu, lütfen tekrar deneyin.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoActionSheet(
      actions: [
        CupertinoActionSheetAction(
          onPressed: () => _reportUser(context),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(CupertinoIcons.flag, color: Colors.grey),
              SizedBox(width: 8.0),
              Text(
                'Rapor Et',
                style: TextStyle(color: Colors.redAccent),
              ),
            ],
          ),
        ),
        CupertinoActionSheetAction(
          onPressed: () => _blockUser(context),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(CupertinoIcons.nosign, color: Colors.grey),
              SizedBox(width: 8.0),
              Text(
                'Engelle',
                style: TextStyle(color: Colors.redAccent),
              ),
            ],
          ),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(context),
        child: const Text(
          'Vazgeç',
          style: TextStyle(color: Colors.blue),
        ),
      ),
    );
  }
}
