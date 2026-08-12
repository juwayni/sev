import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../models/message_model.dart';
import '../../../providers/user_provider.dart';
import '../../../providers/util_provider.dart';
import '../../../widgets/buy_credit_dialog.dart';
import 'image_detail.dart';

class ImageMessage extends StatefulWidget {
  final MessageModel message;
  final bool isMe;

  const ImageMessage({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  _ImageMessageState createState() => _ImageMessageState();
}

class _ImageMessageState extends State<ImageMessage> {
  bool _isUnlocked = false;

  @override
  void initState() {
    super.initState();
    _isUnlocked = widget.isMe; // Always unlocked if sent by me
  }

  void _handleUnlock(BuildContext context) async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final utilProvider = Provider.of<UtilProvider>(context, listen: false);

    final cost = utilProvider.imageShowCost;
    final currentCredits = userProvider.user?.credit ?? 0;

    if (currentCredits < cost) {
      showDialog(
        context: context,
        builder: (context) => BuyCreditDialog(neededCredit: cost - currentCredits),
      );
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Görseli Aç'),
            content: Text('Bu görseli açmak için $cost jeton ödemek ister misiniz?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('İptal'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Evet'),
              ),
            ],
          );
        },
      );

      if (confirm == true) {
        await userProvider.useFeature(cost);
        setState(() {
          _isUnlocked = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isUnlocked) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ImageDetail(url: widget.message.media),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12.0),
          child: CachedNetworkImage(
            imageUrl: widget.message.media,
            width: 150.0,
            height: 150.0,
            fit: BoxFit.cover,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(),
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey.shade200,
              child: const Icon(Icons.broken_image),
            ),
          ),
        ),
      );
    } else {
      return GestureDetector(
        onTap: () => _handleUnlock(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12.0),
          child: Container(
            width: 150.0,
            height: 150.0,
            color: Colors.grey.shade300,
            child: const Center(
              child: Icon(
                Icons.lock_outline,
                size: 36.0,
                color: Colors.grey,
              ),
            ),
          ),
        ),
      );
    }
  }
}
