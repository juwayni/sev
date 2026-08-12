import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:sevgilim_app/utils/constants.dart';
import 'package:sevgilim_app/utils/extensions/string_extensions.dart';

class UserModel {
  final int id;
  final int credit;
  final DateTime? premiumEnd;
  final String name;
  final String email;
  final String telephone;
  final int gender;
  final DateTime birthDate;
  final int likeGender;
  final String about;
  final String avatar;
  final String token;
  final String city;
  final double? lat;
  final double? long;
  final DateTime? lastLogin;
  final List<dynamic> interests;
  final List<dynamic> images;
  final String? usergroup;
  final bool isPremium;
  final bool isbot;
  final int? verified;
  final String? instagram;
  final bool isOnline;
  final DateTime? lastSeen;

  UserModel({
    required this.id,
    required this.credit,
    this.premiumEnd,
    required this.name,
    required this.email,
    required this.telephone,
    required this.gender,
    required this.birthDate,
    required this.likeGender,
    required this.about,
    required this.avatar,
    required this.token,
    required this.city,
    this.lat,
    this.long,
    this.lastLogin,
    required this.interests,
    required this.images,
    this.usergroup,
    required this.isPremium,
    required this.isbot,
    this.verified,
    this.instagram,
    this.isOnline = false,
    this.lastSeen,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'credit': credit,
      'premiumEnd': premiumEnd != null ? premiumEnd!.millisecondsSinceEpoch ~/ 1000 : null,
      'name': name,
      'email': email,
      'telephone': telephone,
      'gender': gender,
      'birthDate': birthDate.toIso8601String(), // matching parser DateTime.parse
      'likeGender': likeGender,
      'about': about,
      'avatar': avatar,
      'token': token,
      'city': city,
      'lat': lat,
      'long': long,
      'last_login': lastLogin != null ? lastLogin!.millisecondsSinceEpoch ~/ 1000 : null,
      'interests': interests,
      'images': images,
      'usergroup': usergroup,
      'isPremium': isPremium,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? '') ?? 0,
      credit: map['credit'] is int ? map['credit'] : int.tryParse(map['credit']?.toString() ?? '') ?? 0,
      premiumEnd: map['premium_end'] != null ? DateTime.tryParse(map['premium_end'].toString()) : null,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      telephone: map['telephone'] ?? '',
      gender: int.tryParse(map['gender']?.toString() ?? '') ?? 0,
      birthDate: DateTime.tryParse(map['birth_date']?.toString() ?? '') ?? DateTime.now(),
      likeGender: int.tryParse(map['like_gender']?.toString() ?? '') ?? 0,
      about: map['about'] ?? '',
      avatar: map['avatar']?.toString() ?? '',
      token: map['token'] ?? '',
      city: (map['city'] != null && map['city'].toString().isNotEmpty)
          ? (map['city'].toString().capitalize())
          : 'İstanbul',
      lat: map['lat'] != null ? double.tryParse(map['lat'].toString()) : null,
      long: map['long'] != null ? double.tryParse(map['long'].toString()) : null,
      lastLogin: map['last_login'] != null ? DateTime.tryParse(map['last_login'].toString()) : null,
      interests: List<dynamic>.from(map['interests'] ?? []),
      images: List<dynamic>.from(map['images'] ?? []),
      usergroup: map['usergroup'],
      isPremium: map['isPremium'] ?? false,
      isbot: map['isbot'] == true || map['isbot'] == 1,
      verified: map['verified'] != null ? int.tryParse(map['verified'].toString()) : null,
      instagram: map['instagram'],
      isOnline: map['is_online'] == true,
      lastSeen: map['last_seen_at'] != null ? DateTime.tryParse(map['last_seen_at'].toString()) : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory UserModel.fromJson(String source) => UserModel.fromMap(json.decode(source));

  UserModel copyWith({
    int? id,
    int? credit,
    DateTime? premiumEnd,
    String? name,
    String? email,
    String? telephone,
    int? gender,
    DateTime? birthDate,
    int? likeGender,
    String? about,
    String? avatar,
    String? token,
    String? city,
    double? lat,
    double? long,
    DateTime? lastLogin,
    List<dynamic>? interests,
    List<dynamic>? images,
    String? usergroup,
    bool? isPremium,
    bool? isbot,
    int? verified,
    String? instagram,
    bool? isOnline,
    DateTime? lastSeen,
  }) {
    return UserModel(
      id: id ?? this.id,
      credit: credit ?? this.credit,
      premiumEnd: premiumEnd ?? this.premiumEnd,
      name: name ?? this.name,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      likeGender: likeGender ?? this.likeGender,
      about: about ?? this.about,
      avatar: avatar ?? this.avatar,
      token: token ?? this.token,
      city: city ?? this.city,
      lat: lat ?? this.lat,
      long: long ?? this.long,
      lastLogin: lastLogin ?? this.lastLogin,
      interests: interests ?? this.interests,
      images: images ?? this.images,
      usergroup: usergroup ?? this.usergroup,
      isPremium: isPremium ?? this.isPremium,
      isbot: isbot ?? this.isbot,
      verified: verified ?? this.verified,
      instagram: instagram ?? this.instagram,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  int getAge() {
    final DateTime now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  Map<String, dynamic> getDesireds() {
    if (instagram == null || instagram!.isEmpty) {
      // decompiled logic selection based on hash & id
      final list = Constants.allDesireds;
      final int index = id % list.length;
      return list[index];
    }
    // returning deserialized or empty map matching GDT flow
    return {};
  }

  String getBlockedName() {
    final List<String> parts = name.split(' ');
    String result = '';
    for (String part in parts) {
      if (part.isEmpty) continue;
      result += part[0] + '*' * (part.length - 1) + ' ';
    }
    return result.trim();
  }

  String getFirstName() {
    final List<String> parts = name.split(' ');
    return parts.first;
  }

  @override
  String toString() {
    return 'UserModel(id: $id, credit: $credit, premiumEnd: $premiumEnd, name: $name, email: $email, telephone: $telephone, gender: $gender, birthDate: $birthDate, likeGender: $likeGender, about: $about, avatar: $avatar, token: $token, city: $city, lat: $lat, long: $long)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.id == id &&
        other.credit == credit &&
        other.premiumEnd == premiumEnd &&
        other.name == name &&
        other.email == email &&
        other.telephone == telephone &&
        other.gender == gender &&
        other.birthDate == birthDate &&
        other.likeGender == likeGender &&
        other.about == about &&
        other.avatar == avatar &&
        other.token == token &&
        other.city == city &&
        other.lat == lat &&
        other.long == long;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        credit.hashCode ^
        premiumEnd.hashCode ^
        name.hashCode ^
        email.hashCode ^
        telephone.hashCode ^
        gender.hashCode ^
        birthDate.hashCode ^
        likeGender.hashCode ^
        about.hashCode ^
        avatar.hashCode ^
        token.hashCode ^
        city.hashCode ^
        lat.hashCode ^
        long.hashCode;
  }
}
