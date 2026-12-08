import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/core/theme/button_gradients.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/features/home/screens/home_screen.dart';
import 'package:maskify/features/explore/screens/explore_screen.dart';
import 'package:maskify/features/chat/screens/chat_list_screen.dart';
import 'package:maskify/features/profile/screens/profile_screen.dart';
import 'package:maskify/routes/app_routes.dart';

class BottomNavWrapper extends StatefulWidget {
  const BottomNavWrapper({super.key});

  @override
  State<BottomNavWrapper> createState() => _BottomNavWrapperState();
}

class _BottomNavWrapperState extends State<BottomNavWrapper> {
  int _currentIndex = 0;
  late final GlobalKey<State> _homeScreenKey;
  
  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _homeScreenKey = GlobalKey<State>();
    _tabs = [
      HomeScreen(key: _homeScreenKey),
      const ExploreScreen(),
      const ChatListScreen(),
      const ProfileScreen(),
    ];
  }

  void _onFabPressed(BuildContext context) {
    String community = 'Maskify';
    // If on HomeScreen tab, get the selected community from its state
    if (_currentIndex == 0) {
      final homeState = _homeScreenKey.currentState;
      if (homeState != null) {
        community = (homeState as dynamic).getSelectedCommunity();
      }
    }
    Navigator.of(context).pushNamed(AppRoutes.createPost, arguments: {'community': community});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: ButtonGradients.primaryGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: UnhingedColors.primaryPurple.withOpacity(0.5),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.transparent,
          elevation: 0,
          heroTag: "new_post",
          onPressed: () => _onFabPressed(context),
          child: const Icon(Icons.add, color: Colors.white, size: 32),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: UnhingedColors.bgSurface,
        shape: const CircularNotchedRectangle(),
        notchMargin: 12,
        height: 80,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavIconButton(
              context,
              0,
              Icons.home,
              _currentIndex == 0,
            ),
            _buildNavIconButton(
              context,
              1,
              Icons.explore,
              _currentIndex == 1,
            ),
            const SizedBox(width: 48),
            _buildChatNavIconButton(context),
            _buildNavIconButton(
              context,
              3,
              Icons.person,
              _currentIndex == 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatNavIconButton(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    final iconButton = _buildNavIconButton(
      context,
      2,
      Icons.chat_bubble,
      _currentIndex == 2,
    );

    if (userId == null) {
      return iconButton;
    }

    return StreamBuilder<int>(
      stream: FirestoreService.instance.getUnreadChatCount(userId),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;
        if (unreadCount <= 0) {
          return iconButton;
        }

        final badgeText = unreadCount > 99 ? '99+' : unreadCount.toString();

        return Stack(
          clipBehavior: Clip.none,
          children: [
            iconButton,
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: UnhingedColors.errorRed,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: UnhingedColors.bgSurface, width: 1),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNavIconButton(
    BuildContext context,
    int index,
    IconData icon,
    bool isActive,
  ) {
    if (isActive && index == 0) {
      // Special gradient for home active like original
      return Container(
        decoration: BoxDecoration(
          gradient: ButtonGradients.primaryGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: UnhingedColors.primaryPurple.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          icon: Icon(icon, color: Colors.white, size: 36),
          onPressed: () => setState(() => _currentIndex = index),
          tooltip: _getTabName(index),
        ),
      );
    }
    return IconButton(
      icon: Icon(
        icon,
        color: isActive ? UnhingedColors.primaryPurple : UnhingedColors.textSecondary,
        size: isActive ? 32 : 28,
      ),
      onPressed: () => setState(() => _currentIndex = index),
      tooltip: _getTabName(index),
    );
  }

  String _getTabName(int index) {
    const names = ['Home', 'Explore', 'Messages', 'Profile'];
    return index < names.length ? names[index] : '';
  }
}
