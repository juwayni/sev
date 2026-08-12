import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../models/story_preview.dart';
import '../../../models/story_model.dart';
import '../../../widgets/my_textfield.dart';
import '../../../widgets/pulse_loading.dart';
import '../../../services/dio_service.dart';
import '../../../utils/snackbar.dart';
import '../story_view.dart';

class StoryPageView extends StatefulWidget {
  final StoryPreview storyPreview;
  final VoidCallback onPageLimitReached;
  final VoidCallback onPrevPageLimitReached;
  final VoidCallback onUserTap;
  final ValueNotifier<IndicatorAnimationCommand> indicatorAnimationController;

  const StoryPageView({
    super.key,
    required this.storyPreview,
    required this.onPageLimitReached,
    required this.onPrevPageLimitReached,
    required this.onUserTap,
    required this.indicatorAnimationController,
  });

  @override
  _StoryPageViewState createState() => _StoryPageViewState();
}

class _StoryPageViewState extends State<StoryPageView> with SingleTickerProviderStateMixin {
  late PageController _storyPageController;
  late _StoryStackController _storyStackController;
  late AnimationController _animationController;
  late TextEditingController _replyController;
  late ValueNotifier<bool> _isImageLoading;

  @override
  void initState() {
    super.initState();
    _isImageLoading = ValueNotifier<bool>(false);
    _storyPageController = PageController();
    _replyController = TextEditingController();

    _storyStackController = _StoryStackController(
      initialValue: 0,
      length: widget.storyPreview.stories.length,
      onLimitReached: widget.onPageLimitReached,
      onPrevLimitReached: widget.onPrevPageLimitReached,
    );

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _storyStackController.increment(() {
          _animationController.forward(from: 0.0);
        });
      }
    });

    widget.indicatorAnimationController.addListener(_handleAnimationCommand);
    _storyStackController.addListener(_handleStoryIndexChange);

    _isImageLoading.addListener(() {
      if (!_isImageLoading.value && widget.indicatorAnimationController.value == IndicatorAnimationCommand.resume) {
        _animationController.forward();
      } else {
        _animationController.stop();
      }
    });

    // Mark current story as watched
    _markStoryAsWatched(_storyStackController.value);
  }

  void _handleAnimationCommand() {
    if (widget.indicatorAnimationController.value == IndicatorAnimationCommand.pause) {
      _animationController.stop();
    } else {
      if (!_isImageLoading.value) {
        _animationController.forward();
      }
    }
  }

  void _handleStoryIndexChange() {
    _storyPageController.animateToPage(
      _storyStackController.value,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    _animationController.forward(from: 0.0);
    _markStoryAsWatched(_storyStackController.value);
  }

  void _markStoryAsWatched(int index) {
    if (index >= 0 && index < widget.storyPreview.stories.length) {
      final story = widget.storyPreview.stories[index];
      if (story.watched == false) {
        story.watched = true;
        DioService.instance.request(
          'story/watch/${story.id}',
          method: Method.POST,
        );
      }
    }
  }

  @override
  void dispose() {
    widget.indicatorAnimationController.removeListener(_handleAnimationCommand);
    _storyStackController.removeListener(_handleStoryIndexChange);
    _storyPageController.dispose();
    _storyStackController.dispose();
    _animationController.dispose();
    _replyController.dispose();
    _isImageLoading.dispose();
    super.dispose();
  }

  void _sendReply() async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    final currentStory = widget.storyPreview.stories[_storyStackController.value];
    _replyController.clear();
    FocusScope.of(context).unfocus();

    try {
      final response = await DioService.instance.request(
        'conversations/${widget.storyPreview.user.id}',
        method: Method.POST,
        data: {
          'ctype': 'story',
          'story_id': currentStory.id,
          'message': text,
        },
      );
      if (response.isSuccessful) {
        MySnackbar.show('Hikaye yanıtı gönderildi.');
      }
    } catch (e) {
      debugPrint('Error sending story reply: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Background Image/Video PageView
        PageView.builder(
          controller: _storyPageController,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.storyPreview.stories.length,
          itemBuilder: (context, index) {
            final story = widget.storyPreview.stories[index];
            return CachedNetworkImage(
              imageUrl: story.file,
              fit: BoxFit.cover,
              placeholder: (context, url) {
                _isImageLoading.value = true;
                return Center(
                  child: PulseLoading(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                );
              },
              imageBuilder: (context, imageProvider) {
                _isImageLoading.value = false;
                return Container(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: imageProvider,
                      fit: BoxFit.cover,
                    ),
                  ),
                );
              },
              errorWidget: (context, url, error) {
                _isImageLoading.value = false;
                return Center(
                  child: Image.asset(
                    'lib/assets/images/default_profile.png',
                    fit: BoxFit.cover,
                  ),
                );
              },
            );
          },
        ),

        // Dark gradient overlay on top for indicators and header readability
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 100,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.5),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Gestures Left/Right detector
        _Gestures(
          onTapLeft: () {
            _storyStackController.decrement();
          },
          onTapRight: () {
            _storyStackController.increment(() {
              _animationController.forward(from: 0.0);
            });
          },
          onLongPressStart: () {
            widget.indicatorAnimationController.value = IndicatorAnimationCommand.pause;
          },
          onLongPressEnd: () {
            widget.indicatorAnimationController.value = IndicatorAnimationCommand.resume;
          },
        ),

        // Top Indicators and Header
        SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Indicators(
                storyStackController: _storyStackController,
                animationController: _animationController,
                isImageLoading: _isImageLoading,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: widget.onUserTap,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18.0,
                            backgroundImage: CachedNetworkImageProvider(widget.storyPreview.user.avatar),
                          ),
                          const SizedBox(width: 8.0),
                          Text(
                            widget.storyPreview.user.getFirstName(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Bottom Reply Text Field
        Positioned(
          left: 0,
          right: 0,
          bottom: MediaQuery.of(context).viewInsets.bottom,
          child: Container(
            color: Colors.black.withOpacity(0.4),
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: MyTextField(
                    hintText: 'Mesajınızı yazınız...',
                    controller: _replyController,
                    onTap: () {
                      widget.indicatorAnimationController.value = IndicatorAnimationCommand.pause;
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFFFE3C72)),
                  onPressed: _sendReply,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StoryStackController extends ValueNotifier<int> {
  final int length;
  final VoidCallback onLimitReached;
  final VoidCallback onPrevLimitReached;

  _StoryStackController({
    required int initialValue,
    required this.length,
    required this.onLimitReached,
    required this.onPrevLimitReached,
  }) : super(initialValue);

  void increment(VoidCallback onAnimationReset) {
    if (value == length - 1) {
      onLimitReached();
    } else {
      value++;
      onAnimationReset();
    }
  }

  void decrement() {
    if (value == 0) {
      onPrevLimitReached();
    } else {
      value--;
    }
  }
}

class _Indicators extends StatelessWidget {
  final _StoryStackController storyStackController;
  final AnimationController animationController;
  final ValueNotifier<bool> isImageLoading;

  const _Indicators({
    required this.storyStackController,
    required this.animationController,
    required this.isImageLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Row(
        children: List.generate(storyStackController.length, (index) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: AnimatedBuilder(
                animation: Listenable.merge([storyStackController, animationController, isImageLoading]),
                builder: (context, child) {
                  double value = 0.0;
                  if (index < storyStackController.value) {
                    value = 1.0;
                  } else if (index > storyStackController.value) {
                    value = 0.0;
                  } else {
                    value = isImageLoading.value ? 0.0 : animationController.value;
                  }
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 3.0,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  );
                },
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Gestures extends StatelessWidget {
  final VoidCallback onTapLeft;
  final VoidCallback onTapRight;
  final VoidCallback onLongPressStart;
  final VoidCallback onLongPressEnd;

  const _Gestures({
    required this.onTapLeft,
    required this.onTapRight,
    required this.onLongPressStart,
    required this.onLongPressEnd,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Positioned.fill(
      child: GestureDetector(
        onLongPress: onLongPressStart,
        onLongPressUp: onLongPressEnd,
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: onTapLeft,
                child: const SizedBox.expand(),
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: onTapRight,
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
