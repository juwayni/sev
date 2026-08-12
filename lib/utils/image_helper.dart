abstract class ImageHelper {
  static String chatThumbnail(String imageUrl) {
    if (imageUrl.contains('?')) {
      return '$imageUrl&width=400';
    } else {
      return '$imageUrl?width=400';
    }
  }

  static String avatarThumbnail(String imageUrl) {
    if (imageUrl.isEmpty) {
      return '';
    }
    if (imageUrl.contains('height=') || imageUrl.contains('width=')) {
      return imageUrl;
    }
    if (imageUrl.contains('?')) {
      return '$imageUrl&height=200&width=200';
    } else {
      return '$imageUrl?height=200&width=200';
    }
  }
}
