import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/story_provider.dart';
import '../../widgets/blurred_progress_indicator.dart';
import '../../widgets/loading_widget.dart';
import 'components/stories_header.dart';
import '../StoryView/story_view.dart';
import '../../widgets/pulse_loading.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/user_model.dart';
import '../../models/story_preview.dart';

class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key});

  @override
  _StoriesScreenState createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      getStories();
    });
  }

  void getStories() {
    Provider.of<StoryProvider>(context, listen: false).getStories();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StoryProvider>(
      builder: (context, storyProvider, child) {
        final hasStories = storyProvider.stories.isNotEmpty;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const StoriesHeader(),
                Expanded(
                  child: storyProvider.isLoading
                      ? const Center(child: MyLoadingWidget())
                      : !hasStories
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'lib/assets/images/sorry.png',
                                    height: 160.0,
                                  ),
                                  const SizedBox(height: 30.0),
                                  const Text(
                                    'Üzgünüz.',
                                    style: TextStyle(
                                      fontSize: 20.0,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 10.0),
                                  const Text('Henüz hikaye yok.'),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () async {
                                await storyProvider.getStories();
                              },
                              child: GridView.builder(
                                padding: const EdgeInsets.all(10.0),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 8.0,
                                  mainAxisSpacing: 8.0,
                                  childAspectRatio: 0.7,
                                ),
                                itemCount: storyProvider.stories.length,
                                itemBuilder: (context, index) {
                                  final storyPreview = storyProvider.stories[index];
                                  return GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => StoryView(
                                            stories: storyProvider.stories,
                                            initialIndex: index,
                                          ),
                                        ),
                                      );
                                    },
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10.0),
                                      child: _StoryCard(storyPreview: storyPreview),
                                    ),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StoryCard extends StatelessWidget {
  final StoryPreview storyPreview;

  const _StoryCard({super.key, required this.storyPreview});

  @override
  Widget build(BuildContext context) {
    final firstStory = storyPreview.stories.isNotEmpty ? storyPreview.stories.first : null;
    final hasUnwatched = storyPreview.stories.any((s) => s.watched == false);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (firstStory != null)
          CachedNetworkImage(
            imageUrl: firstStory.file,
            fit: BoxFit.cover,
            placeholder: (context, url) => PulseLoading(
              borderRadius: BorderRadius.circular(10.0),
            ),
            errorWidget: (context, url, error) => Image.asset(
              'lib/assets/images/default_profile.png',
              fit: BoxFit.cover,
            ),
          ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withOpacity(0.4),
                Colors.transparent,
              ],
            ),
          ),
        ),
        Positioned(
          left: 10.0,
          bottom: 10.0,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: hasUnwatched
                      ? const LinearGradient(
                          colors: [Color(0xFFFE3C72), Color(0xFFFF7854)],
                        )
                      : null,
                  color: !hasUnwatched ? Colors.grey : null,
                ),
                child: CircleAvatar(
                  radius: 20.0,
                  backgroundImage: CachedNetworkImageProvider(storyPreview.user.avatar),
                ),
              ),
              const SizedBox(width: 5.0),
              Text(
                storyPreview.user.getFirstName(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
