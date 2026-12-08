import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:maskify/core/constants/enums.dart';
import 'package:maskify/models/post_model.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/widgets/flair_badge.dart';
import 'package:maskify/widgets/vote_bar.dart';
import 'package:maskify/widgets/rage_meter.dart';
import 'package:maskify/widgets/avatar_selector_widget.dart';
import 'package:maskify/routes/app_routes.dart';

class PostCardWidget extends StatefulWidget {
  final PostModel post;
  final VoidCallback onTap;
  final Function(bool)? onVote;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const PostCardWidget({
    super.key,
    required this.post,
    required this.onTap,
    this.onVote,
    this.onDelete,
    this.onEdit,
  });

  @override
  State<PostCardWidget> createState() => _PostCardWidgetState();
}

class _PostCardWidgetState extends State<PostCardWidget> {
  void _openAuthorProfile() {
    Navigator.of(context).pushNamed(
      AppRoutes.profile,
      arguments: {'userId': widget.post.userId},
    );
  }

  void _handleVote(bool isUpvote) {
    widget.onVote?.call(isUpvote);
  }

  PostFlair _getPostFlair() {
    switch (widget.post.type) {
      case PostType.rant:
        return PostFlair.toxic;
      case PostType.opinion:
        return PostFlair.hotTake;
      case PostType.question:
        return PostFlair.controversial;
    }
  }

  Color _getIntensityColor() {
    final flair = _getPostFlair();
    switch (flair) {
      case PostFlair.hotTake:
        return UnhingedColors.primaryPurple;
      case PostFlair.toxic:
        return UnhingedColors.errorRed;
      case PostFlair.controversial:
        return UnhingedColors.accentPink;
      case PostFlair.unfiltered:
      case PostFlair.cool:
      default:
        return UnhingedColors.greenUpvote;
    }
  }

  String _cleanContent(String content) {
    return content.replaceAll('&#10;', '\n').trim();
  }

  // _getAvatarEmoji removed - use MaskifyAvatars.mapLegacyAvatar + MaskifyAvatarWidget

  String _timeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${dateTime.month}/${dateTime.day}/${dateTime.year}';
    }
  }

  void _showPostMenu() {
    final canEditDelete = widget.onEdit != null || widget.onDelete != null;

    if (!canEditDelete) return;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(1000, 100, 0, 0),
      items: <PopupMenuEntry<String>>[
        if (widget.onEdit != null)
          PopupMenuItem<String>(
            value: 'edit',
            child: const Row(
              children: [
                Icon(Icons.edit, size: 20),
                SizedBox(width: 8),
                Text('Edit', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        if (widget.onDelete != null)
          PopupMenuItem<String>(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete, size: 20, color: UnhingedColors.errorRed),
                SizedBox(width: 8),
                Text('Delete', style: TextStyle(fontWeight: FontWeight.w600, color: UnhingedColors.errorRed)),
              ],
            ),
          ),
      ],
    ).then((value) {
      if (value == 'edit') {
        widget.onEdit?.call();
      } else if (value == 'delete') {
        widget.onDelete?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final intensityColor = _getIntensityColor();
    final flair = _getPostFlair();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: UnhingedColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UnhingedColors.borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: widget.onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left intensity bar
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: intensityColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Avatar
                        GestureDetector(
                          onTap: _openAuthorProfile,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: intensityColor,
                                width: 2,
                              ),
                            ),
                            child: ClipOval(
                              child: MaskifyAvatarWidget(
                                avatarId: MaskifyAvatars.mapLegacyAvatar(widget.post.avatar),
                                size: 36,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Username, community, time, flair
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: _openAuthorProfile,
                                child: Text(
                                  widget.post.username.toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: UnhingedColors.textPrimary,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              Text(
                                '• ${widget.post.community} • ${_timeAgo(widget.post.createdAt)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: UnhingedColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Flair badge
                        FlairBadge(
                          flair: flair,
                          highlighted: widget.post.upvoteCount > 50,
                        ),
                        // Menu button
                        if (widget.onEdit != null || widget.onDelete != null)
                          GestureDetector(
                            onTap: _showPostMenu,
                            child: const Icon(
                              Icons.more_vert,
                              size: 18,
                              color: UnhingedColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Post content
                    Text(
                      _cleanContent(widget.post.content.isNotEmpty ? widget.post.content : 'No preview available'),
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: UnhingedColors.textPrimary,
                        height: 1.6,
                        letterSpacing: 0.2,
                      ),
                    ),
                    // Tags
                    if (widget.post.postTags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: widget.post.postTags.map((tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  UnhingedColors.primaryPurple.withOpacity(0.15),
                                  UnhingedColors.accentPink.withOpacity(0.08),
                                ],
                              ),
                              border: Border.all(
                                color: UnhingedColors.accentPink.withOpacity(0.25),
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                color: UnhingedColors.primaryPurple,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    // Vote bar and stats
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('posts')
                          .doc(widget.post.postId)
                          .collection('comments')
                          .snapshots(),
                      builder: (context, snapshot) {
                        int commentCount = 0;
                        if (snapshot.hasData) {
                          commentCount = snapshot.data!.docs.length;
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            VoteBar(
                              upvotes: widget.post.upvoteCount,
                              downvotes: widget.post.downvoteCount,
                              userHasUpvoted: widget.post.upvotes.contains(currentUserId),
                              userHasDownvoted: widget.post.downvotes.contains(currentUserId),
                              onUpvote: () => _handleVote(true),
                              onDownvote: () => _handleVote(false),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                // Comments count UI
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.comment_outlined,
                                      size: 14,
                                      color: UnhingedColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$commentCount',
                                      style: TextStyle(
                                        color: UnhingedColors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                RageMeter(
                                  engagement: widget.post.upvoteCount + widget.post.downvoteCount,
                                  comments: commentCount,
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
