import 'package:flutter/material.dart';
import 'package:maskify/features/auth/screens/splash_screen.dart';
import 'package:maskify/widgets/bottom_nav_wrapper.dart';
import 'package:maskify/features/auth/screens/login_screen.dart';
import 'package:maskify/features/post/screens/create_post_screen.dart';
import 'package:maskify/features/post/screens/post_detail_screen.dart';
import 'package:maskify/features/profile/screens/profile_screen.dart';
import 'package:maskify/features/profile/screens/profile_edit_screen.dart';
import 'package:maskify/features/community/screens/communities_screen.dart';
import 'package:maskify/features/community/screens/community_detail_screen.dart';
import 'package:maskify/features/community/screens/create_community_screen.dart';
import 'package:maskify/features/notifications/screens/notifications_screen.dart';
import 'package:maskify/features/chat/screens/chat_detail_screen.dart';
import 'package:maskify/models/user_model.dart';

class AppRoutes {
  // Auth Routes
  static const String splash = '/';
  static const String login = '/login';
  static const String createCharacter = '/create-character';
  static const String selectCommunities = '/select-communities';

  // Main Routes
  static const String home = '/home';
  static const String profile = '/profile';
  static const String profileEdit = '/profile-edit';

  // Post Routes
  static const String createPost = '/create-post';
  static const String postDetail = '/post-detail';
  static const String debate = '/debate';

  // Comment Routes
  static const String comments = '/comments';

  // Chat Routes
  static const String chatList = '/chat-list';
  static const String chatDetail = '/chat-detail';

  // Community Routes
  static const String communities = '/communities';
  static const String communityDetail = '/community-detail';
  static const String createCommunity = '/create-community';
  static const String explore = '/explore';
  static const String notifications = '/notifications';

  // Map of routes (to be implemented with actual screens)
  static Map<String, WidgetBuilder> routes = {
    login: (_) => const LoginScreen(),
    createCharacter: (_) => const SplashScreen(),
    selectCommunities: (_) => const CommunitiesScreen(),
    home: (_) => const BottomNavWrapper(),
    profile: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final userId = args?['userId'] as String?;
      return ProfileScreen(userId: userId);
    },
    profileEdit: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as UserModel?;
      if (args == null) {
        return const ProfileScreen();
      }
      return ProfileEditScreen(userModel: args);
    },
    createPost: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final community = args?['community'] as String?;
      return CreatePostScreen(initialCommunity: community);
    },
    postDetail: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final postId = args?['postId'] as String? ?? '';
      return PostDetailScreen(postId: postId);
    },
    debate: (_) => Container(), // TODO: DebateScreen (optional feature)
    comments: (_) => Container(), // TODO: CommentsScreen (optional feature)
    // chatList: (_) => const ChatListScreen(), // Now handled by tabs
    chatDetail: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final chatId = args?['chatId'] as String? ?? '';
      final otherId = args?['otherId'] as String? ?? 'Chat';
      final otherName = args?['otherName'] as String?;
      return ChatDetailScreen(chatId: chatId, otherId: otherId, otherName: otherName);
    },
    communities: (_) => const CommunitiesScreen(),
    createCommunity: (_) => const CreateCommunityScreen(),
    // explore: (_) => const ExploreScreen(), // Now handled by tabs
    communityDetail: (context) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      final communityId = args?['communityId'] as String? ?? '';
      return CommunityDetailScreen(communityId: communityId);
    },
    notifications: (_) => const NotificationsScreen(),
  };
}