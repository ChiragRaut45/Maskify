import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:maskify/core/constants/enums.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/models/comment_model.dart';
import 'avatar_selector_widget.dart';

extension DateTimeExtension on DateTime {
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

class CommentWidget extends StatefulWidget {
  final CommentModel comment;
  final int nestingLevel;
  final String postId;
  final String? postUserId; // for OP highlight
  final Function(String) onUpvote;
  final Function(String) onDownvote;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isExpanded;

  const CommentWidget({
    super.key,
    required this.comment,
    this.nestingLevel = 0,
    required this.postId,
    this.postUserId,
    required this.onUpvote,
    required this.onDownvote,
    this.onReply,
    this.onEdit,
    this.onDelete,
    this.isExpanded = true,
  });

  @override
  State<CommentWidget> createState() => _CommentWidgetState();
}

class _CommentWidgetState extends State<CommentWidget> {
  @override
  void initState() {
    super.initState();
  }

  bool get isOP => widget.postUserId == widget.comment.userId;

  String get roleDisplay => '${widget.comment.role.emoji} ${widget.comment.role.displayName.toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isAuthor = currentUserId == widget.comment.userId;

    final totalEngagement = widget.comment.upvoteCount + widget.comment.downvoteCount;
    final engagementRatio = totalEngagement == 0 ? 0.5 : widget.comment.upvoteCount / totalEngagement;

    return Padding(
      padding: EdgeInsets.only(left: 12.0 * widget.nestingLevel),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: UnhingedColors.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOP ? UnhingedColors.primaryPurple.withOpacity(0.3) : UnhingedColors.borderColor.withOpacity(0.4),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isOP ? UnhingedColors.primaryPurple.withOpacity(0.08) : Colors.black.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                // Avatar
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isOP ? UnhingedColors.primaryPurple : UnhingedColors.accentPink.withOpacity(0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isOP ? UnhingedColors.primaryPurple.withOpacity(0.3) : UnhingedColors.accentPink.withOpacity(0.2),
                        blurRadius: 4,
                      )
                    ],
                  ),
                  child: ClipOval(
                    child: MaskifyAvatarWidget(
                      avatarId: widget.comment.avatar,
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: widget.comment.username,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: UnhingedColors.textPrimary,
                                    ),
                                  ),
                                  if (isOP)
                                    const TextSpan(
                                      text: ' OP',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: UnhingedColors.primaryPurple,
                                        fontWeight: FontWeight.w600,
                                        backgroundColor: Color(0xFF2D1B69),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (isAuthor && widget.onDelete != null)
                            PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: const Row(
                                    children: [
                                      Icon(Icons.edit, size: 16, color: UnhingedColors.secondaryCyan),
                                      SizedBox(width: 8),
                                      Text('Edit', style: TextStyle(fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: const Row(
                                    children: [
                                      Icon(Icons.delete, size: 16, color: UnhingedColors.redToxic),
                                      SizedBox(width: 8),
                                      Text('Delete', style: TextStyle(fontWeight: FontWeight.w600, color: UnhingedColors.redToxic)),
                                    ],
                                  ),
                                ),
                              ],
                              onSelected: (value) {
                                if (value == 'edit') widget.onEdit?.call();
                                if (value == 'delete') widget.onDelete?.call();
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: UnhingedColors.bgMain.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(
                                  Icons.more_horiz,
                                  size: 18,
                                  color: UnhingedColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text(
                            roleDisplay,
                            style: TextStyle(
                              fontSize: 11,
                              color: UnhingedColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: UnhingedColors.textSecondary.withOpacity(0.5),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.comment.createdAt.timeAgo,
                            style: TextStyle(
                              fontSize: 11,
                              color: UnhingedColors.textSecondary.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            
            // Comment Content
            Text(
              widget.comment.content,
              style: const TextStyle(
                color: UnhingedColors.textPrimary,
                fontWeight: FontWeight.w400,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            
            // Engagement Meter
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 4,
                child: Stack(
                  children: [
                    Container(
                      color: UnhingedColors.bgMain.withOpacity(0.4),
                    ),
                    FractionallySizedBox(
                      widthFactor: engagementRatio,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              UnhingedColors.secondaryCyan,
                              UnhingedColors.accentPink,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            
            // Actions Row
            Row(
              children: [
                // Upvote Button
                GestureDetector(
                  onTap: () => widget.onUpvote(widget.comment.commentId),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: widget.comment.upvotes.contains(currentUserId)
                          ? UnhingedColors.secondaryCyan.withOpacity(0.15)
                          : UnhingedColors.bgMain.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: widget.comment.upvotes.contains(currentUserId)
                            ? UnhingedColors.secondaryCyan.withOpacity(0.4)
                            : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_upward,
                          size: 14,
                          color: widget.comment.upvotes.contains(currentUserId)
                              ? UnhingedColors.secondaryCyan
                              : UnhingedColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.comment.upvoteCount}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: widget.comment.upvotes.contains(currentUserId)
                                ? UnhingedColors.secondaryCyan
                                : UnhingedColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                
                // Downvote Button
                GestureDetector(
                  onTap: () => widget.onDownvote(widget.comment.commentId),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: widget.comment.downvotes.contains(currentUserId)
                          ? UnhingedColors.redToxic.withOpacity(0.15)
                          : UnhingedColors.bgMain.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: widget.comment.downvotes.contains(currentUserId)
                            ? UnhingedColors.redToxic.withOpacity(0.4)
                            : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_downward,
                          size: 14,
                          color: widget.comment.downvotes.contains(currentUserId)
                              ? UnhingedColors.redToxic
                              : UnhingedColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.comment.downvoteCount}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: widget.comment.downvotes.contains(currentUserId)
                                ? UnhingedColors.redToxic
                                : UnhingedColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                
                // Reply Button
                if (widget.onReply != null)
                  GestureDetector(
                    onTap: widget.onReply,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: UnhingedColors.primaryPurple.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: UnhingedColors.primaryPurple.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.reply,
                            size: 14,
                            color: UnhingedColors.primaryPurple,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Reply',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: UnhingedColors.primaryPurple,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Placeholder for replies expansion
class CommentRepliesExpansion extends StatelessWidget {
  final String postId;
  final String parentCommentId;

  const CommentRepliesExpansion({
    super.key,
    required this.postId,
    required this.parentCommentId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .where('parentId', isEqualTo: parentCommentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 40,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final replies = snapshot.data?.docs ?? [];
        if (replies.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          children: replies.map((doc) => CommentModel.fromFirestore(doc) as Widget).toList(),
        );
      },
    );
  }
}

