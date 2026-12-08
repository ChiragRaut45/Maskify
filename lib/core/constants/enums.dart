/// Enums for the Maskify app
library;

enum PostType {
  opinion,
  rant,
  question,
}

enum CommentRole {
  advisor, // 🧠 Advisor
  critic, // ⚖️ Critic
  supporter, // 🤝 Supporter
  ranter, // 😤 Ranter
}

enum HeatLevel {
  calm, // 🔹 Calm
  active, // 🔸 Active
  heated, // 🔥 Heated
  explosive, // 🔥🔥 Explosive
}

/// Extensions for PostType
extension PostTypeExtension on PostType {
  String get displayName {
    switch (this) {
      case PostType.opinion:
        return 'Opinion';
      case PostType.rant:
        return 'Rant';
      case PostType.question:
        return 'Question';
    }
  }

  String get emoji {
    switch (this) {
      case PostType.opinion:
        return '💭';
      case PostType.rant:
        return '😤';
      case PostType.question:
        return '❓';
    }
  }
}

/// Extensions for CommentRole
extension CommentRoleExtension on CommentRole {
  String get displayName {
    switch (this) {
      case CommentRole.advisor:
        return 'Advisor';
      case CommentRole.critic:
        return 'Critic';
      case CommentRole.supporter:
        return 'Supporter';
      case CommentRole.ranter:
        return 'Ranter';
    }
  }

  String get emoji {
    switch (this) {
      case CommentRole.advisor:
        return '🧠';
      case CommentRole.critic:
        return '⚖️';
      case CommentRole.supporter:
        return '🤝';
      case CommentRole.ranter:
        return '😤';
    }
  }
}

/// Extensions for HeatLevel
extension HeatLevelExtension on HeatLevel {
  String get displayName {
    switch (this) {
      case HeatLevel.calm:
        return 'Calm';
      case HeatLevel.active:
        return 'Active';
      case HeatLevel.heated:
        return 'Heated';
      case HeatLevel.explosive:
        return 'Explosive';
    }
  }

  String get emoji {
    switch (this) {
      case HeatLevel.calm:
        return '🔹';
      case HeatLevel.active:
        return '🔸';
      case HeatLevel.heated:
        return '🔥';
      case HeatLevel.explosive:
        return '🔥🔥';
    }
  }
}
