import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

abstract class ProfileImageDialog {
  static void show(BuildContext context, String imageUrl) {
    final size = MediaQuery.of(context).size.width - 40.0;

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: size,
              maxHeight: size,
            ),
            child: AspectRatio(
              aspectRatio: 1.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12.0),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[200],
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(12.0),
                      shape: BoxShape.rectangle,
                    ),
                    child: Icon(
                      Icons.image,
                      size: 60.0,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
