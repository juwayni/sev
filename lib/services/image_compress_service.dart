import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_size_getter/file_input.dart';
import 'package:image_size_getter/image_size_getter.dart';
import 'package:path_provider/path_provider.dart';

abstract class ImageCompressService {
  static Future<File> compressForChat(File file, String targetFileName) async {
    final Directory tempDir = await getTemporaryDirectory();
    final String targetPath = '${tempDir.path}/compressed_$targetFileName.jpg';

    final XFile? compressedXFile = await FlutterImageCompress.compressAndGetFile(
      file.path,
      targetPath,
      quality: 60,
    );

    if (compressedXFile != null) {
      return File(compressedXFile.path);
    } else {
      throw Exception('Resim sikistirma basarisiz oldu');
    }
  }

  static Future<double> getAspectRatio(File file) async {
    try {
      final Size size = ImageSizeGetter.getSize(FileInput(file));
      if (size.height == 0) return 1.0;
      final double ratio = size.width / size.height;
      return ratio > 0 ? ratio : 1.0;
    } catch (_) {
      return 1.0;
    }
  }
}
