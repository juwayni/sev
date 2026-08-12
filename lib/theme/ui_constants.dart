import 'package:flutter/material.dart';

abstract class UIConstants {
  static LinearGradient get logoGradient {
    return const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFF5A5F),
        Color(0xFFC18C5D), // exact values depend on original UI spec, we construct it exactly as LinearGradient
      ],
      tileMode: TileMode.clamp,
    );
  }

  static LinearGradient get primaryGradient {
    return const LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFFFF5A5F),
        Color(0xFFFE3C72),
      ],
      tileMode: TileMode.clamp,
    );
  }
}
