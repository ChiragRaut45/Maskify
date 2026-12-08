import 'package:maskify/models/user_model.dart';

/// Sample data for seeding the Firestore database
class SampleData {
  /// Create sample user with the requested structure:
  /// - username: "SilentThinker"
  /// - avatar: "avatar1.png"
  /// - level: 1
  /// - tags: []
  /// - createdAt: timestamp
  static UserModel getSampleUser({String? userId}) {
    return UserModel(
      userId: userId ?? 'user_001',
      username: 'SilentThinker',
      avatar: 'avatar1.png',
      level: 1,
      tags: [],
      createdAt: DateTime.now(),
    );
  }

  /// Get a list of sample users for testing
  static List<UserModel> getSampleUsers() {
    return [
      UserModel(
        userId: 'user_001',
        username: 'SilentThinker',
        avatar: 'avatar1.png',
        level: 1,
        tags: [],
        createdAt: DateTime.now(),
      ),
      UserModel(
        userId: 'user_002',
        username: 'QuietObserver',
        avatar: 'avatar2.png',
        level: 2,
        tags: ['tech', 'design'],
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      UserModel(
        userId: 'user_003',
        username: 'MaskedVoice',
        avatar: 'avatar3.png',
        level: 3,
        tags: ['tech', 'gaming', 'discussion'],
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
    ];
  }
}
