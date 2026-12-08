/// App-wide constants
class AppConstants {
  // Collection names
  static const String usersCollection = 'users';
  static const String postsCollection = 'posts';
  static const String commentsCollection = 'comments';
  static const String chatsCollection = 'chats';
  static const String communitiesCollection = 'communities';

  // Levels
  static const int maxLevel = 20;
  static const int beginner = 1;
  static const int active = 5;
  static const int proDabater = 10;

  // Post types
  static const String typeOpinion = 'opinion';
  static const String typeRant = 'rant';
  static const String typeQuestion = 'question';

  // Comment roles
  static const String roleAdvisor = 'Advisor';
  static const String roleCritic = 'Critic';
  static const String roleSupporter = 'Supporter';
  static const String roleRanter = 'Ranter';

  // Personality tags (examples)
  static const List<String> personalityTags = [
    'Logical Thinker',
    'Calm Speaker',
    'Aggressive Debater',
    'Funny',
    'Insightful',
    'Empathetic',
    'Analytical',
    'Creative',
  ];

  // Communities (examples)
  static const List<String> communities = [
    'Maskify',
    'Tech',
    'Life',
    'Rants',
    'Debate',
    'Gaming',
    'Arts',
    'Music',
    'Sports',
  ];

  // Avatar placeholders (using numbers as example)
  static const List<String> avatarNames = [
    'avatar1.png',
    'avatar2.png',
    'avatar3.png',
    'avatar4.png',
    'avatar5.png',
    'avatar6.png',
    'avatar7.png',
    'avatar8.png',
  ];

  // Heat meter levels
  static const String heatCalm = 'Calm';
  static const String heatActive = 'Active';
  static const String heatHeated = 'Heated';
  static const String heatExplosive = 'Explosive';
}
