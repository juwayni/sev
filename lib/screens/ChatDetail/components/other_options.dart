import 'package:flutter/material.dart';

class OtherOptions extends StatelessWidget {
  /// When true, shows a "Camera" option too and is used for story creation
  /// (camera / gallery / video), matching the choices StoryProvider expects.
  /// When false (chat attachments), only gallery/video are offered.
  final bool isStory;

  const OtherOptions({super.key, this.isStory = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
      ),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isStory) ...[
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(context, 'camera');
              },
            ),
            const Divider(),
          ],
          ListTile(
            leading: Image.asset(
              'lib/assets/images/gallery_new.png',
              width: 24.0,
              height: 24.0,
              errorBuilder: (context, error, stackTrace) => const Icon(Icons.photo),
            ),
            title: const Text('Galeri'),
            onTap: () {
              Navigator.pop(context, 'gallery');
            },
          ),
          const Divider(),
          ListTile(
            leading: Image.asset(
              'lib/assets/images/video_new.png',
              width: 24.0,
              height: 24.0,
              errorBuilder: (context, error, stackTrace) => const Icon(Icons.videocam),
            ),
            title: const Text('Video'),
            onTap: () {
              Navigator.pop(context, 'video');
            },
          ),
          const Divider(),
          const SizedBox(height: 10.0),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey.shade200,
              elevation: 0.0,
              padding: const EdgeInsets.symmetric(vertical: 14.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.0),
              ),
            ),
            child: const Text(
              'Vazgeç',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 16.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
