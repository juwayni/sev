import 'package:flutter/material.dart';

class DefaultSquareButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double size;
  final double borderRadius;

  const DefaultSquareButton({
    super.key,
    required this.child,
    this.onTap,
    this.size = 40.0,
    this.borderRadius = 5.0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      enableFeedback: true,
      excludeFromSemantics: false,
      child: Ink(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(borderRadius),
          shape: BoxShape.rectangle,
        ),
        child: Center(
          child: child,
        ),
      ),
    );
  }
}
