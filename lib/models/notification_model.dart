import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  joinRequest,
  // Add more types later
}

class NotificationModel {
  final String notificationId;
  final String recipientId; // User who receives the notification
  final String senderId; // User who triggered the notification
  final NotificationType type;
  final String title;
  final String message;
  final Map<String, dynamic> data; // Additional data like communityId, etc.
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.notificationId,
    required this.recipientId,
    required this.senderId,
    required this.type,
    required this.title,
    required this.message,
    required this.data,
    required this.isRead,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'recipientId': recipientId,
        'senderId': senderId,
        'type': type.name,
        'title': title,
        'message': message,
        'data': data,
        'isRead': isRead,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      notificationId: doc.id,
      recipientId: data['recipientId'] ?? '',
      senderId: data['senderId'] ?? '',
      type: NotificationType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => NotificationType.joinRequest,
      ),
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      data: data['data'] ?? {},
      isRead: data['isRead'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}