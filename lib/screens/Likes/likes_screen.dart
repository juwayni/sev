import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/like_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/buy_premium_dialog.dart';
import 'components/likes_header.dart';
import 'components/liked_users_grid.dart';
import 'components/viewers_grid.dart';

class LikesScreen extends StatefulWidget {
  const LikesScreen({super.key});

  @override
  State<LikesScreen> createState() => _LikesScreenState();
}

class _LikesScreenState extends State<LikesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getData();
    });
  }

  void _getData() {
    final likeProvider = Provider.of<LikeProvider>(context, listen: false);
    likeProvider.getLikeMe();
    likeProvider.getViews();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final currentUser = userProvider.user;
    final bool isPremium = currentUser?.isPremium ?? false;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10.0),
                const LikesTabBar(),
                const SizedBox(height: 20.0),
                const LikesHeader(),
                const SizedBox(height: 10.0),
                if (!isPremium) ...[
                  const SizedBox(height: 10.0),
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => const BuyPremiumDialog(),
                      );
                    },
                    child: Container(
                      height: 82.0,
                      padding: const EdgeInsets.all(12.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15.0),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFF5A5F),
                            Color(0xFFFE3C72),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFE3C72).withOpacity(0.3),
                            blurRadius: 10.0,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Image.asset(
                            'lib/assets/images/crown_2.png',
                            height: 50.0,
                            errorBuilder: (context, error, stackTrace) => const Icon(
                              Icons.star,
                              color: Colors.white,
                              size: 40.0,
                            ),
                          ),
                          const SizedBox(width: 12.0),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Premium Üye Ol',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: 16.0,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2.0),
                                Text(
                                  'VIP üye ol, kısıtlamalara takılmadan özgürce sohbet et!',
                                  style: GoogleFonts.inter(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 11.0,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          Container(
                            padding: const EdgeInsets.all(5.0),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_ios,
                              size: 14.0,
                              color: Color(0xFFFE3C72),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20.0),
                ],
                const Expanded(
                  child: TabBarView(
                    children: [
                      LikedUsersGrid(),
                      ViewersGrid(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LikesTabBar extends StatelessWidget {
  const LikesTabBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44.0,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
            width: 1.0,
          ),
        ),
      ),
      child: TabBar(
        tabs: const [
          Tab(text: 'Beğeniler'),
          Tab(text: 'Ziyaretçiler'),
        ],
        isScrollable: false,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorColor: const Color(0xFFFE3C72),
        indicatorWeight: 2.0,
        labelColor: const Color(0xFFFE3C72),
        unselectedLabelColor: Colors.grey,
        labelStyle: GoogleFonts.inter(
          fontSize: 14.0,
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 14.0,
          fontWeight: FontWeight.normal,
        ),
      ),
    );
  }
}
