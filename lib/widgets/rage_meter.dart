import 'package:flutter/material.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

class RageMeter extends StatelessWidget {
  final int engagement;
  final int comments;

  const RageMeter({
    super.key,
    required this.engagement,
    required this.comments,
  });

  int get _rageLevel {
    final total = engagement + comments;
    if (total >= 1000) return 5;
    if (total >= 500) return 4;
    if (total >= 200) return 3;
    if (total >= 50) return 2;
    if (total >= 10) return 1;
    return 0;
  }

  String get _rageEmoji {
    final level = _rageLevel;
    return '🔥' * level;
  }

  Color get _rageColor {
    final level = _rageLevel;
    if (level == 0) return UnhingedColors.grayNeutral;

    // Interpolate between accent pink and red based on rage level
    final accentColor = UnhingedColors.accentPink;
    final red = UnhingedColors.redToxic;

    final t = (level - 1) / 4.0; // Normalize to 0-1 range
    return Color.lerp(accentColor, red, t)!;
  }

  @override
  Widget build(BuildContext context) {
    if (_rageLevel == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _rageColor.withValues(alpha: 0.1),
        border: Border.all(
          color: _rageColor.withValues(alpha: 0.3),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        _rageEmoji,
        style: TextStyle(
          fontSize: 12,
          color: _rageColor,
        ),
      ),
    );
  }
}