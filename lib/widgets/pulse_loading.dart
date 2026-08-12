import 'package:flutter/material.dart';

class PulseLoading extends StatefulWidget {
  final double size;

  const PulseLoading({
    super.key,
    this.size = 48.0,
  });

  @override
  _PulseLoadingState createState() => _PulseLoadingState();
}

class _PulseLoadingState extends State<PulseLoading> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.decelerate,
      ),
    );

    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final currentSize = widget.size * _animation.value;
        return Opacity(
          opacity: (1.1 - _animation.value).clamp(0.0, 1.0),
          child: Container(
            width: currentSize,
            height: currentSize,
            decoration: BoxDecoration(
              color: const Color(0xFFFE3C72).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
