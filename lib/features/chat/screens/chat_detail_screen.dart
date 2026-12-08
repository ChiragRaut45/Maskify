import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/models/chat_model.dart';

class ChatDetailScreen extends StatefulWidget {
  final String chatId;
  final String otherId;
  final String? otherName;

  const ChatDetailScreen({
    super.key,
    required this.chatId,
    required this.otherId,
    this.otherName,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _myName = 'Anonymous';
  String _otherName = 'Anonymous';
  bool _isSending = false;
  bool _isClearing = false;

  @override
  void initState() {
    super.initState();
    FirestoreService.instance.markDirectChatAsRead(widget.chatId);
    FirestoreService.instance.ensureCurrentUserEncryptionReady();
    _loadParticipantNames();
  }

  Future<void> _loadParticipantNames() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return;
    }

    final otherUserFuture = widget.otherName == null
        ? FirestoreService.instance.getUser(widget.otherId)
        : Future.value(null);

    final results = await Future.wait([
      FirestoreService.instance.getUser(currentUser.uid),
      otherUserFuture,
    ]);

    if (!mounted) {
      return;
    }

    setState(() {
      _myName = _sanitizeAnonymousName(results[0]?.username);
      final resolvedOther = results[1]?.username ?? widget.otherName;
      _otherName = _sanitizeAnonymousName(resolvedOther);
    });
  }

  String _sanitizeAnonymousName(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) {
      return 'Anonymous';
    }

    if (value.contains('@')) {
      return 'Anonymous';
    }

    final compact = value.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    if (compact.length >= 18) {
      return 'Anonymous';
    }

    return value;
  }

  String _displayNameFor(MessageModel message, String currentUserId) {
    if (message.senderId == currentUserId) {
      return _myName;
    }

    if (message.senderId == widget.otherId) {
      return _otherName;
    }

    return _sanitizeAnonymousName(message.senderUsername);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_isSending) {
      return;
    }

    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      _isSending = true;
    });

    _messageController.clear();

    try {
      await FirestoreService.instance.sendEncryptedDirectMessage(
        chatId: widget.chatId,
        recipientUserId: widget.otherId,
        senderUsername: _myName,
        plaintext: text,
      );
      if (!mounted) return;
      _messageController.clear();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
    } catch (e) {
      _messageController.text = text;
      _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: _messageController.text.length),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send message: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Future<void> _clearWholeChat() async {
    if (_isClearing) {
      return;
    }

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: UnhingedColors.bgSurface,
          title: const Text(
            'Clear Full Chat?',
            style: TextStyle(color: UnhingedColors.textPrimary),
          ),
          content: const Text(
            'This will permanently delete the whole conversation for everyone.',
            style: TextStyle(color: UnhingedColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: UnhingedColors.errorRed,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    setState(() {
      _isClearing = true;
    });

    try {
      await FirestoreService.instance.deleteDirectChat(widget.chatId);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chat deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete chat: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isClearing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chat'),
          backgroundColor: UnhingedColors.bgMain,
        ),
        body: Center(
          child: Text(
            'Please sign in to view messages.',
            style: TextStyle(color: UnhingedColors.textSecondary),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_otherName),
        backgroundColor: UnhingedColors.bgMain,
        actions: [
          PopupMenuButton<String>(
            enabled: !_isClearing,
            onSelected: (value) {
              if (value == 'clear') {
                _clearWholeChat();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'clear',
                child: Text('Clear Full Chat'),
              ),
            ],
          ),
        ],
      ),
      backgroundColor: UnhingedColors.bgMain,
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: FirestoreService.instance.getDecryptedDirectMessages(
                chatId: widget.chatId,
                currentUserId: currentUser.uid,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Failed to load messages',
                      style: TextStyle(color: UnhingedColors.textSecondary),
                    ),
                  );
                }

                final messages = snapshot.data ?? [];
                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      'No messages yet. Start the conversation.',
                      style: TextStyle(color: UnhingedColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMine = message.senderId == currentUser.uid;
                    return Align(
                      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isMine ? UnhingedColors.primaryPurple : UnhingedColors.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.content,
                              style: TextStyle(
                                color: isMine ? UnhingedColors.textPrimary : UnhingedColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_displayNameFor(message, currentUser.uid)} • ${_messageTime(message.timestamp)}',
                              style: TextStyle(
                                color: isMine ? UnhingedColors.textPrimary.withValues(alpha: 0.7) : UnhingedColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: UnhingedColors.bgSurface,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(color: UnhingedColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle: TextStyle(color: UnhingedColors.textSecondary),
                      filled: true,
                      fillColor: UnhingedColors.bgMain,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: UnhingedColors.borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: UnhingedColors.borderColor),
                      ),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isSending ? null : _sendMessage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: UnhingedColors.primaryPurple,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(14),
                    elevation: 0,
                  ),
                  child: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              UnhingedColors.textPrimary,
                            ),
                          ),
                        )
                      : const Icon(Icons.send, color: UnhingedColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _messageTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }
}
