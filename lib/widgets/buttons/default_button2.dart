import 'package:flutter/material.dart';

class DefaultButton2 extends StatelessWidget {
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? margin;
  final String imagePath;

  const DefaultButton2({
    super.key,
    this.onPressed,
    this.margin,
    required this.imagePath,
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
            backgroundColor: Colors.white,
            elevation: 0.0,
            shadowColor: Colors.transparent,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5.0),
              side: BorderSide.none,
            ),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              children: [
                Container(
                  width: 24.0,
                  height: 24.0,
                  margin: const EdgeInsets.only(right: 17.0),
                  child: Image.asset(imagePath),
                ),
                const Text(
                  'Google ile giriş yap',
                  style: TextStyle(
                    color: Color(0x9E000000),
                    fontSize: 16.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 24.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
