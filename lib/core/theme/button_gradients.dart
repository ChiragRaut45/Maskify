// New file for button gradients
import 'package:flutter/material.dart';
import 'unhinged_colors.dart';

class ButtonGradients {
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [UnhingedColors.primaryPurple, UnhingedColors.accentPink],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [UnhingedColors.successGreen, Color(0xFF059669)],
  );

  static const LinearGradient errorGradient = LinearGradient(
    colors: [UnhingedColors.errorRed, Color(0xFFDC2626)],
  );
}
