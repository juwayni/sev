import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/story_provider.dart';
import '../../../widgets/buttons/square_button.dart';

class StoriesHeader extends StatelessWidget {
  const StoriesHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final storyProvider = Provider.of<StoryProvider>(context, listen: false);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Hikayeler',
            style: TextStyle(
              fontSize: 20.0,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          Row(
            children: [
              DefaultSquareButton(
                onPressed: () {
                  storyProvider.createStory();
                },
                child: Image.asset(
                  'lib/assets/images/add.png',
                  height: 26.0,
                  width: 26.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
