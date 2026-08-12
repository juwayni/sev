import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../UserProfile/user_profile.dart';
import 'components/story_page_view.dart';
import '../../models/story_preview.dart';

enum IndicatorAnimationCommand {
  pause,
  resume,
}

class StoryView extends StatefulWidget {
  final List<StoryPreview> stories;
  final int initialIndex;

  const StoryView({
    super.key,
    required this.stories,
    required this.initialIndex,
  });

  @override
  _StoryViewState createState() => _StoryViewState();
}

class _StoryViewState extends State<StoryView> {
  late PageController _pageController;
  late ValueNotifier<IndicatorAnimationCommand> indicatorAnimationController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    indicatorAnimationController = ValueNotifier<IndicatorAnimationCommand>(IndicatorAnimationCommand.resume);
  }

  @override
  void dispose() {
    _pageController.dispose();
    indicatorAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          bottom: false,
          child: GestureDetector(
            onVerticalDragUpdate: (details) {
              if (details.primaryDelta != null && details.primaryDelta!.abs() > 20) {
                Navigator.of(context).pop();
              }
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.stories.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              itemBuilder: (context, index) {
                final storyPreview = widget.stories[index];
                return StoryPageView(
                  storyPreview: storyPreview,
                  onPageLimitReached: () {
                    if (_currentIndex < widget.stories.length - 1) {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                      );
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  onPrevPageLimitReached: () {
                    if (_currentIndex > 0) {
                      _pageController.previousPage(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                      );
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  onUserTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UserProfile(user: storyPreview.user),
                      ),
                    ).then((_) {
                      indicatorAnimationController.value = IndicatorAnimationCommand.resume;
                    });
                  },
                  indicatorAnimationController: indicatorAnimationController,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
