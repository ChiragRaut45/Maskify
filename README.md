# Maskify

Maskify is a Flutter social app where people can speak behind a character instead
of using their real identity. Users can create a character, join communities,
publish opinions or rants, discuss posts, vote, and send private encrypted
messages.

The app uses **Firebase Authentication** for login and **Cloud Firestore** for
profiles, posts, comments, communities, chats, and notifications.

## What the app can do

- Sign in with Google.
- Sign up and sign in with email and password.
- Verify email addresses before using an email/password account.
- Create an anonymous character with a generated username and avatar.
- Browse a home feed of recent posts.
- Create posts as an opinion, rant, or question.
- Add hashtags and choose a community for a post.
- Upvote, downvote, like, edit, and delete posts.
- Read and write comments and nested replies.
- Give comments a role such as Advisor, Critic, Supporter, or Ranter.
- Discover, search, create, join, leave, and delete communities.
- Request access to private communities.
- Approve or reject private-community join requests.
- View notifications for community activity.
- Open user profiles and edit profile information.
- Start one-to-one chats.
- Encrypt direct messages on the device before saving them to Firestore.
- Show unread chat counts in the bottom navigation.

## Important note about the current state

This README describes the code that is currently in the repository. Some parts
are still unfinished:

- The debate and standalone comments routes currently return an empty
  `Container`; their screens have not been implemented.
- `StorageService` is only a placeholder. The Firebase Storage dependency is
  present, but image upload logic is not implemented there yet.
- The test suite currently contains only a small widget smoke test. It does not
  test Firebase flows, encryption, or the real screens.
- Android release signing still uses the debug signing configuration.
- The default Android application ID is still `com.example.maskify`.
- `firebase_options.dart` contains project configuration for the current
  Firebase project. Use a separate Firebase project and review configuration
  before a production release.

## Technology stack

| Area | Technology |
| --- | --- |
| UI | Flutter and Dart |
| Minimum Dart SDK | `3.10.7` or newer within the declared SDK range |
| Authentication | Firebase Auth, Google Sign-In |
| Database | Cloud Firestore |
| File storage dependency | Firebase Storage (service implementation pending) |
| State and UI helpers | Provider, Flutter Material 3 |
| Images and SVGs | `cached_network_image`, `flutter_svg` |
| Chat encryption | `cryptography`, `flutter_secure_storage` |
| IDs and dates | `uuid`, `intl` |
| Static checks | `flutter_lints` |

Dependency versions are declared in [`pubspec.yaml`](pubspec.yaml).

## Requirements

Install the following before running the project:

1. Flutter SDK with Dart SDK `3.10.7` or a compatible newer Dart SDK.
2. Android Studio and an Android emulator, or a physical Android device.
3. Xcode for iOS/macOS development on macOS.
4. Chrome for web development, if web support is needed.
5. A Firebase project configured for the platforms you want to run.

The repository already includes generated Firebase configuration files for the
current project, including [`lib/firebase_options.dart`](lib/firebase_options.dart)
and the Android Google services file. Do not copy those files into another
project without replacing their values.

## Run the app

From the project directory:

```powershell
flutter pub get
flutter devices
flutter run
```

To run on a particular device:

```powershell
flutter run -d <device-id>
```

To run in Chrome:

```powershell
flutter run -d chrome
```

To build common targets:

```powershell
flutter build apk
flutter build web
```

The repository also contains [`run_tests.ps1`](run_tests.ps1). Despite its
extension, its current contents use Bash syntax, so it may need to be run from
a Bash-compatible shell or converted to PowerShell before using it on Windows.
It cleans the project, gets packages, and analyzes `lib/main.dart`.

## How startup works

The application starts in [`lib/main.dart`](lib/main.dart):

1. Flutter is initialized.
2. Firebase is initialized using `DefaultFirebaseOptions`.
3. `MaskifyApp` is created.
4. The dark `UnhingedTheme` is applied.
5. `AuthCheckScreen` becomes the first screen.
6. Named routes from [`lib/routes/app_routes.dart`](lib/routes/app_routes.dart)
   are registered.

`AuthCheckScreen` checks the current Firebase user:

- No user: go to the login screen.
- Unverified email/password user: sign out and go to login.
- Authenticated user with a Firestore profile: go to home.
- Authenticated user without a profile: go through onboarding.

## Main user flows

### Login and character onboarding

The login screen supports Google and email/password authentication. After a
successful login, a user chooses an avatar and username. The profile is saved
under `users/{uid}`.

The app can also create an anonymous Firebase account. It generates names such
as `SilentThinker` or `WildPhoenix` using
[`character_generator.dart`](lib/core/utils/character_generator.dart). The
avatar selector contains custom-drawn character styles such as Ghost, Ninja,
Hacker, Raven, Glitch, Plague, Venom, Oni, Mirror, Jester, Anon, and Cipher.

### Home and navigation

[`BottomNavWrapper`](lib/widgets/bottom_nav_wrapper.dart) keeps four main tabs
in an `IndexedStack`:

1. **Home** - the post feed and community selection.
2. **Explore** - search and discover communities.
3. **Messages** - direct-chat list with an unread badge.
4. **Profile** - the current user's profile.

The center floating action button opens post creation. When pressed from Home,
it passes the selected community into the post form.

### Posts, votes, comments, and replies

The post form collects:

- Post type: Opinion, Rant, or Question.
- Community.
- Main text.
- Comma-separated hashtags beginning with `#`.

Posts are streamed from Firestore, newest first, with a current limit of 50
posts. A post detail view provides live updates, voting, comments, replies,
editing, and deletion. The post owner can manage their own post.

Validation rules currently include:

- Posts: 3 to 2,000 characters.
- Comments: up to 1,000 characters.
- Usernames: 3 to 20 characters.
- Tags: only non-empty comma-separated values beginning with `#` are kept.

### Communities

Communities have a name, description, icon, owner, admins, members, privacy
setting, member count, post count, and pending join requests.

- Public communities can be joined immediately.
- Private communities create a join request.
- Owners and admins can approve or reject requests.
- Members can leave communities.
- Owners/admins can delete communities.

Explore supports searching by community name or description.

### Direct messages

Chats are one-to-one. Their ID is deterministic:

```text
direct_{sorted-user-id-1}_{sorted-user-id-2}
```

Before sending a message, the app:

1. Creates or loads the sender's X25519 key pair.
2. Publishes the sender's public key and key ID in the user's profile.
3. Loads the recipient's public key.
4. Derives a shared secret with X25519.
5. Derives a chat-specific AES key with HKDF.
6. Encrypts the text with AES-GCM.
7. Stores ciphertext, nonce, MAC, and key metadata in Firestore.

The recipient decrypts the message locally. Private keys are kept in
`flutter_secure_storage`. The app also contains encrypted key backup and
recovery using a passphrase, PBKDF2, and AES-GCM.

## Project structure

```text
lib/
├── main.dart                         App entry point
├── firebase_options.dart             Firebase platform configuration
├── routes/
│   └── app_routes.dart               Named route definitions
├── core/
│   ├── constants/                    App constants and enums
│   ├── services/                     Firebase, auth, storage, and encryption
│   ├── theme/                        Colors, theme, and button gradients
│   └── utils/                        Validation, errors, sample data, usernames
├── models/                           Firestore data models
├── features/
│   ├── auth/screens/                  Login, splash, and auth checks
│   ├── home/screens/                  Home feed
│   ├── post/screens/                  Create and view posts
│   ├── community/screens/             Community list, details, and creation
│   ├── explore/screens/               Community discovery and search
│   ├── chat/screens/                  Chat list and chat details
│   ├── notifications/screens/         Notification list
│   └── profile/screens/               Profile view and editing
└── widgets/                           Reusable UI components
```

Generated folders such as `build/` and platform-specific Flutter boilerplate
are not part of the application logic and should normally not be edited.

## Important classes and services

| File | Responsibility |
| --- | --- |
| [`main.dart`](lib/main.dart) | Starts Flutter, Firebase, theme, and routing |
| [`AuthService`](lib/core/services/auth_service.dart) | Google, email, anonymous auth, profile lookup, sign-out |
| [`FirestoreService`](lib/core/services/firestore_service.dart) | All Firestore reads, writes, streams, votes, communities, chats, and notifications |
| [`ChatEncryptionService`](lib/core/services/chat_encryption_service.dart) | Local keys, X25519, HKDF, AES-GCM, backup, and recovery |
| [`UnhingedTheme`](lib/core/theme/unhinged_colors.dart) | Dark Material 3 theme and app colors |
| [`ValidationUtil`](lib/core/utils/validation_util.dart) | Post, comment, username, and tag validation |
| [`BottomNavWrapper`](lib/widgets/bottom_nav_wrapper.dart) | Main tab navigation and new-post button |

## Named routes

| Route | Screen or purpose |
| --- | --- |
| `/` | Splash route definition |
| `/login` | Login and onboarding |
| `/home` | Main tab wrapper |
| `/profile` | User profile; accepts `userId` |
| `/profile-edit` | Edit profile; accepts `UserModel` |
| `/create-post` | New post; accepts an optional community |
| `/post-detail` | Post details; accepts `postId` |
| `/chat-detail` | Direct chat; accepts `chatId`, `otherId`, and optional name |
| `/communities` | Community list |
| `/community-detail` | Community details; accepts `communityId` |
| `/create-community` | New community |
| `/notifications` | Notifications |
| `/debate` | Placeholder route |
| `/comments` | Placeholder route |

## Firestore data layout

The app uses these collections:

```text
users/{userId}
├── profile fields: username, avatar, bio, level, tags, createdAt
├── private auth metadata: _googleEmail, _googleId
├── chat metadata: _chatPublicKey, _chatCurrentKeyId, _chatKeyUpdatedAt
└── chat_key_backups/main

posts/{postId}
├── userId, username, avatar, content, type, postTags, community
├── upvotes, downvotes, createdAt, updatedAt
├── likes/{userId}
└── comments/{commentId}/replies/{replyId}

communities/{communityId}
└── name, description, icon, creatorId, isPrivate, admins, members,
    pendingRequests, memberCount, postCount, createdAt

chats/{chatId}
└── participants, lastMessage, lastSenderId, lastMessageTime, unreadCount
    └── messages/{messageId}

notifications/{notificationId}
└── recipientId, senderId, type, title, message, data, isRead, createdAt
```

The Firestore rules are in [`firestore.rules`](firestore.rules), and the
notification query index is in [`firestore.indexes.json`](firestore.indexes.json).
Deploy them with the Firebase CLI when setting up a Firebase project:

```powershell
firebase deploy --only firestore
```

Review the rules carefully before production use. They require authentication
for most reads and writes, restrict user documents to their owners, and limit
chat access to participants.

## Visual design

The app uses a dark, colorful theme called `UnhingedTheme`:

- Background: dark navy.
- Surface cards: slate blue.
- Primary: purple.
- Secondary: cyan.
- Accent: pink.
- Positive actions/upvotes: green.
- Errors/downvotes: red.

Reusable visual pieces include gradient buttons, avatar painters, post cards,
vote bars, comment widgets, flair badges, rage meters, and community icons.

## Testing and quality checks

Run the analyzer and tests with:

```powershell
flutter analyze
flutter test
```

The current test file, [`test/widget_test.dart`](test/widget_test.dart), only
checks that a small `MaterialApp` can render the text `Maskify Test`. Full
Firebase-dependent tests will need Firebase emulator setup or mocked services.

## Common development tasks

### Add a new screen

1. Create the screen under the appropriate `lib/features/<feature>/screens/`
   folder.
2. Add a route in [`app_routes.dart`](lib/routes/app_routes.dart), unless the
   screen is only a tab child.
3. Reuse the theme colors and shared widgets.
4. Add a focused widget or service test.

### Add a Firestore feature

1. Add or update a model in `lib/models/`.
2. Add reads and writes to `FirestoreService`.
3. Add the matching Firestore rules.
4. Add any required index to `firestore.indexes.json`.
5. Connect the service to the relevant screen.
6. Test both loading and error states.

### Change app branding

Update the icon source and launcher configuration in [`pubspec.yaml`](pubspec.yaml),
then regenerate platform icons with:

```powershell
dart run flutter_launcher_icons
```

## Files outside `lib/`

- [`pubspec.yaml`](pubspec.yaml): package metadata, dependencies, assets, and icon configuration.
- [`analysis_options.yaml`](analysis_options.yaml): Dart and Flutter lint configuration.
- [`firebase.json`](firebase.json): Firebase rules and indexes locations.
- [`firestore.rules`](firestore.rules): Firestore authorization rules.
- [`firestore.indexes.json`](firestore.indexes.json): Firestore composite indexes.
- `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`: Flutter platform runners.
- `assets/icons/`: application icon assets.
- `assets/images/` and `assets/avatars/`: reserved asset folders currently containing placeholders.

## Production checklist

Before publishing the app:

- Replace development Firebase configuration with production configuration.
- Confirm Google Sign-In is configured for every target platform.
- Change the Android application ID and iOS bundle identifier.
- Configure real Android/iOS release signing.
- Review Firestore rules and test them with the Firebase emulator.
- Add automated tests for auth, posts, communities, chat, and encryption.
- Decide how encrypted key recovery should work if a user loses local storage.
- Implement or remove the unused Firebase Storage integration.
- Implement the debate and standalone comments screens or remove their routes.
- Review privacy, moderation, abuse reporting, and account deletion requirements.

## License

No license file is currently included in the repository. Add a license before
distributing the project publicly.
