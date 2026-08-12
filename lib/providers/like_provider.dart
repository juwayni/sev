import 'package:flutter/material.dart';
import 'package:sevgilim_app/models/user_model.dart';
import 'package:sevgilim_app/services/dio_service.dart';

/// Result of a like action: whether it succeeded, and whether it produced
/// a mutual match (both users liked each other).
class LikeResult {
  final bool success;
  final bool isMatch;
  final String message;

  const LikeResult({required this.success, required this.isMatch, this.message = ''});
}

class LikeProvider extends ChangeNotifier {
  List<UserModel> _likes = [];
  List<UserModel> _visitors = [];

  List<UserModel> get likes => _likes;
  List<UserModel> get visitors => _visitors;

  Future<void> getViews() async {
    try {
      final response = await DioService().request('visitors');
      if (response.isSuccessful && response.data != null) {
        final results = response.data['results'];
        if (results is List) {
          _visitors = results
              .map((item) => UserModel.fromMap(item as Map<String, dynamic>))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('getViews error: $e');
    }
  }

  Future<void> getLikeMe() async {
    try {
      final response = await DioService().request('likeme');
      if (response.isSuccessful && response.data != null) {
        final results = response.data['results'];
        if (results is List) {
          _likes = results
              .map((item) => UserModel.fromMap(item as Map<String, dynamic>))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('getLikeMe error: $e');
    }
  }

  /// Likes [userId]. If the other user already liked us back, the backend
  /// is expected to report that as a match (commonly `is_match`/`match`
  /// in the response body) so the UI can show a match screen.
  ///
  /// NOTE: `like/{id}` follows this project's existing REST conventions
  /// (e.g. `visit/{id}`, `report/profile/{id}`) but has not been confirmed
  /// against the live backend — verify/adjust the path if it differs.
  Future<LikeResult> likeUser(int userId) async {
    try {
      final response = await DioService().request(
        'like/$userId',
        method: Method.POST,
      );

      if (response.isSuccessful) {
        final data = response.data;
        final bool isMatch = data != null &&
            (data['is_match'] == true || data['match'] == true || data['isMatch'] == true);
        return LikeResult(success: true, isMatch: isMatch, message: response.message);
      }
      return LikeResult(success: false, isMatch: false, message: response.message);
    } catch (e) {
      debugPrint('likeUser error: $e');
      return const LikeResult(success: false, isMatch: false, message: 'Bir hata oluştu');
    }
  }

  /// Removes a previously-placed like on [userId] (e.g. undo, or removing
  /// someone from "likes me" without matching).
  Future<bool> unlikeUser(int userId) async {
    try {
      final response = await DioService().request(
        'unlike/$userId',
        method: Method.POST,
      );
      if (response.isSuccessful) {
        _likes.removeWhere((u) => u.id == userId);
        notifyListeners();
      }
      return response.isSuccessful;
    } catch (e) {
      debugPrint('unlikeUser error: $e');
      return false;
    }
  }

  /// Passes on [userId] (explicit "not interested", as distinct from simply
  /// not liking). Fire-and-forget from the UI's perspective — passing should
  /// never block card dismissal even if the backend call fails.
  Future<void> passUser(int userId) async {
    try {
      await DioService().request('pass/$userId', method: Method.POST);
    } catch (e) {
      debugPrint('passUser error: $e');
    }
  }
}
