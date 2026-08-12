import 'package:flutter/material.dart';

class GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? margin;
  final bool showIcon;

  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.margin,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? const EdgeInsets.symmetric(horizontal: 20.0),
      child: SizedBox(
        height: 56.0,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            elevation: 0.0,
            shadowColor: Colors.transparent,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5.0),
              side: BorderSide.none,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5.0),
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                tileMode: TileMode.clamp,
                colors: [
                  Color(0xFFFF5A5F),
                  Color(0xFFFE3C72),
                ],
              ),
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.max,
                children: [
                  Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (showIcon) ...[
                    Container(
                      width: 24.0,
                      height: 24.0,
                      margin: const EdgeInsets.symmetric(horizontal: 17.0),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 18.0,
                        color: Colors.white,
                      ),
                    ),
                  ] else ...[
                    Container(
                      width: 24.0,
                      height: 24.0,
                      margin: const EdgeInsets.symmetric(horizontal: 17.0),
                    ),
                  ]
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
