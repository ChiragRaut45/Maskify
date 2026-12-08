import 'package:flutter/material.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

class FlairBadge extends StatelessWidget {
  final PostFlair flair;
  final bool highlighted;

  const FlairBadge({
    super.key,
    required this.flair,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: flair.color.withValues(alpha: highlighted ? 0.2 : 0.1),
        border: Border.all(
          color: flair.color.withValues(alpha: highlighted ? 0.5 : 0.3),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            flair.emoji,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(width: 4),
          Text(
            flair.label,
            style: TextStyle(
              color: flair.color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}