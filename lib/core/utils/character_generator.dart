/// Character/Username generator with predefined combinations
class CharacterGenerator {
  // Adjectives with emoji
  static const List<String> adjectives = [
    'Silent',
    'Quiet',
    'Swift',
    'Bright',
    'Deep',
    'Wild',
    'Calm',
    'Sharp',
    'Clever',
    'Bold',
    'Cool',
    'Dark',
    'Wise',
    'Keen',
    'Sleek',
  ];

  // Nouns with emoji
  static const List<String> nouns = [
    'Thinker',
    'Observer',
    'Wanderer',
    'Dreamer',
    'Scholar',
    'Phoenix',
    'Falcon',
    'Tiger',
    'Wolf',
    'Eagle',
    'Sage',
    'Voyager',
    'Phantom',
    'Prophet',
    'Champion',
  ];

  /// Generate a random character username
  static String generateUsername() {
    final mutableAdjectives = List<String>.from(adjectives);
    final mutableNouns = List<String>.from(nouns);
    mutableAdjectives.shuffle();
    mutableNouns.shuffle();
    return '${mutableAdjectives.first}${mutableNouns.first}';
  }

  /// Generate multiple unique usernames
  static List<String> generateMultipleUsernames(int count) {
    final Set<String> usernames = {};
    while (usernames.length < count) {
      usernames.add(generateUsername());
    }
    return usernames.toList();
  }
}
