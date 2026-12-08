import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityModel {
  final String communityId;
  final String name;
  final String description;
  final String icon; // emoji or icon name
  final String creatorId;
  final bool isPrivate;
  final List<String> admins;
  final List<String> members; // user IDs
  final List<String> pendingRequests;
  final int memberCount;
  final int postCount;
  final DateTime createdAt;

  CommunityModel({
    required this.communityId,
    required this.name,
    required this.description,
    required this.icon,
    required this.creatorId,
    required this.isPrivate,
    required this.admins,
    required this.members,
    required this.pendingRequests,
    required this.memberCount,
    required this.postCount,
    required this.createdAt,
  });

  /// Convert CommunityModel to Firestore JSON
  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'icon': icon,
        'creatorId': creatorId,
        'isPrivate': isPrivate,
        'admins': admins,
        'members': members,
        'pendingRequests': pendingRequests,
        'memberCount': memberCount,
        'postCount': postCount,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  /// Create CommunityModel from Firestore document
  factory CommunityModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return CommunityModel(
      communityId: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      icon: data['icon'] as String? ?? '🔹',
      creatorId: data['creatorId'] as String? ?? '',
      isPrivate: data['isPrivate'] as bool? ?? false,
      admins: List<String>.from(data['admins'] as List<dynamic>? ?? <String>[]),
      members: List<String>.from(data['members'] as List<dynamic>? ?? <String>[]),
      pendingRequests:
          List<String>.from(data['pendingRequests'] as List<dynamic>? ?? <String>[]),
      memberCount: data['memberCount'] as int? ?? 0,
      postCount: data['postCount'] as int? ?? 0,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  @override
  String toString() =>
      'CommunityModel(communityId: $communityId, name: $name, members: $memberCount)';
}
