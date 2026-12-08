import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:maskify/models/user_model.dart';
import 'package:maskify/models/post_model.dart';
import 'package:maskify/models/comment_model.dart';
import 'package:maskify/models/community_model.dart';
import 'package:maskify/models/chat_model.dart';
import 'package:maskify/models/notification_model.dart';
import 'package:maskify/core/services/chat_encryption_service.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._();
  static FirestoreService get instance => _instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _encryptionReadyForUserId;
  final Map<String, Map<String, String>> _userCryptoCache = <String, Map<String, String>>{};
  final Map<String, _DecryptedMessageCacheEntry> _decryptedMessageCache = <String, _DecryptedMessageCacheEntry>{};

  factory FirestoreService() => _instance;
  FirestoreService._();

  // ================= USERS =================

  Future<void> createUser(UserModel user) async {
    await _firestore.collection('users').doc(user.userId).set(user.toJson());
  }

  Future<UserModel?> getUser(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    return doc.exists ? UserModel.fromFirestore(doc) : null;
  }

  Stream<UserModel?> getUserStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromFirestore(doc) : null);
  }

  // ================= POSTS =================

  Future<String> createPost(PostModel post) async {
    final doc = await _firestore.collection('posts').add(post.toJson());
    return doc.id;
  }

  Stream<List<PostModel>> getPostsStream() {
    return _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => PostModel.fromFirestore(d)).toList(),
        );
  }

  Future<void> deletePost(String postId) async {
    await _firestore.collection('posts').doc(postId).delete();
  }

  Future<void> updatePost(String postId, Map<String, dynamic> data) async {
    await _firestore.collection('posts').doc(postId).update(data);
  }

  Stream<int> getCommentCount(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  Future<void> upvotePost(String postId, String userId) async {
    final postRef = _firestore.collection('posts').doc(postId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(postRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      final upvotes = List<String>.from(data['upvotes'] ?? []);
      final downvotes = List<String>.from(data['downvotes'] ?? []);

      if (upvotes.contains(userId)) {
        upvotes.remove(userId);
      } else {
        upvotes.add(userId);
        downvotes.remove(userId);
      }

      transaction.update(postRef, {'upvotes': upvotes, 'downvotes': downvotes});
    });
  }

  Future<void> downvotePost(String postId, String userId) async {
    final postRef = _firestore.collection('posts').doc(postId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(postRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      final upvotes = List<String>.from(data['upvotes'] ?? []);
      final downvotes = List<String>.from(data['downvotes'] ?? []);

      if (downvotes.contains(userId)) {
        downvotes.remove(userId);
      } else {
        downvotes.add(userId);
        upvotes.remove(userId);
      }

      transaction.update(postRef, {'upvotes': upvotes, 'downvotes': downvotes});
    });
  }

  // ================= LIKES =================

  Future<void> likePost(String postId, String userId) async {
    await _firestore
        .collection('posts')
        .doc(postId)
        .collection('likes')
        .doc(userId)
        .set({'userId': userId, 'createdAt': FieldValue.serverTimestamp()});
  }

  Future<void> unlikePost(String postId, String userId) async {
    await _firestore
        .collection('posts')
        .doc(postId)
        .collection('likes')
        .doc(userId)
        .delete();
  }

  Stream<int> getLikesCount(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('likes')
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  // ================= COMMENTS =================

  Future<String> createComment(String postId, CommentModel comment) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in to post a comment.');
    }

    try {
      final commentData = comment.toJson()
        ..addAll({
          'userId': currentUser.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': null,
        });

      final doc = await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .add(commentData);
      return doc.id;
    } on FirebaseException catch (e) {
      debugPrint(
        'FirestoreService.createComment failed: ${e.code} ${e.message}',
      );
      rethrow;
    }
  }

  Stream<List<CommentModel>> getComments(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => CommentModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<CommentModel>> getPostCommentsStream(String postId) {
    return getComments(postId);
  }

  Future<void> upvoteComment(
    String postId,
    String commentId,
    String userId,
  ) async {
    final commentRef = _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(commentRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      final upvotes = List<String>.from(data['upvotes'] ?? []);
      final downvotes = List<String>.from(data['downvotes'] ?? []);

      if (upvotes.contains(userId)) {
        upvotes.remove(userId);
      } else {
        upvotes.add(userId);
        downvotes.remove(userId);
      }

      transaction.update(commentRef, {
        'upvotes': upvotes,
        'downvotes': downvotes,
      });
    });
  }

  Future<void> downvoteComment(
    String postId,
    String commentId,
    String userId,
  ) async {
    final commentRef = _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(commentRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      final upvotes = List<String>.from(data['upvotes'] ?? []);
      final downvotes = List<String>.from(data['downvotes'] ?? []);

      if (downvotes.contains(userId)) {
        downvotes.remove(userId);
      } else {
        downvotes.add(userId);
        upvotes.remove(userId);
      }

      transaction.update(commentRef, {
        'upvotes': upvotes,
        'downvotes': downvotes,
      });
    });
  }

  Future<PostModel?> getPost(String postId) async {
    final doc = await _firestore.collection('posts').doc(postId).get();
    return doc.exists ? PostModel.fromFirestore(doc) : null;
  }

  Stream<PostModel?> getPostStream(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .snapshots()
        .map((doc) => doc.exists ? PostModel.fromFirestore(doc) : null);
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(userId).update(data);
  }

  Stream<int> getUserPostCountStream(String userId) {
    return _firestore
        .collection('posts')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  Future<void> updateComment(
    String postId,
    String commentId,
    String content,
  ) async {
    try {
      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .update({
            'content': content,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } on FirebaseException catch (e) {
      debugPrint(
        'FirestoreService.updateComment failed: ${e.code} ${e.message}',
      );
      rethrow;
    }
  }

  Future<void> deleteComment(String postId, String commentId) async {
    try {
      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .delete();
    } on FirebaseException catch (e) {
      debugPrint(
        'FirestoreService.deleteComment failed: ${e.code} ${e.message}',
      );
      rethrow;
    }
  }

  Future<void> deleteCommentThread(String postId, String commentId) async {
    try {
      final repliesSnapshot = await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .collection('replies')
          .get();

      final batch = _firestore.batch();

      for (final replyDoc in repliesSnapshot.docs) {
        batch.delete(replyDoc.reference);
      }

      batch.delete(
        _firestore
            .collection('posts')
            .doc(postId)
            .collection('comments')
            .doc(commentId),
      );

      await batch.commit();
    } on FirebaseException catch (e) {
      debugPrint(
        'FirestoreService.deleteCommentThread failed: ${e.code} ${e.message}',
      );
      rethrow;
    }
  }

  // ================= REPLIES =================

  Future<String> createReply(
    String postId,
    String commentId,
    CommentModel reply,
  ) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in to post a reply.');
    }

    try {
      final replyData = reply.toJson()
        ..addAll({
          'userId': currentUser.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': null,
        });

      final doc = await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .collection('replies')
          .add(replyData);
      return doc.id;
    } on FirebaseException catch (e) {
      debugPrint('FirestoreService.createReply failed: ${e.code} ${e.message}');
      rethrow;
    }
  }

  Stream<List<CommentModel>> getReplies(String postId, String commentId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .collection('replies')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => CommentModel.fromFirestore(d)).toList(),
        );
  }

  Future<void> deleteReply(
    String postId,
    String commentId,
    String replyId,
  ) async {
    await _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .collection('replies')
        .doc(replyId)
        .delete();
  }

  Future<void> updateReply(
    String postId,
    String commentId,
    String replyId,
    String content,
  ) async {
    await _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .collection('replies')
        .doc(replyId)
        .update({
          'content': content,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> upvoteReply(
    String postId,
    String commentId,
    String replyId,
    String userId,
  ) async {
    final replyRef = _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .collection('replies')
        .doc(replyId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(replyRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      final upvotes = List<String>.from(data['upvotes'] ?? []);
      final downvotes = List<String>.from(data['downvotes'] ?? []);

      if (upvotes.contains(userId)) {
        upvotes.remove(userId);
      } else {
        upvotes.add(userId);
        downvotes.remove(userId);
      }

      transaction.update(replyRef, {
        'upvotes': upvotes,
        'downvotes': downvotes,
      });
    });
  }

  Future<void> downvoteReply(
    String postId,
    String commentId,
    String replyId,
    String userId,
  ) async {
    final replyRef = _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .collection('replies')
        .doc(replyId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(replyRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      final upvotes = List<String>.from(data['upvotes'] ?? []);
      final downvotes = List<String>.from(data['downvotes'] ?? []);

      if (downvotes.contains(userId)) {
        downvotes.remove(userId);
      } else {
        downvotes.add(userId);
        upvotes.remove(userId);
      }

      transaction.update(replyRef, {
        'upvotes': upvotes,
        'downvotes': downvotes,
      });
    });
  }

  // ================= COMMUNITIES =================

  Future<String> createCommunity(CommunityModel community) async {
    final doc = await _firestore
        .collection('communities')
        .add(community.toJson());
    return doc.id;
  }

  Stream<List<CommunityModel>> getCommunities({bool onlyPublic = false}) {
    if (onlyPublic) {
      return _firestore
          .collection('communities')
          .where('isPrivate', isEqualTo: false)
          .snapshots()
          .map(
            (snap) =>
                snap.docs.map((d) => CommunityModel.fromFirestore(d)).toList(),
          );
    }

    return _firestore
        .collection('communities')
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => CommunityModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<CommunityModel>> getCommunitiesStream() {
    return getCommunities();
  }

  Stream<List<CommunityModel>> getPublicCommunitiesStream() {
    return getCommunities(onlyPublic: true);
  }

  Future<List<CommunityModel>> getAccessibleCommunities() async {
    final publicSnapshot = await _firestore
        .collection('communities')
        .where('isPrivate', isEqualTo: false)
        .get();

    final accessible = <String, CommunityModel>{};
    for (final doc in publicSnapshot.docs) {
      final community = CommunityModel.fromFirestore(doc);
      accessible[community.communityId] = community;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      final memberSnapshot = await _firestore
          .collection('communities')
          .where('members', arrayContains: currentUser.uid)
          .get();
      for (final doc in memberSnapshot.docs) {
        final community = CommunityModel.fromFirestore(doc);
        accessible[community.communityId] = community;
      }
    }

    final communities = accessible.values.toList();
    communities.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return communities;
  }

  Stream<List<CommunityModel>> getMyCommunitiesStream(String userId) {
    return _firestore
        .collection('communities')
        .where('members', arrayContains: userId)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => CommunityModel.fromFirestore(d)).toList(),
        );
  }

  Stream<CommunityModel?> getCommunityStream(String communityId) {
    return _firestore
        .collection('communities')
        .doc(communityId)
        .snapshots()
        .map((doc) => doc.exists ? CommunityModel.fromFirestore(doc) : null);
  }

  Future<void> joinCommunity(String communityId, String userId) async {
    final docRef = _firestore.collection('communities').doc(communityId);
    final snapshot = await docRef.get();
    if (!snapshot.exists) throw Exception('Community not found');

    final data = snapshot.data() as Map<String, dynamic>;
    final isPrivate = data['isPrivate'] as bool? ?? false;
    final creatorId = data['creatorId'] as String? ?? '';

    if (isPrivate) {
      await docRef.update({
        'pendingRequests': FieldValue.arrayUnion([userId]),
      });

      // Send notification to community creator with username
      if (creatorId.isNotEmpty) {
        final userDoc = await _firestore.collection('users').doc(userId).get();
        final username = userDoc.exists && userDoc.data() != null
            ? userDoc.data()!['username'] ?? 'Unknown User'
            : 'Unknown User';

        final notification = NotificationModel(
          notificationId: '', // Will be set by Firestore
          recipientId: creatorId,
          senderId: userId,
          type: NotificationType.joinRequest,
          title: 'Join Request',
          message: '$username wants to join your community',
          data: {'communityId': communityId, 'username': username},
          isRead: false,
          createdAt: DateTime.now(),
        );
        await createNotification(notification);
      }
    } else {
      await docRef.update({
        'members': FieldValue.arrayUnion([userId]),
        'memberCount': FieldValue.increment(1),
      });
    }
  }

  Future<void> leaveCommunity(String communityId, String userId) async {
    final docRef = _firestore.collection('communities').doc(communityId);
    await docRef.update({
      'members': FieldValue.arrayRemove([userId]),
      'memberCount': FieldValue.increment(-1),
    });
  }

  Future<void> deleteCommunity(String communityId) async {
    final docRef = _firestore.collection('communities').doc(communityId);
    await docRef.delete();
  }

  Future<void> approveJoinRequest(String communityId, String userId) async {
    final docRef = _firestore.collection('communities').doc(communityId);
    await docRef.update({
      'pendingRequests': FieldValue.arrayRemove([userId]),
      'members': FieldValue.arrayUnion([userId]),
      'memberCount': FieldValue.increment(1),
    });
  }

  Future<void> rejectJoinRequest(String communityId, String userId) async {
    final docRef = _firestore.collection('communities').doc(communityId);
    await docRef.update({
      'pendingRequests': FieldValue.arrayRemove([userId]),
    });
  }

  // ================= CHATS =================

  String _directChatId(String firstUserId, String secondUserId) {
    final ids = [firstUserId, secondUserId]..sort();
    return 'direct_${ids[0]}_${ids[1]}';
  }

  Future<void> ensureCurrentUserEncryptionReady() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in for secure messaging.');
    }

    if (_encryptionReadyForUserId == currentUser.uid) {
      return;
    }

    final encryption = ChatEncryptionService.instance;
    final publicKey = await encryption.ensureAndGetPublicKey(currentUser.uid);
    final currentKeyId = await encryption.getCurrentKeyId(currentUser.uid);

    await _firestore.collection('users').doc(currentUser.uid).set({
      '_chatPublicKey': publicKey,
      '_chatCurrentKeyId': currentKeyId,
      '_chatKeyUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    _encryptionReadyForUserId = currentUser.uid;
    _userCryptoCache[currentUser.uid] = {
      'publicKey': publicKey,
      'keyId': currentKeyId,
    };
  }

  Future<Map<String, String>?> _getUserChatCryptoInfo(String userId) async {
    final cached = _userCryptoCache[userId];
    if (cached != null) {
      return cached;
    }

    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      return null;
    }

    final data = userDoc.data();
    final publicKey = data?['_chatPublicKey'] as String?;
    final keyId = data?['_chatCurrentKeyId'] as String?;
    if (publicKey == null || publicKey.isEmpty) {
      return null;
    }

    final resolved = {
      'publicKey': publicKey,
      'keyId': (keyId == null || keyId.isEmpty) ? 'legacy' : keyId,
    };

    _userCryptoCache[userId] = resolved;
    return resolved;
  }

  Future<void> createOrRefreshCurrentUserKeyBackup(String recoveryPassphrase) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('You must be signed in to create a key backup.');
    }

    await ensureCurrentUserEncryptionReady();
    final backup = await ChatEncryptionService.instance.createEncryptedBackup(
      userId: currentUser.uid,
      recoveryPassphrase: recoveryPassphrase,
    );

    await _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('chat_key_backups')
        .doc('main')
        .set({
      ...backup,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> rotateCurrentUserChatKeys(String recoveryPassphrase) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('You must be signed in to rotate keys.');
    }

    final backup = await ChatEncryptionService.instance
        .rotateKeyAndCreateEncryptedBackup(
      userId: currentUser.uid,
      recoveryPassphrase: recoveryPassphrase,
    );

    final encryption = ChatEncryptionService.instance;
    final newPublicKey = await encryption.ensureAndGetPublicKey(currentUser.uid);
    final newCurrentKeyId = await encryption.getCurrentKeyId(currentUser.uid);

    await _firestore.collection('users').doc(currentUser.uid).set({
      '_chatPublicKey': newPublicKey,
      '_chatCurrentKeyId': newCurrentKeyId,
      '_chatKeyUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    _encryptionReadyForUserId = currentUser.uid;
    _userCryptoCache[currentUser.uid] = {
      'publicKey': newPublicKey,
      'keyId': newCurrentKeyId,
    };

    await _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('chat_key_backups')
        .doc('main')
        .set({
      ...backup,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> recoverCurrentUserChatKeys(String recoveryPassphrase) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('You must be signed in to recover keys.');
    }

    final backupDoc = await _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('chat_key_backups')
        .doc('main')
        .get();

    if (!backupDoc.exists) {
      throw Exception('No key backup found for this account.');
    }

    final backup = backupDoc.data() as Map<String, dynamic>;
    await ChatEncryptionService.instance.recoverFromEncryptedBackup(
      userId: currentUser.uid,
      recoveryPassphrase: recoveryPassphrase,
      backup: backup,
    );

    final encryption = ChatEncryptionService.instance;
    final restoredPublicKey = await encryption.ensureAndGetPublicKey(currentUser.uid);
    final restoredKeyId = await encryption.getCurrentKeyId(currentUser.uid);

    await _firestore.collection('users').doc(currentUser.uid).set({
      '_chatPublicKey': restoredPublicKey,
      '_chatCurrentKeyId': restoredKeyId,
      '_chatKeyUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    _encryptionReadyForUserId = currentUser.uid;
    _userCryptoCache[currentUser.uid] = {
      'publicKey': restoredPublicKey,
      'keyId': restoredKeyId,
    };
  }

  Future<String> getOrCreateDirectChat(String otherUserId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('You must sign in before starting a chat.');
    }

    if (currentUser.uid == otherUserId) {
      throw Exception('You cannot create a chat with yourself.');
    }

    await ensureCurrentUserEncryptionReady();
    final chatId = _directChatId(currentUser.uid, otherUserId);
    final chatRef = _firestore.collection('chats').doc(chatId);

    final participants = [currentUser.uid, otherUserId]..sort();
    await chatRef.set({
      'participants': participants,
      'lastMessage': '',
      'lastSenderId': '',
      'lastMessageTime': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'unreadCount': {
        currentUser.uid: 0,
        otherUserId: 0,
      },
    }, SetOptions(merge: true));

    return chatId;
  }

  Future<String> createChat(ChatModel chat) async {
    final doc = await _firestore.collection('chats').add(chat.toJson());
    return doc.id;
  }

  Stream<List<ChatModel>> getUserChats(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snap) {
          final chats = snap.docs
              .map((d) => ChatModel.fromFirestore(d))
              .toList();
          chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          return chats;
        });
  }

  Stream<int> getUnreadChatCount(String userId) {
    return getUserChats(userId).map((chats) {
      var total = 0;
      for (final chat in chats) {
        total += chat.unreadForUser(userId);
      }
      return total;
    });
  }

  Stream<List<MessageModel>> getMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => MessageModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<MessageModel>> getDecryptedDirectMessages({
    required String chatId,
    required String currentUserId,
  }) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(80)
        .snapshots()
        .asyncMap((snap) async {
      final decrypted = await Future.wait(
        snap.docs.map((doc) async {
          final rawMessage = MessageModel.fromFirestore(doc);

          if (!rawMessage.isEncrypted) {
            return rawMessage;
          }

          final cacheKey = _messageCacheKey(rawMessage);
          final cached = _decryptedMessageCache[rawMessage.messageId];
          if (cached != null && cached.cacheKey == cacheKey) {
            return rawMessage.copyWith(content: cached.content);
          }

          try {
            final senderPublicKey = rawMessage.senderPublicKey;
            final remotePublicKey = rawMessage.senderId == currentUserId
                ? rawMessage.recipientPublicKey
                : senderPublicKey;

            final localPreferredKeyId = rawMessage.senderId == currentUserId
                ? rawMessage.senderKeyId
                : rawMessage.recipientKeyId;

            if (remotePublicKey == null || remotePublicKey.isEmpty) {
              throw Exception('Missing remote public key');
            }

            final clearText = await ChatEncryptionService.instance.decryptDirectMessage(
              chatId: chatId,
              currentUserId: currentUserId,
              remotePublicKeyBase64: remotePublicKey,
              cipherTextBase64: rawMessage.cipherText ?? '',
              nonceBase64: rawMessage.nonce ?? '',
              macBase64: rawMessage.mac ?? '',
              localPreferredKeyId: localPreferredKeyId,
            );

            _decryptedMessageCache[rawMessage.messageId] = _DecryptedMessageCacheEntry(
              cacheKey: cacheKey,
              content: clearText,
            );

            return rawMessage.copyWith(content: clearText);
          } catch (_) {
            return rawMessage.copyWith(content: '[Unable to decrypt message]');
          }
        }),
      );

      return decrypted;
    });
  }

  Future<void> sendEncryptedDirectMessage({
    required String chatId,
    required String recipientUserId,
    required String senderUsername,
    required String plaintext,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('You must be signed in to send a message.');
    }

    if (plaintext.trim().isEmpty) {
      return;
    }

    if (_encryptionReadyForUserId != currentUser.uid) {
      await ensureCurrentUserEncryptionReady();
    }

    final recipientInfo = await _getUserChatCryptoInfo(recipientUserId);
    final recipientPublicKey = recipientInfo?['publicKey'];
    final recipientKeyId = recipientInfo?['keyId'];
    if (recipientPublicKey == null || recipientPublicKey.isEmpty || recipientKeyId == null || recipientKeyId.isEmpty) {
      throw Exception(
        'The recipient is not ready for encrypted chat yet. Ask them to open the app once.',
      );
    }

    final senderKeyId = await ChatEncryptionService.instance.getCurrentKeyId(currentUser.uid);
    final senderPublicKey = await ChatEncryptionService.instance.ensureAndGetPublicKey(currentUser.uid);

    final encryptedPayload = await ChatEncryptionService.instance
        .encryptForDirectMessage(
      chatId: chatId,
      senderUserId: currentUser.uid,
      recipientUserId: recipientUserId,
      recipientPublicKeyBase64: recipientPublicKey,
      recipientKeyId: recipientKeyId,
      plaintext: plaintext,
    );

    await _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
      'senderId': currentUser.uid,
      'recipientId': recipientUserId,
      'senderUsername': senderUsername,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,
      'isEncrypted': true,
      'cipherText': encryptedPayload['cipherText'],
      'nonce': encryptedPayload['nonce'],
      'mac': encryptedPayload['mac'],
      'senderPublicKey': encryptedPayload['senderPublicKey'] ?? senderPublicKey,
      'recipientPublicKey': encryptedPayload['recipientPublicKey'] ?? recipientPublicKey,
      'senderKeyId': encryptedPayload['senderKeyId'] ?? senderKeyId,
      'recipientKeyId': encryptedPayload['recipientKeyId'] ?? recipientKeyId,
    });

    await _firestore.collection('chats').doc(chatId).set({
      'lastMessage': 'Encrypted message',
      'lastSenderId': currentUser.uid,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'unreadCount.$recipientUserId': FieldValue.increment(1),
      'unreadCount.${currentUser.uid}': 0,
    }, SetOptions(merge: true));
  }

  Future<void> deleteDirectChat(String chatId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('You must be signed in to delete chat.');
    }

    final chatRef = _firestore.collection('chats').doc(chatId);
    final chatDoc = await chatRef.get();
    if (!chatDoc.exists) {
      return;
    }

    final data = chatDoc.data();
    final participants = List<String>.from(data?['participants'] as List<dynamic>? ?? <String>[]);
    if (!participants.contains(currentUser.uid)) {
      throw Exception('You are not allowed to delete this chat.');
    }

    while (true) {
      final batchSnap = await chatRef.collection('messages').limit(200).get();
      if (batchSnap.docs.isEmpty) {
        break;
      }

      final batch = _firestore.batch();
      for (final doc in batchSnap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    await chatRef.delete();
  }

  Future<void> markDirectChatAsRead(String chatId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return;
    }

    await _firestore.collection('chats').doc(chatId).set({
      'unreadCount.${currentUser.uid}': 0,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _messageCacheKey(MessageModel message) {
    return [
      message.cipherText ?? '',
      message.nonce ?? '',
      message.mac ?? '',
      message.senderPublicKey ?? '',
      message.recipientPublicKey ?? '',
      message.senderKeyId ?? '',
      message.recipientKeyId ?? '',
    ].join('|');
  }

  Future<void> sendMessage(String chatId, MessageModel message) async {
    await _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add(message.toJson());

    await _firestore.collection('chats').doc(chatId).update({
      'lastMessage': message.content,
      'lastMessageTime': Timestamp.fromDate(message.timestamp),
    });
  }
  // ================= NOTIFICATIONS =================

  Future<String> createNotification(NotificationModel notification) async {
    final doc = await _firestore
        .collection('notifications')
        .add(notification.toJson());
    return doc.id;
  }

  Stream<List<NotificationModel>> getNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => NotificationModel.fromFirestore(d)).toList(),
        );
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore.collection('notifications').doc(notificationId).update({
      'isRead': true,
    });
  }

  Future<void> deleteNotification(String notificationId) async {
    await _firestore.collection('notifications').doc(notificationId).delete();
  }
}

class _DecryptedMessageCacheEntry {
  const _DecryptedMessageCacheEntry({
    required this.cacheKey,
    required this.content,
  });

  final String cacheKey;
  final String content;
}
