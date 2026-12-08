import 'package:flutter/material.dart';

class UnhingedColors {
  // Premium Dark Theme Colors - V2 Fixed
  static const Color bgMain = Color(0xFF0F172A);
  static const Color bgSurface = Color(0xFF1E293B);
  static const Color primaryPurple = Color(0xFF8B5CF6);
  static const Color secondaryCyan = Color(0xFF22D3EE);
  static const Color accentPink = Color(0xFFF472B6);
  static const Color successGreen = Color(0xFF34D399);
  static const Color errorRed = Color(0xFFF87171);
  static const Color greenUpvote = Color(0xFF34D399);
  static const Color redToxic = Color(0xFFF87171);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color borderColor = Color(0xFF334155);
  static const Color grayNeutral = Color(0xFF475569);

  static const MaterialColor purpleSwatch = MaterialColor(
    0xFF8B5CF6,
    <int, Color>{
      50: Color(0xFFF5F3FF),
      100: Color(0xFFEDE9FE),
      200: Color(0xFFDDD6FE),
      300: Color(0xFFC4B5FD),
      400: Color(0xFFA78BFA),
      500: Color(0xFF8B5CF6),
      600: Color(0xFF7C3AED),
      700: Color(0xFF6D28D9),
      800: Color(0xFF5B21B6),
      900: Color(0xFF581C87),
    },
  );
}

class UnhingedTheme {
  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: UnhingedColors.bgMain,
      primarySwatch: UnhingedColors.purpleSwatch,
      primaryColor: UnhingedColors.primaryPurple,
      cardColor: UnhingedColors.bgSurface,
      dividerColor: UnhingedColors.borderColor,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'system-ui',
          color: UnhingedColors.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 32,
          letterSpacing: -1.5,
        ),
        displayMedium: TextStyle(
          fontFamily: 'system-ui',
          color: UnhingedColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 28,
          letterSpacing: -1,
        ),
        headlineSmall: TextStyle(
          color: UnhingedColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        titleLarge: TextStyle(
          color: UnhingedColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
        titleMedium: TextStyle(
          color: UnhingedColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        bodyLarge: TextStyle(
          color: UnhingedColors.textPrimary,
          fontWeight: FontWeight.w500,
          fontSize: 16,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          color: UnhingedColors.textSecondary,
          fontWeight: FontWeight.w400,
          fontSize: 14,
        ),
        labelSmall: TextStyle(
          color: UnhingedColors.textSecondary,
          fontWeight: FontWeight.w600,
          fontSize: 12,
          letterSpacing: 1,
        ),
      ),
      colorScheme: const ColorScheme.dark(
        surface: Color(0xFF1E293B),
        onSurface: Color(0xFFF1F5F9),
        primary: Color(0xFF8B5CF6),
        secondary: Color(0xFF22D3EE),
        error: Color(0xFFF87171),
        surfaceVariant: Color(0xFF334155),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: UnhingedColors.primaryPurple,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: UnhingedColors.primaryPurple, width: 2),
          foregroundColor: UnhingedColors.primaryPurple,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: UnhingedColors.bgSurface,
        border: OutlineInputBorder(
          borderSide: BorderSide(color: UnhingedColors.borderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: UnhingedColors.borderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF8B5CF6), width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFF87171), width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.all(16),
        hintStyle: TextStyle(
          color: UnhingedColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

enum PostFlair {
  hotTake,
  controversial,
  unfiltered,
  toxic,
  cool,
  downvoted,
}

extension PostFlairExtension on PostFlair {
  String get label {
    switch (this) {
      case PostFlair.hotTake:
        return 'HOT';
      case PostFlair.controversial:
        return 'CONTROVERSIAL';
      case PostFlair.unfiltered:
        return 'UNFILTERED';
      case PostFlair.toxic:
        return 'TOXIC';
      case PostFlair.cool:
        return 'COOL';
      case PostFlair.downvoted:
        return 'DOWNVOTED';
    }
  }

  Color get color {
    switch (this) {
      case PostFlair.hotTake:
        return UnhingedColors.primaryPurple;
      case PostFlair.controversial:
        return UnhingedColors.secondaryCyan;
      case PostFlair.unfiltered:
        return UnhingedColors.errorRed;
      case PostFlair.toxic:
        return UnhingedColors.errorRed;
      case PostFlair.cool:
        return UnhingedColors.successGreen;
      case PostFlair.downvoted:
        return UnhingedColors.grayNeutral;
    }
  }

  String get emoji {
    switch (this) {
      case PostFlair.hotTake:
        return '🔥';
      case PostFlair.controversial:
        return '⚡';
      case PostFlair.unfiltered:
        return '🚫';
      case PostFlair.toxic:
        return '☠️';
      case PostFlair.cool:
        return '❄️';
      case PostFlair.downvoted:
        return '📉';
    }
  }
}
