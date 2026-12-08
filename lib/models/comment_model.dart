import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:maskify/core/constants/enums.dart';

class CommentModel {
  final String commentId;
  final String userId;
  final String username;
  final String avatar;
  final CommentRole role; // Advisor, Critic, Supporter, Ranter
  final String content;
  final List<String> upvotes;
  final List<String> downvotes;
  final DateTime createdAt;
  final DateTime? updatedAt;

  CommentModel({
    required this.commentId,
    required this.userId,
    required this.username,
    required this.avatar,
    required this.role,
    required this.content,
    required this.upvotes,
    required this.downvotes,
    required this.createdAt,
    this.updatedAt,
  });

  /// Convert CommentModel to Firestore JSON
  Map<String, dynamic> toJson() => {
        'userId': userId,
        'username': username,
        'avatar': avatar,
        'role': role.name,
        'content': content,
        'upvotes': upvotes,
        'downvotes': downvotes,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      };

  /// Create CommentModel from Firestore document
  // Get total upvotes count
  int get upvoteCount => upvotes.length;

  // Get total downvotes count
  int get downvoteCount => downvotes.length;

  factory CommentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return CommentModel(
      commentId: doc.id,
      userId: data['userId'] as String? ?? '',
      username: data['username'] as String? ?? 'Anonymous',
      avatar: data['avatar'] as String? ?? 'avatar1.png',
      role: CommentRole.values.firstWhere(
        (e) => e.name == (data['role'] as String?),
        orElse: () => CommentRole.supporter,
      ),
      content: data['content'] as String? ?? '',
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
      'CommentModel(commentId: $commentId, role: ${role.displayName}, username: $username)';
}
