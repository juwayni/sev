import 'package:flutter/material.dart';
import '../../../models/message_model.dart';
import 'video_screen.dart';

class VideoMessage extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const VideoMessage({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VideoScreen(url: message.media),
          ),
        );
      },
      child: Container(
        width: 150.0,
        height: 150.0,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(
              Icons.video_library,
              size: 48.0,
              color: Colors.grey,
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.black26,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(8.0),
              child: const Icon(
                Icons.play_arrow,
                size: 28.0,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
