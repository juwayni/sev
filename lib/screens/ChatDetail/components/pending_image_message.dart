import 'dart:io';
import 'package:flutter/material.dart';

class PendingImageMessage extends StatelessWidget {
  final File file;

  const PendingImageMessage({
    super.key,
    required this.file,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.file(
            file,
            width: 150.0,
            height: 150.0,
            fit: BoxFit.cover,
          ),
          Container(
            width: 150.0,
            height: 150.0,
            color: Colors.black26,
          ),
          const CircularProgressIndicator(
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
