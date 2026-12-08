import 'package:flutter/material.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

class VoteBar extends StatefulWidget {
  final int upvotes;
  final int downvotes;
  final bool userHasUpvoted;
  final bool userHasDownvoted;
  final VoidCallback? onUpvote;
  final VoidCallback? onDownvote;

  const VoteBar({
    super.key,
    required this.upvotes,
    required this.downvotes,
    this.userHasUpvoted = false,
    this.userHasDownvoted = false,
    this.onUpvote,
    this.onDownvote,
  });

  @override
  State<VoteBar> createState() => _VoteBarState();
}

class _VoteBarState extends State<VoteBar> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.15,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleVote(bool isUpvote) {
    if (isUpvote) {
      widget.onUpvote?.call();
    } else {
      widget.onDownvote?.call();
    }
    _animationController.forward().then((_) => _animationController.reverse());
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.upvotes + widget.downvotes;
    final upvoteRatio = total > 0 ? widget.upvotes / total : 0.0;

    return Row(
      children: [
        // Upvote button
        GestureDetector(
          onTap: () => _handleVote(true),
          child: AnimatedBuilder(
            animation: _scaleAnimation,
            builder: (context, child) => Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: widget.userHasUpvoted
                      ? UnhingedColors.greenUpvote.withValues(alpha: 0.2)
                      : UnhingedColors.bgSurface,
                  border: Border.all(
                    color: widget.userHasUpvoted
                        ? UnhingedColors.greenUpvote
                        : UnhingedColors.borderColor,
                    width: widget.userHasUpvoted ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  Icons.arrow_upward,
                  size: 20,
                  color: widget.userHasUpvoted
                      ? UnhingedColors.greenUpvote
                      : UnhingedColors.textSecondary,
                ),
              ),
            ),
          ),
        ),

        // Vote visualization bar
        Expanded(
          child: Container(
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
            ),
            clipBehavior: Clip.hardEdge,
            child: Row(
              children: [
                // Upvote portion (green)
                Expanded(
                  flex: (upvoteRatio * 100).toInt(),
                  child: Container(
                    color: UnhingedColors.greenUpvote,
                  ),
                ),
                // Downvote portion (red)
                Expanded(
                  flex: ((1 - upvoteRatio) * 100).toInt(),
                  child: Container(
                    color: UnhingedColors.redToxic,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Downvote button
        GestureDetector(
          onTap: () => _handleVote(false),
          child: AnimatedBuilder(
            animation: _scaleAnimation,
            builder: (context, child) => Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: widget.userHasDownvoted
                      ? UnhingedColors.redToxic.withValues(alpha: 0.2)
                      : UnhingedColors.bgSurface,
                  border: Border.all(
                    color: widget.userHasDownvoted
                        ? UnhingedColors.redToxic
                        : UnhingedColors.borderColor,
                    width: widget.userHasDownvoted ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Icon(
                  Icons.arrow_downward,
                  size: 20,
                  color: widget.userHasDownvoted
                      ? UnhingedColors.redToxic
                      : UnhingedColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}