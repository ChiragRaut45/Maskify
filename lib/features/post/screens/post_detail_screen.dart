import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/models/post_model.dart';
import 'package:maskify/models/user_model.dart';
import 'package:maskify/models/comment_model.dart';
import 'package:maskify/core/constants/enums.dart';
import 'package:maskify/core/utils/validation_util.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:uuid/uuid.dart';
import 'package:maskify/widgets/flair_badge.dart';

extension DateTimeTimeAgoExtension on DateTime {
  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(this);

    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    return '${(diff.inDays / 30).floor()}mo ago';
  }
}

class PostDetailScreen extends StatefulWidget {
  final String postId;

  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late FirestoreService _firestoreService;
  late AuthService _authService;
  late TextEditingController _commentController;
  UserModel? _currentUser;
  CommentRole _selectedRole = CommentRole.supporter;
  bool _isPostingComment = false;
  bool _isPostVoteInFlight = false;
  final Set<String> _commentVoteInFlight = <String>{};
  final Set<String> _replyVoteInFlight = <String>{};

  @override
  void initState() {
    super.initState();
    _firestoreService = FirestoreService.instance;
    _authService = AuthService.instance;
    _commentController = TextEditingController();
    _loadCurrentUser();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final currentUser = await _authService.getCurrentUser();
    if (!mounted || currentUser == null) return;

    setState(() {
      _currentUser = currentUser;
    });
  }

  void _postComment() async {
    final content = _commentController.text.trim();

    // Validate content
    final validationError = ValidationUtil.validateCommentContent(content);
    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationError), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isPostingComment = true);

    try {
      final currentUser = _currentUser ?? await _authService.getCurrentUser();
      if (currentUser == null) {
        throw Exception('User not found. Please log in again.');
      }

      // Create comment model
      final comment = CommentModel(
        commentId: const Uuid().v4(),
        userId: currentUser.userId,
        username: currentUser.username,
        avatar: currentUser.avatar,
        role: _selectedRole,
        content: content,
        upvotes: <String>[],
        downvotes: <String>[],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Create comment in Firestore (pass postId to service)
      await _firestoreService.createComment(widget.postId, comment);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Comment posted as ${_selectedRole.displayName}! 💬'),
            backgroundColor: Colors.green,
          ),
        );

        _commentController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error posting comment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPostingComment = false);
      }
    }
  }

  /// Delete the post
  Future<void> _deletePost(PostModel post) async {
    // Confirm deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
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
      try {
        await _firestoreService.deletePost(widget.postId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Post deleted'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting post: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Edit the post
  Future<void> _editPost(PostModel post) async {
    final controller = TextEditingController(text: post.content);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Post'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Edit your post...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && result != post.content) {
      try {
        await _firestoreService.updatePost(widget.postId, {
          'content': result,
          'updatedAt': DateTime.now(),
        });
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Post updated'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating post: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Delete a comment
  Future<void> _deleteComment(String commentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Comment'),
        content: const Text('Are you sure you want to delete this comment?'),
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
      await _firestoreService.deleteCommentThread(widget.postId, commentId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Comment deleted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting comment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Edit a comment
  Future<void> _editComment(CommentModel comment) async {
    final controller = TextEditingController(text: comment.content);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Comment'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Edit your comment...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && result != comment.content) {
      try {
        // New signature: updateComment(postId, commentId, newContent)
        await _firestoreService.updateComment(
          widget.postId,
          comment.commentId,
          result,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Comment updated'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating comment: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  /// Upvote a comment
  Future<void> _upvoteComment(String commentId) async {
    if (_commentVoteInFlight.contains(commentId)) return;

    _commentVoteInFlight.add(commentId);
    try {
      final currentUserId = _authService.currentUserId;
      if (currentUserId == null) return;

      await _firestoreService.upvoteComment(
        widget.postId,
        commentId,
        currentUserId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error upvoting: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _commentVoteInFlight.remove(commentId);
    }
  }

  /// Downvote a comment
  Future<void> _downvoteComment(String commentId) async {
    if (_commentVoteInFlight.contains(commentId)) return;

    _commentVoteInFlight.add(commentId);
    try {
      final currentUserId = _authService.currentUserId;
      if (currentUserId == null) return;

      await _firestoreService.downvoteComment(
        widget.postId,
        commentId,
        currentUserId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error downvoting: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _commentVoteInFlight.remove(commentId);
    }
  }

  /// Upvote the post
  Future<void> _upvotePost() async {
    if (_isPostVoteInFlight) return;

    _isPostVoteInFlight = true;
    try {
      final currentUserId = _authService.currentUserId;
      if (currentUserId == null) return;

      await _firestoreService.upvotePost(widget.postId, currentUserId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error upvoting: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _isPostVoteInFlight = false;
    }
  }

  /// Downvote the post
  Future<void> _downvotePost() async {
    if (_isPostVoteInFlight) return;

    _isPostVoteInFlight = true;
    try {
      final currentUserId = _authService.currentUserId;
      if (currentUserId == null) return;

      await _firestoreService.downvotePost(widget.postId, currentUserId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error downvoting: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _isPostVoteInFlight = false;
    }
  }

  Future<void> _replyToComment(CommentModel parentComment) async {
    final currentUser = _currentUser ?? await _authService.getCurrentUser();
    if (currentUser == null) return;
    if (!mounted) return;

    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reply'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Reply to ${parentComment.username}...',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Reply'),
          ),
        ],
      ),
    );

    if (result == null || result.isEmpty) return;

    final validationError = ValidationUtil.validateCommentContent(result);
    if (validationError != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(validationError), backgroundColor: Colors.red),
        );
      }
      return;
    }

    final reply = CommentModel(
      commentId: const Uuid().v4(),
      userId: currentUser.userId,
      username: currentUser.username,
      avatar: currentUser.avatar,
      role: _selectedRole,
      content: result,
      upvotes: <String>[],
      downvotes: <String>[],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      await _firestoreService.createReply(
        widget.postId,
        parentComment.commentId,
        reply,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reply posted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error posting reply: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _editReply(String commentId, CommentModel reply) async {
    final controller = TextEditingController(text: reply.content);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Reply'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Edit your reply...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == null || result.isEmpty || result == reply.content) return;

    try {
      await _firestoreService.updateReply(
        widget.postId,
        commentId,
        reply.commentId,
        result,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reply updated'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating reply: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showCommentActions(CommentModel comment) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: UnhingedColors.bgSurface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Comment actions',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: UnhingedColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _actionSheetTile(
                  icon: Icons.edit,
                  label: 'Edit comment',
                  color: UnhingedColors.secondaryCyan,
                  onTap: () {
                    Navigator.pop(context);
                    _editComment(comment);
                  },
                ),
                const SizedBox(height: 8),
                _actionSheetTile(
                  icon: Icons.delete,
                  label: 'Delete comment',
                  color: UnhingedColors.redToxic,
                  onTap: () {
                    Navigator.pop(context);
                    _deleteComment(comment.commentId);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showReplyActions(String commentId, CommentModel reply) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: UnhingedColors.bgSurface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reply actions',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: UnhingedColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _actionSheetTile(
                  icon: Icons.edit,
                  label: 'Edit reply',
                  color: UnhingedColors.secondaryCyan,
                  onTap: () {
                    Navigator.pop(context);
                    _editReply(commentId, reply);
                  },
                ),
                const SizedBox(height: 8),
                _actionSheetTile(
                  icon: Icons.delete,
                  label: 'Delete reply',
                  color: UnhingedColors.redToxic,
                  onTap: () {
                    Navigator.pop(context);
                    _deleteReply(commentId, reply.commentId);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _actionSheetTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: UnhingedColors.bgMain.withValues(alpha: 0.56),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteReply(String commentId, String replyId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Reply'),
        content: const Text('Are you sure you want to delete this reply?'),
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
      await _firestoreService.deleteReply(widget.postId, commentId, replyId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reply deleted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting reply: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _upvoteReply(String commentId, String replyId) async {
    final voteKey = '$commentId:$replyId';
    if (_replyVoteInFlight.contains(voteKey)) return;

    _replyVoteInFlight.add(voteKey);
    try {
      final currentUserId = _authService.currentUserId;
      if (currentUserId == null) return;

      await _firestoreService.upvoteReply(
        widget.postId,
        commentId,
        replyId,
        currentUserId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error upvoting reply: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _replyVoteInFlight.remove(voteKey);
    }
  }

  Future<void> _downvoteReply(String commentId, String replyId) async {
    final voteKey = '$commentId:$replyId';
    if (_replyVoteInFlight.contains(voteKey)) return;

    _replyVoteInFlight.add(voteKey);
    try {
      final currentUserId = _authService.currentUserId;
      if (currentUserId == null) return;

      await _firestoreService.downvoteReply(
        widget.postId,
        commentId,
        replyId,
        currentUserId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error downvoting reply: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _replyVoteInFlight.remove(voteKey);
    }
  }

  PostFlair _getPostFlair(int upvotes, int downvotes) {
    final ratio = upvotes > 0 ? downvotes / upvotes : 0;
    if (ratio > 0.8 && upvotes + downvotes > 10) {
      return PostFlair.controversial;
    }
    if (downvotes > upvotes && upvotes + downvotes > 20) {
      return PostFlair.downvoted;
    }
    if (upvotes > 100) {
      return PostFlair.hotTake;
    }
    return PostFlair.toxic;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post'), centerTitle: true),
      body: StreamBuilder<PostModel?>(
        stream: _firestoreService.getPostStream(widget.postId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Post not found'));
          }

          final post = snapshot.data!;
          final currentUserId = _authService.currentUserId;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Post Details
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: UnhingedColors.primaryPurple,
                            child: Text(
                              post.username.isNotEmpty
                                  ? post.username[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  post.username,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  post.community,
                                  style: const TextStyle(
                                    color: UnhingedColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  post.type.displayName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: UnhingedColors.primaryPurple,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text(post.type.emoji),
                            backgroundColor: UnhingedColors.primaryPurple
                                .withValues(alpha: 0.2),
                          ),
                          const SizedBox(width: 4),
                          FlairBadge(
                            flair: _getPostFlair(
                              post.upvoteCount,
                              post.downvoteCount,
                            ),
                            highlighted: post.upvoteCount > 50,
                          ),
                          if (currentUserId == post.userId) ...[
                            const SizedBox(width: 8),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _editPost(post);
                                } else if (value == 'delete') {
                                  _deletePost(post);
                                }
                              },
                              itemBuilder: (BuildContext context) => [
                                const PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                              child: const Icon(Icons.more_vert),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Content
                      Text(post.content, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 16),

                      // Tags
                      if (post.postTags.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          children: post.postTags
                              .map((tag) => Chip(label: Text(tag)))
                              .toList(),
                        ),
                      const SizedBox(height: 16),

                      // Vote stats
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: UnhingedColors.bgSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            GestureDetector(
                              onTap: _isPostVoteInFlight ? null : _upvotePost,
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.thumb_up,
                                    size: 20,
                                    color:
                                        currentUserId != null &&
                                            post.upvotes.contains(currentUserId)
                                        ? Colors.green
                                        : null,
                                  ),
                                  Text('${post.upvoteCount}'),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: _isPostVoteInFlight ? null : _downvotePost,
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.thumb_down,
                                    size: 20,
                                    color:
                                        currentUserId != null &&
                                            post.downvotes.contains(
                                              currentUserId,
                                            )
                                        ? Colors.red
                                        : null,
                                  ),
                                  Text('${post.downvoteCount}'),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                const Icon(Icons.comment, size: 20),
                                StreamBuilder<int>(
                                  stream: _firestoreService.getCommentCount(
                                    widget.postId,
                                  ),
                                  builder: (context, snapshot) {
                                    final count = snapshot.data ?? 0;
                                    return Text('$count');
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),
                _buildCommentsSection(currentUserId),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommentsSection(String? currentUserId) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              UnhingedColors.bgSurface,
              UnhingedColors.bgSurface.withValues(alpha: 0.88),
              UnhingedColors.bgMain,
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: UnhingedColors.borderColor.withValues(alpha: 0.35),
          ),
        ),
        child: StreamBuilder<List<CommentModel>>(
          stream: _firestoreService.getPostCommentsStream(widget.postId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error loading comments: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final comments = snapshot.data ?? [];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Comments',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: UnhingedColors.primaryPurple.withValues(
                          alpha: 0.14,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: UnhingedColors.primaryPurple.withValues(
                            alpha: 0.28,
                          ),
                        ),
                      ),
                      child: Text(
                        '${comments.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: UnhingedColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Your role',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: UnhingedColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CommentRole.values.map((role) {
                    final isSelected = _selectedRole == role;
                    return ChoiceChip(
                      label: Text('${role.emoji} ${role.displayName}'),
                      selected: isSelected,
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() => _selectedRole = role);
                      },
                      backgroundColor: UnhingedColors.bgMain.withValues(
                        alpha: 0.72,
                      ),
                      selectedColor: UnhingedColors.secondaryCyan.withValues(
                        alpha: 0.92,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? UnhingedColors.bgMain
                            : UnhingedColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? UnhingedColors.secondaryCyan
                            : UnhingedColors.borderColor.withValues(
                                alpha: 0.75,
                              ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: UnhingedColors.bgMain.withValues(alpha: 0.64),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: UnhingedColors.borderColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: TextField(
                    controller: _commentController,
                    maxLines: 4,
                    minLines: 3,
                    style: const TextStyle(
                      color: UnhingedColors.textPrimary,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText:
                          'Share your ${_selectedRole.displayName.toLowerCase()} perspective...',
                      hintStyle: const TextStyle(
                        color: UnhingedColors.textSecondary,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isPostingComment ? null : _postComment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: UnhingedColors.primaryPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      disabledBackgroundColor: UnhingedColors.primaryPurple
                          .withValues(alpha: 0.45),
                    ),
                    child: _isPostingComment
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text(
                            'Post Comment',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                if (comments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: UnhingedColors.bgMain.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: UnhingedColors.borderColor.withValues(
                          alpha: 0.28,
                        ),
                      ),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          size: 36,
                          color: UnhingedColors.textSecondary,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No comments yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: UnhingedColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Be the first to start this conversation.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: UnhingedColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Comments (${comments.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: UnhingedColors.textPrimary,
                      ),
                    ),
                  ),
                  ...comments.map(
                    (comment) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              UnhingedColors.bgSurface,
                              UnhingedColors.bgSurface.withValues(alpha: 0.86),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: comment.userId == currentUserId
                                ? UnhingedColors.primaryPurple.withValues(
                                    alpha: 0.42,
                                  )
                                : UnhingedColors.borderColor.withValues(
                                    alpha: 0.32,
                                  ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor: UnhingedColors.primaryPurple,
                                  child: Text(
                                    comment.username.isNotEmpty
                                        ? comment.username[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              comment.username,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: UnhingedColors.bgMain
                                                  .withValues(alpha: 0.85),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: UnhingedColors
                                                    .borderColor
                                                    .withValues(alpha: 0.32),
                                              ),
                                            ),
                                            child: Text(
                                              '${comment.role.emoji} ${comment.role.displayName}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: UnhingedColors
                                                    .textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        comment.createdAt.timeAgo,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: UnhingedColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (comment.userId == currentUserId)
                                  IconButton(
                                    onPressed: () =>
                                        _showCommentActions(comment),
                                    icon: const Icon(
                                      Icons.more_horiz,
                                      size: 20,
                                      color: UnhingedColors.textSecondary,
                                    ),
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                    splashRadius: 18,
                                    tooltip: 'Comment actions',
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              comment.content,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: UnhingedColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => _replyToComment(comment),
                                icon: const Icon(Icons.reply, size: 16),
                                label: const Text('Reply'),
                                style: TextButton.styleFrom(
                                  foregroundColor: UnhingedColors.secondaryCyan,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  minimumSize: const Size(0, 0),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            StreamBuilder<List<CommentModel>>(
                              stream: _firestoreService.getReplies(
                                widget.postId,
                                comment.commentId,
                              ),
                              builder: (context, replySnapshot) {
                                if (replySnapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const SizedBox.shrink();
                                }

                                if (replySnapshot.hasError) {
                                  return Text(
                                    'Reply load error',
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                      fontSize: 12,
                                    ),
                                  );
                                }

                                final replies = replySnapshot.data ?? [];
                                if (replies.isEmpty) {
                                  return const SizedBox.shrink();
                                }

                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: UnhingedColors.bgMain.withValues(
                                      alpha: 0.5,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: UnhingedColors.secondaryCyan
                                          .withValues(alpha: 0.14),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Replies (${replies.length})',
                                        style: const TextStyle(
                                          color: UnhingedColors.textSecondary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ...replies.map(
                                        (reply) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .surface
                                                  .withValues(alpha: 0.65),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color:
                                                    reply.userId ==
                                                        currentUserId
                                                    ? UnhingedColors
                                                          .secondaryCyan
                                                          .withValues(
                                                            alpha: 0.26,
                                                          )
                                                    : UnhingedColors.borderColor
                                                          .withValues(
                                                            alpha: 0.22,
                                                          ),
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    CircleAvatar(
                                                      radius: 13,
                                                      backgroundColor:
                                                          UnhingedColors
                                                              .bgSurface,
                                                      child: Text(
                                                        reply
                                                                .username
                                                                .isNotEmpty
                                                            ? reply.username[0]
                                                                  .toUpperCase()
                                                            : '?',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Row(
                                                            children: [
                                                              Flexible(
                                                                child: Text(
                                                                  reply
                                                                      .username,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .ellipsis,
                                                                  style: const TextStyle(
                                                                    fontSize:
                                                                        12,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 6,
                                                              ),
                                                              Text(
                                                                reply
                                                                    .role
                                                                    .emoji,
                                                                style:
                                                                    const TextStyle(
                                                                      fontSize:
                                                                          11,
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                          const SizedBox(
                                                            height: 3,
                                                          ),
                                                          Text(
                                                            reply.content,
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 13,
                                                                  height: 1.35,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    if (reply.userId ==
                                                        currentUserId)
                                                      IconButton(
                                                        onPressed: () =>
                                                            _showReplyActions(
                                                              comment.commentId,
                                                              reply,
                                                            ),
                                                        icon: const Icon(
                                                          Icons.more_horiz,
                                                          size: 18,
                                                          color: UnhingedColors
                                                              .textSecondary,
                                                        ),
                                                        constraints:
                                                            const BoxConstraints(),
                                                        padding:
                                                            EdgeInsets.zero,
                                                        splashRadius: 18,
                                                        tooltip:
                                                            'Reply actions',
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Row(
                                                  children: [
                                                    _buildVotePill(
                                                      icon: Icons.thumb_up,
                                                      count: reply.upvoteCount,
                                                      active:
                                                          currentUserId !=
                                                              null &&
                                                          reply.upvotes
                                                              .contains(
                                                                currentUserId,
                                                              ),
                                                      activeColor: Colors.green,
                                                      onTap: () => _upvoteReply(
                                                        comment.commentId,
                                                        reply.commentId,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    _buildVotePill(
                                                      icon: Icons.thumb_down,
                                                      count:
                                                          reply.downvoteCount,
                                                      active:
                                                          currentUserId !=
                                                              null &&
                                                          reply.downvotes
                                                              .contains(
                                                                currentUserId,
                                                              ),
                                                      activeColor: Colors.red,
                                                      onTap: () =>
                                                          _downvoteReply(
                                                            comment.commentId,
                                                            reply.commentId,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _buildVotePill(
                                  icon: Icons.thumb_up,
                                  count: comment.upvoteCount,
                                  active:
                                      currentUserId != null &&
                                      comment.upvotes.contains(currentUserId),
                                  activeColor: Colors.green,
                                  onTap: () =>
                                      _upvoteComment(comment.commentId),
                                ),
                                const SizedBox(width: 8),
                                _buildVotePill(
                                  icon: Icons.thumb_down,
                                  count: comment.downvoteCount,
                                  active:
                                      currentUserId != null &&
                                      comment.downvotes.contains(currentUserId),
                                  activeColor: Colors.red,
                                  onTap: () =>
                                      _downvoteComment(comment.commentId),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildVotePill({
    required IconData icon,
    required int count,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.16)
              : UnhingedColors.bgMain.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.38)
                : UnhingedColors.borderColor.withValues(alpha: 0.26),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? activeColor : UnhingedColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? activeColor : UnhingedColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
