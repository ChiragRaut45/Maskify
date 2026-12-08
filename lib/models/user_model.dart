import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String userId;
  final String username;
  final String avatar;
  final String bio;
  final int level;
  final List<String> tags;
  final DateTime createdAt;
  
  // Hidden credentials (not shown to users)
  final String? googleEmail;
  final String? googleId;

  UserModel({
    required this.userId,
    required this.username,
    required this.avatar,
    this.bio = '',
    required this.level,
    required this.tags,
    required this.createdAt,
    this.googleEmail,
    this.googleId,
  });

  /// Convert UserModel to Firestore JSON
  Map<String, dynamic> toJson() => {
        'username': username,
        'avatar': avatar,
        'bio': bio,
        'level': level,
        'tags': tags,
        'createdAt': Timestamp.fromDate(createdAt),
        // Store Google credentials privately (not fetched by public queries)
        if (googleEmail != null) '_googleEmail': googleEmail,
        if (googleId != null) '_googleId': googleId,
      };

  /// Create UserModel from Firestore document
  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return UserModel(
      userId: doc.id,
      username: data['username'] as String? ?? '',
      avatar: data['avatar'] as String? ?? '',
      bio: data['bio'] as String? ?? '',
      level: data['level'] as int? ?? 0,
      tags: List<String>.from(data['tags'] as List<dynamic>? ?? <String>[]),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      // Read hidden Google credentials (prefixed with _ to indicate private)
      googleEmail: data['_googleEmail'] as String?,
      googleId: data['_googleId'] as String?,
    );
  }

  @override
  String toString() =>
      'UserModel(userId: $userId, username: $username, level: $level)';
}
