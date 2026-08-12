import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfileMenuItem extends StatelessWidget {
  final String text;
  final Widget icon;
  final VoidCallback onTap;
  final bool showDivider;

  const ProfileMenuItem({
    super.key,
    required this.text,
    required this.icon,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: icon,
          title: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 14.0,
              color: const Color(0x73000000),
            ),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 14.0,
            color: Color(0x73000000),
          ),
          onTap: onTap,
        ),
        if (showDivider)
          const Divider(
            height: 1.0,
            thickness: 1.0,
            indent: 16.0,
            endIndent: 16.0,
          ),
      ],
    );
  }
}
