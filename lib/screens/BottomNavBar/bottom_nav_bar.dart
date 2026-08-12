import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/bottom_nav_bar_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/socket_provider.dart';
import '../../providers/util_provider.dart';
import '../../services/dio_service.dart';

class BottomNavBar extends StatefulWidget {
  const BottomNavBar({super.key});

  @override
  _BottomNavBarState createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initSocket();
  }

  Future<void> _initSocket() async {
    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      if (userProvider.user != null) {
        final socketProvider = Provider.of<SocketProvider>(context, listen: false);
        socketProvider.connect(userProvider.user!.id);
      }
    } catch (e) {
      debugPrint('[BottomNavBar] initSocket error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final socketProvider = Provider.of<SocketProvider>(context, listen: false);

    if (state == AppLifecycleState.resumed) {
      debugPrint('[BottomNavBar] App resumed → socket reconnecting');
      socketProvider.reconnect();
      _refreshOnResume();
    } else if (state == AppLifecycleState.paused) {
      debugPrint('[BottomNavBar] App paused → socket paused');
      socketProvider.disconnect();
    }
  }

  Future<void> _refreshOnResume() async {
    try {
      await DioService.init();
      if (mounted) {
        await Provider.of<UserProvider>(context, listen: false).getUser();
        if (mounted) {
          await Provider.of<UtilProvider>(context, listen: false).getAppSettings();
        }
      }
    } catch (e) {
      debugPrint('[BottomNavBar] refreshOnResume error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomProvider = Provider.of<BottomNavBarProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    final List<String> iconNames = [
      'new_home',
      'new_story',
      'new_like',
      'new_chats',
      'new_user',
    ];

    final List<String> labels = [
      'Anasayfa',
      'Hikayeler',
      'Beğeniler',
      'Mesajlar',
      'Profilim',
    ];

    return Scaffold(
      body: IndexedStack(
        index: bottomProvider.currentIndex,
        children: bottomProvider.screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.15),
              blurRadius: 10.0,
              spreadRadius: 2.0,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: bottomProvider.currentIndex,
          onTap: (index) {
            bottomProvider.setCurrentIndex(index);
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFFFE3C72),
          unselectedItemColor: Colors.grey,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          selectedLabelStyle: const TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 11.0,
          ),
          items: List.generate(5, (index) {
            final isSelected = bottomProvider.currentIndex == index;
            final iconName = isSelected
                ? '${iconNames[index]}_s.png'
                : '${iconNames[index]}.png';
            final assetPath = 'lib/assets/images/bottom/$iconName';

            Widget iconWidget = Image.asset(
              assetPath,
              width: 24.0,
              height: 24.0,
              errorBuilder: (context, error, stackTrace) {
                // Fallback icons if assets don't exist
                final List<IconData> fallbackIcons = [
                  Icons.home,
                  Icons.play_circle_outline,
                  Icons.favorite_border,
                  Icons.chat_bubble_outline,
                  Icons.person_outline,
                ];
                final List<IconData> fallbackSelectedIcons = [
                  Icons.home,
                  Icons.play_circle_filled,
                  Icons.favorite,
                  Icons.chat_bubble,
                  Icons.person,
                ];
                return Icon(
                  isSelected ? fallbackSelectedIcons[index] : fallbackIcons[index],
                  size: 24.0,
                  color: isSelected ? const Color(0xFFFE3C72) : Colors.grey,
                );
              },
            );

            // Add unread messages badge on Chats Tab (index 3)
            if (index == 3 && userProvider.unreadCount > 0) {
              iconWidget = Badge(
                label: Text('${userProvider.unreadCount}'),
                backgroundColor: const Color(0xFFFE3C72),
                child: iconWidget,
              );
            }

            return BottomNavigationBarItem(
              icon: iconWidget,
              label: labels[index],
            );
          }),
        ),
      ),
    );
  }
}
