import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_compress/video_compress.dart';

abstract class MyImagePicker {
  static Future<File?> takeFromCamera(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    XFile? pickedFile;

    await showDialog(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Resim Seçin'),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeriden Seç'),
              onTap: () async {
                pickedFile = await picker.pickImage(source: ImageSource.gallery);
                if (context.mounted) Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Fotoğraf Çek'),
              onTap: () async {
                pickedFile = await picker.pickImage(source: ImageSource.camera);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );

    if (pickedFile == null) return null;
    return File(pickedFile!.path);
  }

  static Future<File?> pickVideo() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? pickedFile = await picker.pickVideo(source: ImageSource.gallery);
      if (pickedFile == null) return null;

      final MediaInfo? compressInfo = await VideoCompress.compressVideo(
        pickedFile.path,
        quality: VideoQuality.DefaultQuality,
        deleteOrigin: false,
      );

      if (compressInfo != null && compressInfo.path != null) {
        return File(compressInfo.path!);
      }
      return File(pickedFile.path);
    } catch (e) {
      debugPrint('İmage Picker Exception $e');
      return null;
    }
  }

  static Future<File?> pickGallery() async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return null;
    return File(pickedFile.path);
  }

  static Future<File?> pickSingleWithOption(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    XFile? pickedFile;

    await showDialog(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Görsel Seç'),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
          children: [
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Galeri'),
              onTap: () async {
                pickedFile = await picker.pickImage(source: ImageSource.gallery);
                if (context.mounted) Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera),
              title: const Text('Kamera'),
              onTap: () async {
                pickedFile = await picker.pickImage(source: ImageSource.camera);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );

    if (pickedFile == null) return null;
    return File(pickedFile!.path);
  }
}
