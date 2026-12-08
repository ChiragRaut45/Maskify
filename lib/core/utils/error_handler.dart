import 'package:flutter/material.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

class ErrorHandler {
  /// Show error message as a SnackBar
  static void showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: UnhingedColors.errorRed,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Show success message as a SnackBar
  static void showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: UnhingedColors.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Show info message as a SnackBar
  static void showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: UnhingedColors.primaryPurple,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Handle Firebase/network errors and return user-friendly message
  static String handleException(dynamic e) {
    if (e is Exception) {
      final message = e.toString();
      
      if (message.contains('network')) {
        return 'Network error. Please check your connection.';
      } else if (message.contains('auth')) {
        return 'Authentication failed. Please try again.';
      } else if (message.contains('permission')) {
        return 'You don\'t have permission to perform this action.';
      } else if (message.contains('not found')) {
        return 'Resource not found. It may have been deleted.';
      } else {
        return message.replaceAll('Exception: ', '');
      }
    }
    
    return e.toString();
  }

  /// Show error dialog
  static void showErrorDialog({
    required BuildContext context,
    required String title,
    required String message,
    String actionLabel = 'OK',
    VoidCallback? onAction,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: onAction ?? () => Navigator.pop(context),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
