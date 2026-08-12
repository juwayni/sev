import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoPlayerWidget extends StatefulWidget {
  final String url;
  final bool autoPlay;

  const VideoPlayerWidget({
    super.key,
    required this.url,
    this.autoPlay = false,
  });

  @override
  _VideoPlayerWidgetState createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late VideoPlayerController controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    initVideoPlayerController();
  }

  Future<void> initVideoPlayerController() async {
    if (widget.url.startsWith('http://') || widget.url.startsWith('https://')) {
      controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    } else {
      controller = VideoPlayerController.file(File(widget.url));
    }
    try {
      await controller.initialize();
      setState(() {
        _isInitialized = true;
      });
      if (widget.autoPlay) {
        await controller.play();
      }
    } catch (e) {
      debugPrint('initVideoPlayerController error: $e');
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialized && controller.value.isInitialized) {
      return AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: VideoPlayer(controller),
      );
    } else {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
  }
}
