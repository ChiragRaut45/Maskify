import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:maskify/core/constants/enums.dart';

class PostModel {
  final String postId;
  final String userId;
  final String username;
  final String avatar;
  final String content;
  final PostType type; // opinion, rant, question
  final List<String> postTags; // hashtags like #stress, #college
  final String community;
  final List<String> upvotes; // user IDs who upvoted
  final List<String> downvotes; // user IDs who downvoted
  final DateTime createdAt;
  final DateTime? updatedAt;

  PostModel({
    required this.postId,
    required this.userId,
    required this.username,
    required this.avatar,
    required this.content,
    required this.type,
    required this.postTags,
    required this.community,
    required this.upvotes,
    required this.downvotes,
    required this.createdAt,
    this.updatedAt,
  });

  /// Convert PostModel to Firestore JSON
  Map<String, dynamic> toJson() => {
        'userId': userId,
        'username': username,
        'avatar': avatar,
        'content': content,
        'type': type.name,
        'postTags': postTags,
        'community': community,
        'upvotes': upvotes,
        'downvotes': downvotes,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      };

  /// Create PostModel from Firestore document
  // Get total upvotes count
  int get upvoteCount => upvotes.length;

  // Get total downvotes count
  int get downvoteCount => downvotes.length;

  factory PostModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return PostModel(
      postId: doc.id,
      userId: data['userId'] as String? ?? '',
      username: data['username'] as String? ?? 'Anonymous',
      avatar: data['avatar'] as String? ?? 'avatar1.png',
      content: data['content'] as String? ?? '',
      type: PostType.values.firstWhere(
        (e) => e.name == (data['type'] as String?),
        orElse: () => PostType.opinion,
      ),
      postTags: List<String>.from(data['postTags'] as List<dynamic>? ?? <String>[]),
      community: data['community'] as String? ?? 'General',
      upvotes: List<String>.from(data['upvotes'] as List<dynamic>? ?? <String>[]),
      downvotes: List<String>.from(data['downvotes'] as List<dynamic>? ?? <String>[]),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  @override
  String toString() =>
      'PostModel(postId: $postId, username: $username, type: ${type.displayName})';
}
