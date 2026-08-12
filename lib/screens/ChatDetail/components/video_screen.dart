import 'package:flutter/material.dart';
import '../../../widgets/video_player_widget.dart';

class VideoScreen extends StatelessWidget {
  final String url;

  const VideoScreen({
    super.key,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0.0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: VideoPlayerWidget(
          url: url,
          autoPlay: true,
        ),
      ),
    );
  }
}
