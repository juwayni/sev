import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/user_model.dart';
import '../../providers/data_provider.dart';
import '../../providers/like_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/filter_bottom_sheet.dart';
import '../../widgets/buy_credit_dialog.dart';
import '../../widgets/pulse_loading.dart';
import '../UserProfile/user_profile.dart';
import '../CreditScreen/credit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<DataProvider>(context, listen: false).getUsers();
    });
  }

  Future<void> _handleLike(UserModel user) async {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final likeProvider = Provider.of<LikeProvider>(context, listen: false);

    // Optimistically remove the card so the UI feels immediate; the like
    // request happens in the background.
    dataProvider.removeUser(user.id);

    final result = await likeProvider.likeUser(user.id);
    if (!mounted) return;

    if (result.isMatch) {
      _showMatchDialog(user);
    } else if (!result.success && result.message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  Future<void> _handlePass(UserModel user) async {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final likeProvider = Provider.of<LikeProvider>(context, listen: false);

    dataProvider.removeUser(user.id);
    await likeProvider.passUser(user.id);
  }

  void _showMatchDialog(UserModel user) {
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
          '${user.name} de seni beğendi. Şimdi mesajlaşabilirsiniz!',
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
  }

  @override
  Widget build(BuildContext context) {
    final dataProvider = Provider.of<DataProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 10.0),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreditScreen()),
                );
              },
              child: Image.asset(
                'lib/assets/images/wallet.png',
                height: 24.0,
                width: 24.0,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.account_balance_wallet,
                  color: Color(0xFFFE3C72),
                ),
              ),
            ),
            const SizedBox(width: 5.0),
            Text(
              '${userProvider.user?.credit ?? 0}',
              style: const TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 14.0,
              ),
            ),
          ],
        ),
        title: Text(
          'Sevgilim',
          style: GoogleFonts.caveat(
            fontSize: 28.0,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFFE3C72),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Image.asset(
              'lib/assets/images/filter_p.png',
              height: 24.0,
              width: 24.0,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.tune,
                color: Colors.grey,
              ),
            ),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => const FilterBottomSheet(),
              );
            },
          ),
          const SizedBox(width: 10.0),
        ],
      ),
      body: dataProvider.users.isEmpty
          ? const Center(child: PulseLoading(size: 60.0))
          : RefreshIndicator(
              onRefresh: () async {
                await dataProvider.getUsers();
              },
              color: const Color(0xFFFE3C72),
              child: GridView.builder(
                padding: const EdgeInsets.all(12.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 12.0,
                  mainAxisSpacing: 12.0,
                ),
                itemCount: dataProvider.users.length,
                itemBuilder: (context, index) {
                  final user = dataProvider.users[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => UserProfile(user: user),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6.0,
                            spreadRadius: 1.0,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15.0),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: user.avatar,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => const Center(
                                child: PulseLoading(size: 40.0),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: Colors.grey.shade200,
                                child: const Icon(
                                  Icons.person,
                                  size: 40.0,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            // Dark gradient overlay for bottom text readability
                            Positioned(
                              bottom: 0.0,
                              left: 0.0,
                              right: 0.0,
                              height: 60.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Colors.black.withOpacity(0.7),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8.0,
                              left: 8.0,
                              right: 8.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${user.name}, ${user.getAge()}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.0,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      // Verified badge if available
                                      if (user.usergroup == 'verified' || user.token.isNotEmpty) ...[
                                        const SizedBox(width: 4.0),
                                        Image.asset(
                                          'lib/assets/images/verified.png',
                                          height: 16.0,
                                          width: 16.0,
                                          errorBuilder: (context, error, stackTrace) => const Icon(
                                            Icons.verified,
                                            color: Colors.blue,
                                            size: 16.0,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2.0),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        color: Colors.white70,
                                        size: 12.0,
                                      ),
                                      const SizedBox(width: 2.0),
                                      Expanded(
                                        child: Text(
                                          user.city,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11.0,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Like / Pass actions — the matching mechanic
                            // the audit flagged as entirely missing.
                            Positioned(
                              top: 8.0,
                              right: 8.0,
                              child: Column(
                                children: [
                                  _CircleActionButton(
                                    icon: Icons.close,
                                    color: Colors.white,
                                    iconColor: Colors.grey.shade600,
                                    onTap: () => _handlePass(user),
                                  ),
                                  const SizedBox(height: 8.0),
                                  _CircleActionButton(
                                    icon: Icons.favorite,
                                    color: const Color(0xFFFE3C72),
                                    iconColor: Colors.white,
                                    onTap: () => _handleLike(user),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  const _CircleActionButton({
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32.0,
        height: 32.0,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 4.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 18.0, color: iconColor),
      ),
    );
  }
}
