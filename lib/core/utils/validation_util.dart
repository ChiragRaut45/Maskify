/// Input validation utility
class ValidationUtil {
  /// Validate post content
  static String? validatePostContent(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please write something!';
    }
    if (value.trim().length < 3) {
      return 'Post must be at least 3 characters';
    }
    if (value.length > 2000) {
      return 'Post cannot exceed 2000 characters';
    }
    return null;
  }

  /// Validate comment content
  static String? validateCommentContent(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please add a comment!';
    }
    if (value.trim().isEmpty) {
      return 'Comment is too short';
    }
    if (value.length > 1000) {
      return 'Comment cannot exceed 1000 characters';
    }
    return null;
  }

  /// Validate username
  static String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username cannot be empty';
    }
    if (value.trim().length < 3) {
      return 'Username must be at least 3 characters';
    }
    if (value.length > 20) {
      return 'Username cannot exceed 20 characters';
    }
    return null;
  }

  /// Parse and validate tags
  static List<String> parseTags(String tagsString) {
    if (tagsString.trim().isEmpty) {
      return [];
    }
    return tagsString
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty && tag.startsWith('#'))
        .toList();
  }
}
