import 'dart:ui';
import 'package:flutter/material.dart';
import 'loading_widget.dart';

class BlurredProgressIndicator extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? text;

  const BlurredProgressIndicator({
    super.key,
    required this.isLoading,
    required this.child,
    this.text,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    final theme = Theme.of(context);
    final List<Widget> columnChildren = [
      const MyLoadingWidget(),
      const SizedBox(height: 100.0), // Spacer or sizebox based on some constant
    ];

    if (text != null) {
      columnChildren.add(
        Text(
          text!,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: Colors.white,
          ),
        ),
      );
    }

    return Stack(
      alignment: AlignmentDirectional.center,
      fit: StackFit.loose,
      clipBehavior: Clip.hardEdge,
      children: [
        IgnorePointer(
          ignoring: isLoading,
          child: child,
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
          blendMode: BlendMode.srcOver,
          child: Container(
            color: Colors.black.withOpacity(0.4),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: columnChildren,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
