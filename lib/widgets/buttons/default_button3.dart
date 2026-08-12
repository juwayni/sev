import 'package:flutter/material.dart';

class DefaultButton3 extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? margin;
  final String imagePath;
  final Color? color;

  const DefaultButton3({
    super.key,
    required this.text,
    this.onPressed,
    this.margin,
    required this.imagePath,
    this.color,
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
            backgroundColor: const Color(0xFF14171A),
            elevation: 0.0,
            shadowColor: Colors.transparent,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5.0),
              side: const BorderSide(
                color: Color(0xFFE1E8ED),
                width: 1.0,
                style: BorderStyle.solid,
              ),
            ),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              children: [
                const SizedBox(width: 12.0),
                Container(
                  width: 24.0,
                  height: 24.0,
                  child: Image.asset(imagePath),
                ),
                const SizedBox(width: 12.0),
                Text(
                  text,
                  style: TextStyle(
                    color: color ?? Colors.white,
                    fontSize: 16.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  width: 24.0,
                  margin: const EdgeInsets.symmetric(horizontal: 17.0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
