import 'package:flutter/material.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

/// Reusable widget for community icons with safe emoji rendering and smart fallback.
/// Prevents question marks by validating emoji Unicode and falling back to name initial.
class CommunityIconWidget extends StatelessWidget {
  final String icon;
  final String name;
  final double size;
  final TextStyle? textStyle;

  const CommunityIconWidget({
    super.key,
    required this.icon,
    required this.name,
    this.size = 48.0,
    this.textStyle,
  });

  /// Check if string is valid emoji (common Unicode ranges)
  bool _isValidEmoji(String str) {
    if (str.isEmpty) return false;
    final emojiRegex = RegExp(
      r'^[\u{1F300}-\u{1F5FF}\u{1F600}-\u{1F64F}\u{1F680}-\u{1F6FF}\u{2600}-\u{26FF}\u{2700}-\u{27BF}\u{1F900}-\u{1F9FF}\u{1F1E0}-\u{1F1FF}]+$',
      unicode: true,
    );
    return emojiRegex.hasMatch(str);
  }

  @override
  Widget build(BuildContext context) {
    String displayIcon;
    TextStyle style;

    if (_isValidEmoji(icon)) {
      displayIcon = icon;
      style = (textStyle ?? const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))
          .copyWith(fontSize: size * 0.5);
    } else {
      // Fallback: First letter uppercase
      displayIcon = name.isNotEmpty ? name[0].toUpperCase() : '?';
      style = (textStyle ?? const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))
          .copyWith(fontSize: size * 0.6, fontWeight: FontWeight.w800);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [UnhingedColors.primaryPurple, UnhingedColors.accentPink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.25),
        boxShadow: [
          BoxShadow(
            color: UnhingedColors.primaryPurple.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          displayIcon,
          style: style,
        ),
      ),
    );
  }
}
