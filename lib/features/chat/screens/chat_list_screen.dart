import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/models/chat_model.dart';
import 'package:maskify/routes/app_routes.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final Map<String, String> _usernameCache = <String, String>{};
  final Set<String> _resolvingUserIds = <String>{};

  @override
  void initState() {
    super.initState();
    FirestoreService.instance.ensureCurrentUserEncryptionReady();
  }

  String _otherParticipant(List<String> participants, String currentUserId) {
    final other = participants.where((id) => id != currentUserId).toList();
    return other.isNotEmpty ? other.first : currentUserId;
  }

  Future<String> _resolveUsername(String userId) async {
    final cached = _usernameCache[userId];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final user = await FirestoreService.instance.getUser(userId);
    final username = _sanitizeAnonymousName(user?.username);
    _usernameCache[userId] = username;
    return username;
  }

  String _sanitizeAnonymousName(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty || value.contains('@')) {
      return 'Anonymous';
    }

    final compact = value.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    if (compact.length >= 18) {
      return 'Anonymous';
    }

    return value;
  }

  Future<void> _prefetchUsernames(List<ChatModel> chats, String currentUserId) async {
    final idsToFetch = <String>[];
    for (final chat in chats) {
      final otherId = _otherParticipant(chat.participants, currentUserId);
      if (_usernameCache.containsKey(otherId) || _resolvingUserIds.contains(otherId)) {
        continue;
      }
      idsToFetch.add(otherId);
      _resolvingUserIds.add(otherId);
    }

    if (idsToFetch.isEmpty) {
      return;
    }

    for (final userId in idsToFetch) {
      try {
        await _resolveUsername(userId);
      } finally {
        _resolvingUserIds.remove(userId);
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final userId = currentUser?.uid;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Messages'),
          backgroundColor: UnhingedColors.bgMain,
        ),
        body: Center(
          child: Text(
            'Please sign in to access messages.',
            style: TextStyle(color: UnhingedColors.textSecondary),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        backgroundColor: UnhingedColors.bgMain,
      ),
      backgroundColor: UnhingedColors.bgMain,
      body: StreamBuilder<List<ChatModel>>(
        stream: FirestoreService.instance.getUserChats(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading chats: ${snapshot.error}',
                style: TextStyle(color: UnhingedColors.textSecondary),
              ),
            );
          }

          final chats = snapshot.data ?? [];
          _prefetchUsernames(chats, userId);
          if (chats.isEmpty) {
            return Center(
              child: Text(
                'No conversations yet.',
                style: TextStyle(color: UnhingedColors.textSecondary),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: chats.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final chat = chats[index];
              final otherId = _otherParticipant(chat.participants, userId);
              return ListTile(
                tileColor: UnhingedColors.bgSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                title: Text(
                  _usernameCache[otherId] ?? 'Anonymous',
                  style: const TextStyle(color: UnhingedColors.textPrimary),
                ),
                subtitle: Text(
                  chat.lastMessage.isNotEmpty ? chat.lastMessage : 'No messages yet',
                  style: const TextStyle(color: UnhingedColors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  '${chat.lastMessageTime.month}/${chat.lastMessageTime.day}',
                  style: const TextStyle(color: UnhingedColors.textSecondary, fontSize: 12),
                ),
                onTap: () {
                  Navigator.of(context).pushNamed(
                    AppRoutes.chatDetail,
                    arguments: {
                      'chatId': chat.chatId,
                      'otherId': otherId,
                      'otherName': _usernameCache[otherId],
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
