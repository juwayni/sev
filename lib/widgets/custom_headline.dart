import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomHeadline extends StatelessWidget {
  final String text;

  const CustomHeadline({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 54.0,
      margin: const EdgeInsets.fromLTRB(20.0, 26.0, 20.0, 0.0),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 26.0,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
