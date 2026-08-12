import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../providers/like_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../widgets/pulse_loading.dart';
import '../../../widgets/buy_premium_dialog.dart';
import '../../UserProfile/user_profile.dart';

class ViewersGrid extends StatelessWidget {
  const ViewersGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final likeProvider = Provider.of<LikeProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final currentUser = userProvider.user;
    final bool isPremium = currentUser?.isPremium ?? false;

    // Filter out our own profile from the visitors list
    final visitors = List.from(likeProvider.visitors);
    if (currentUser != null) {
      visitors.removeWhere((element) => element.id == currentUser.id);
    }

    if (visitors.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'lib/assets/images/sorry.png',
              height: 160.0,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.sentiment_dissatisfied,
                size: 80.0,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 30.0),
            const Text(
              'Henüz hiç ziyaretçiniz yok.',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16.0,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 200.0),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 15.0,
              mainAxisSpacing: 15.0,
              childAspectRatio: 0.70,
            ),
            itemCount: visitors.length,
            itemBuilder: (context, index) {
              final visitor = visitors[index];
              final String displayName = isPremium ? visitor.name : visitor.getBlockedName();

              return GestureDetector(
                onTap: () {
                  if (isPremium) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UserProfile(user: visitor),
                      ),
                    );
                  } else {
                    showDialog(
                      context: context,
                      builder: (context) => const BuyPremiumDialog(),
                    );
                  }
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15.0),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: visitor.avatar,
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
                      if (!isPremium) ...[
                        BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
                          child: Container(
                            color: Colors.black.withOpacity(0.4),
                          ),
                        ),
                        Center(
                          child: Image.asset(
                            'lib/assets/images/visit.png',
                            height: 35.0,
                            width: 35.0,
                            errorBuilder: (context, error, stackTrace) => const Icon(
                              Icons.visibility,
                              color: Colors.white,
                              size: 35.0,
                            ),
                          ),
                        ),
                      ],
                      Positioned(
                        bottom: 10.0,
                        left: 10.0,
                        right: 10.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 5.0,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          child: Text(
                            displayName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.0,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
