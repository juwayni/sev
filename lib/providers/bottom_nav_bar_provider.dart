import 'package:flutter/material.dart';
import 'package:sevgilim_app/screens/Home/home_screen.dart';
import 'package:sevgilim_app/screens/Stories/stories_screen.dart';
import 'package:sevgilim_app/screens/Likes/likes_screen.dart';
import 'package:sevgilim_app/screens/Chat/chat_screen.dart';
import 'package:sevgilim_app/screens/Profile/profile_screen.dart';

class BottomNavBarProvider extends ChangeNotifier {
  int _currentIndex = 0;

  final List<Widget> screens = [
    const HomeScreen(),
    const StoriesScreen(),
    const LikesScreen(),
    const ChatScreen(),
    const ProfileScreen(),
  ];

  int get currentIndex => _currentIndex;

  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }
}
