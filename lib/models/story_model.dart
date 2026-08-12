import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sevgilim_app/models/story_preview.dart';
import 'package:sevgilim_app/models/user_model.dart';

class StoryModel {
  final UserModel user;
  final List<StoryPreview> results;

  StoryModel({
    required this.user,
    required this.results,
  });

  Map<String, dynamic> toMap() {
    return {
      'user': user.toMap(),
      'results': results.map((x) => x.toMap()).toList(),
    };
  }

  factory StoryModel.fromMap(Map<String, dynamic> map) {
    return StoryModel(
      user: UserModel.fromMap(map['user'] ?? {}),
      results: List<StoryPreview>.from(
        (map['results'] as Iterable?)?.map((x) => StoryPreview.fromMap(x)) ?? [],
      ),
    );
  }

  String toJson() => json.encode(toMap());

  factory StoryModel.fromJson(String source) => StoryModel.fromMap(json.decode(source));

  @override
  String toString() {
    return 'StoryModel(user: $user, results: $results)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StoryModel &&
        other.user == user &&
        listEquals(other.results, results);
  }

  @override
  int get hashCode {
    return user.hashCode ^ results.hashCode;
  }
}
