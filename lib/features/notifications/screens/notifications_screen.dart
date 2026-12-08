import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/models/notification_model.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late FirestoreService _firestoreService;
  late String _currentUserId;

  @override
  void initState() {
    super.initState();
    _firestoreService = FirestoreService.instance;
    _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUserId.isEmpty) {
      return const Scaffold(
        backgroundColor: UnhingedColors.bgMain,
        body: Center(
          child: Text('Please log in to view notifications', style: TextStyle(color: UnhingedColors.textPrimary)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: UnhingedColors.bgMain,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: UnhingedColors.bgMain,
        elevation: 0,
        actions: [
          StreamBuilder<List<NotificationModel>>(
            stream: _firestoreService.getNotifications(_currentUserId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();

              final joinRequests = snapshot.data!
                  .where((n) => n.type == NotificationType.joinRequest && !n.isRead)
                  .toList();

              if (joinRequests.length <= 1) return const SizedBox.shrink();

              return TextButton.icon(
                onPressed: () => _acceptAllRequests(joinRequests),
                icon: const Icon(Icons.check_circle, color: Colors.green),
                label: Text(
                  'Accept All (${joinRequests.length})',
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _firestoreService.getNotifications(_currentUserId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white)),
            );
          }

          final notifications = snapshot.data ?? [];

          if (notifications.isEmpty) {
            return const Center(
              child: Text(
                'No notifications yet',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return NotificationTile(
                notification: notification,
                onMarkAsRead: () => _markAsRead(notification.notificationId),
                onDelete: () => _deleteNotification(notification.notificationId),
                onAccept: notification.type == NotificationType.joinRequest
                    ? () => _acceptJoinRequest(notification)
                    : null,
                onReject: notification.type == NotificationType.joinRequest
                    ? () => _rejectJoinRequest(notification)
                    : null,
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _acceptAllRequests(List<NotificationModel> joinRequests) async {
    try {
      for (final notification in joinRequests) {
        final communityId = notification.data['communityId'] as String?;
        if (communityId == null) continue;

        await _firestoreService.approveJoinRequest(communityId, notification.senderId);
        await _firestoreService.deleteNotification(notification.notificationId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Accepted ${joinRequests.length} join requests!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error accepting requests: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteNotification(String notificationId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Notification'),
        content: const Text('Are you sure you want to delete this notification?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _firestoreService.deleteNotification(notificationId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }


  Future<void> _markAsRead(String notificationId) async {
    try {
      await _firestoreService.markNotificationAsRead(notificationId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error marking as read: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _acceptJoinRequest(NotificationModel notification) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accept Request'),
        content: Text('${notification.data['username'] ?? 'User'} wants to join your community. Accept?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Reject'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Accept', style: TextStyle(color: Colors.green)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final communityId = notification.data['communityId'] as String?;
      if (communityId == null) return;

      await _firestoreService.approveJoinRequest(communityId, notification.senderId);
      await _firestoreService.markNotificationAsRead(notification.notificationId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request accepted!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error accepting request: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }


  Future<void> _rejectJoinRequest(NotificationModel notification) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Request'),
        content: Text('Reject join request from ${notification.data['username'] ?? 'user'}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reject', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final communityId = notification.data['communityId'] as String?;
      if (communityId == null) return;

      await _firestoreService.rejectJoinRequest(communityId, notification.senderId);
      await _firestoreService.markNotificationAsRead(notification.notificationId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request rejected'), backgroundColor: UnhingedColors.errorRed),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rejecting request: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

}

class NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onMarkAsRead;
  final VoidCallback onDelete;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  const NotificationTile({
    super.key,
    required this.notification,
    required this.onMarkAsRead,
    required this.onDelete,
    this.onAccept,
    this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final isJoinRequest = notification.type == NotificationType.joinRequest;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: notification.isRead ? UnhingedColors.bgMain : UnhingedColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: notification.isRead ? Colors.transparent : UnhingedColors.primaryPurple.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Text(
              notification.title,
              style: TextStyle(
                color: Colors.white,
                fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  notification.message,
                  style: const TextStyle(color: UnhingedColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTime(notification.createdAt),
                  style: const TextStyle(color: UnhingedColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete Notification'),
                        content: const Text('Are you sure? This cannot be undone.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Delete', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      onDelete();
                    }
                  },
                ),
                if (!notification.isRead)
                  IconButton(
                    icon: const Icon(Icons.mark_chat_read, color: Colors.green),
                    onPressed: onMarkAsRead,
                  ),
              ],
            ),

          ),
          if (isJoinRequest && onAccept != null && onReject != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onAccept,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Accept', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onReject,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Reject', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }
}