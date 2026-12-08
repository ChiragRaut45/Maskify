import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String chatId;
  final List<String> participants; // two user IDs
  final String lastMessage;
  final String lastSenderId;
  final DateTime lastMessageTime;
  final Map<String, int> unreadCount;
  final List<MessageModel> messages;

  ChatModel({
    required this.chatId,
    required this.participants,
    required this.lastMessage,
    required this.lastSenderId,
    required this.lastMessageTime,
    required this.unreadCount,
    required this.messages,
  });

  /// Convert ChatModel to Firestore JSON
  Map<String, dynamic> toJson() => {
        'participants': participants,
        'lastMessage': lastMessage,
        'lastSenderId': lastSenderId,
        'lastMessageTime': Timestamp.fromDate(lastMessageTime),
        'unreadCount': unreadCount,
      };

  /// Create ChatModel from Firestore document
  factory ChatModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return ChatModel(
      chatId: doc.id,
      participants: List<String>.from(data['participants'] as List<dynamic>? ?? <String>[]),
      lastMessage: data['lastMessage'] as String? ?? '',
      lastSenderId: data['lastSenderId'] as String? ?? '',
      lastMessageTime: data['lastMessageTime'] != null
          ? (data['lastMessageTime'] as Timestamp).toDate()
          : DateTime.now(),
      unreadCount: (data['unreadCount'] as Map<String, dynamic>? ?? <String, dynamic>{})
          .map((key, value) => MapEntry(key, (value as num?)?.toInt() ?? 0)),
      messages: [],
    );
  }

  int unreadForUser(String userId) => unreadCount[userId] ?? 0;

  @override
  String toString() =>
      'ChatModel(chatId: $chatId, participants: ${participants.length})';
}

class MessageModel {
  final String messageId;
  final String senderId;
  final String recipientId;
  final String senderUsername;
  final String content;
  final DateTime timestamp;
  final bool isRead;
  final bool isEncrypted;
  final String? cipherText;
  final String? nonce;
  final String? mac;
  final String? senderPublicKey;
  final String? recipientPublicKey;
  final String? senderKeyId;
  final String? recipientKeyId;

  MessageModel({
    required this.messageId,
    required this.senderId,
    required this.recipientId,
    required this.senderUsername,
    required this.content,
    required this.timestamp,
    required this.isRead,
    this.isEncrypted = false,
    this.cipherText,
    this.nonce,
    this.mac,
    this.senderPublicKey,
    this.recipientPublicKey,
    this.senderKeyId,
    this.recipientKeyId,
  });

  /// Convert MessageModel to Firestore JSON
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'senderId': senderId,
      'recipientId': recipientId,
      'senderUsername': senderUsername,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'isEncrypted': isEncrypted,
    };

    if (isEncrypted) {
      data['cipherText'] = cipherText ?? '';
      data['nonce'] = nonce ?? '';
      data['mac'] = mac ?? '';
      data['senderPublicKey'] = senderPublicKey ?? '';
      data['recipientPublicKey'] = recipientPublicKey ?? '';
      data['senderKeyId'] = senderKeyId ?? '';
      data['recipientKeyId'] = recipientKeyId ?? '';
    } else {
      data['content'] = content;
    }

    return data;
  }

  /// Create MessageModel from Firestore document
  factory MessageModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return MessageModel(
      messageId: doc.id,
      senderId: data['senderId'] as String? ?? '',
      recipientId: data['recipientId'] as String? ?? '',
      senderUsername: data['senderUsername'] as String? ?? 'Anonymous',
      content: data['content'] as String? ?? '',
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      isRead: data['isRead'] as bool? ?? false,
      isEncrypted: data['isEncrypted'] as bool? ?? false,
      cipherText: data['cipherText'] as String?,
      nonce: data['nonce'] as String?,
      mac: data['mac'] as String?,
      senderPublicKey: data['senderPublicKey'] as String?,
      recipientPublicKey: data['recipientPublicKey'] as String?,
      senderKeyId: data['senderKeyId'] as String?,
      recipientKeyId: data['recipientKeyId'] as String?,
    );
  }

  MessageModel copyWith({
    String? messageId,
    String? senderId,
    String? recipientId,
    String? senderUsername,
    String? content,
    DateTime? timestamp,
    bool? isRead,
    bool? isEncrypted,
    String? cipherText,
    String? nonce,
    String? mac,
    String? senderPublicKey,
    String? recipientPublicKey,
    String? senderKeyId,
    String? recipientKeyId,
  }) {
    return MessageModel(
      messageId: messageId ?? this.messageId,
      senderId: senderId ?? this.senderId,
      recipientId: recipientId ?? this.recipientId,
      senderUsername: senderUsername ?? this.senderUsername,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      cipherText: cipherText ?? this.cipherText,
      nonce: nonce ?? this.nonce,
      mac: mac ?? this.mac,
      senderPublicKey: senderPublicKey ?? this.senderPublicKey,
      recipientPublicKey: recipientPublicKey ?? this.recipientPublicKey,
      senderKeyId: senderKeyId ?? this.senderKeyId,
      recipientKeyId: recipientKeyId ?? this.recipientKeyId,
    );
  }

  @override
  String toString() =>
      'MessageModel(messageId: $messageId, from: $senderUsername)';
}
