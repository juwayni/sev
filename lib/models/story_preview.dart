import 'dart:convert';

class StoryPreview {
  final int id;
  final int userId;
  final String media;
  final DateTime createdAt;
  final DateTime endAt;
  final DateTime updatedAt;
  final String startAgo;

  StoryPreview({
    required this.id,
    required this.userId,
    required this.media,
    required this.createdAt,
    required this.endAt,
    required this.updatedAt,
    required this.startAgo,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'media': media,
      'createdAt': createdAt.millisecondsSinceEpoch ~/ 1000,
      'endAt': endAt.millisecondsSinceEpoch ~/ 1000,
      'updatedAt': updatedAt.millisecondsSinceEpoch ~/ 1000,
      'startAgo': startAgo,
    };
  }

  factory StoryPreview.fromMap(Map<String, dynamic> map) {
    return StoryPreview(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? '') ?? 0,
      userId: map['user_id'] is int ? map['user_id'] : int.tryParse(map['user_id']?.toString() ?? '') ?? 0,
      media: map['media'] ?? '',
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
      endAt: DateTime.tryParse(map['end_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? '') ?? DateTime.now(),
      startAgo: map['startAgo'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory StoryPreview.fromJson(String source) => StoryPreview.fromMap(json.decode(source));

  @override
  String toString() {
    return 'StoryPreview(id: $id, userId: $userId, media: $media, createdAt: $createdAt, endAt: $endAt, updatedAt: $updatedAt, startAgo: $startAgo)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StoryPreview &&
        other.id == id &&
        other.userId == userId &&
        other.media == media &&
        other.createdAt == createdAt &&
        other.endAt == endAt &&
        other.updatedAt == updatedAt &&
        other.startAgo == startAgo;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        media.hashCode ^
        createdAt.hashCode ^
        endAt.hashCode ^
        updatedAt.hashCode ^
        startAgo.hashCode;
  }
}
