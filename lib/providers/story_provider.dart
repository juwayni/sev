import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart' as dio;
import 'package:provider/provider.dart';
import 'package:sevgilim_app/models/story_model.dart';
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/services/dio_service.dart';
import 'package:sevgilim_app/utils/image_picker.dart';
import 'package:sevgilim_app/utils/snackbar.dart';
import 'package:sevgilim_app/widgets/buy_credit_dialog.dart';
import 'package:sevgilim_app/screens/ChatDetail/components/other_options.dart';

class StoryProvider extends ChangeNotifier {
  List<StoryModel> _stories = [];
  bool _isLoading = false;
  bool _isStoryUploading = false;

  List<StoryModel> get stories => _stories;
  bool get isLoading => _isLoading;
  bool get isStoryUploading => _isStoryUploading;

  Future<void> getStories() async {
    if (_stories.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      final response = await DioService().request('storylists');
      _isLoading = false;
      notifyListeners();

      if (response.isSuccessful && response.data != null) {
        final list = response.data['storys'];
        if (list is List) {
          _stories = list
              .map((item) => StoryModel.fromMap(item as Map<String, dynamic>))
              .toList();
          _stories.shuffle();
          notifyListeners();
        }
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('getStories error: $e');
    }
  }

  Future<void> createStory(BuildContext context) async {
    try {
      final String? option = await showCupertinoModalPopup<String>(
        context: context,
        builder: (context) => const OtherOptions(isStory: true),
      );

      if (option == null) return;

      File? file;
      if (option == 'camera') {
        file = await MyImagePicker.takeFromCamera(context);
      } else if (option == 'gallery') {
        file = await MyImagePicker.pickGallery();
      } else if (option == 'video') {
        file = await MyImagePicker.pickVideo();
      }

      if (file == null) return;
      if (!context.mounted) return;

      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final hasAccess = await userProvider.canUseFeature(20);

      if (!hasAccess) {
        final currentCredit = userProvider.user?.credit ?? 0;
        if (context.mounted) {
          await showDialog(
            context: context,
            builder: (context) => BuyCreditDialog(neededCredit: 20 - currentCredit),
          );
        }
        return;
      }

      final dio.MultipartFile multipartFile = await dio.MultipartFile.fromFile(file.path);
      final dio.FormData formData = dio.FormData.fromMap({
        'media': multipartFile,
      });

      _isStoryUploading = true;
      notifyListeners();

      final response = await DioService().request(
        'story',
        method: Method.POST,
        data: formData,
        options: dio.Options(contentType: 'multipart/form-data'),
      );

      _isStoryUploading = false;
      notifyListeners();

      if (response.isSuccessful && response.data != null) {
        // Only spend the credits once the upload has actually succeeded,
        // so a failed upload never leaves the user charged.
        await userProvider.useFeature(20);
        MySnackbar.show(response.message);
        // Refresh the story list so the new story shows up immediately.
        await getStories();
      } else {
        MySnackbar.show(response.message.isNotEmpty ? response.message : 'Hikaye yüklenemedi, lütfen tekrar deneyin');
      }
    } catch (e) {
      _isStoryUploading = false;
      notifyListeners();
      debugPrint('createStory error: $e');
    }
  }
}
