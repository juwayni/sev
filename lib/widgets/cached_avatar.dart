import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../utils/image_helper.dart';
import 'pulse_loading.dart';

class CachedAvatar extends StatelessWidget {
  final String? imageUrl;
  final double radius;

  const CachedAvatar({
    super.key,
    required this.imageUrl,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final String url = ImageHelper.avatarThumbnail(imageUrl ?? '');

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius / 2.0),
      child: CachedNetworkImage(
        imageUrl: url,
        width: radius,
        height: radius,
        fit: BoxFit.cover,
        placeholder: (context, url) => PulseLoading(size: radius),
        errorWidget: (context, url, error) => Container(
          width: radius,
          height: radius,
          color: Colors.grey[300],
          child: Icon(
            Icons.person,
            size: radius * 0.6,
            color: Colors.grey[600],
          ),
        ),
      ),
    );
  }
}
