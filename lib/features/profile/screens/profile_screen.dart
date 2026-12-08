import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/models/user_model.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/widgets/avatar_widget.dart';
import 'package:maskify/routes/app_routes.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;

  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService.instance;
  final FirestoreService _firestoreService = FirestoreService.instance;
  String? _currentUserId;
  String? _profileUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _profileUserId = widget.userId ?? _currentUserId;
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final isOwnProfile = _profileUserId != null && _profileUserId == _currentUserId;

    return Scaffold(
      backgroundColor: UnhingedColors.bgMain,
      appBar: AppBar(
        backgroundColor: UnhingedColors.bgSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        title: Text(
          isOwnProfile ? 'My Profile' : 'Profile',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      // floatingActionButton removed - edit available in tab or other UI
      // TODO: Add edit button in profile header or nav
      body: _profileUserId == null
          ? const Center(
              child: CircularProgressIndicator(
                color: UnhingedColors.primaryPurple,
              ),
            )
          : StreamBuilder<UserModel?>(
              stream: _firestoreService.getUserStream(_profileUserId!),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: UnhingedColors.primaryPurple,
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data == null) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text("User not found"),
                      ],
                    ),
                  );
                }

                final user = snapshot.data!;

                return isMobile
                    ? _buildMobileLayout(user, isOwnProfile: isOwnProfile)
                    : _buildDesktopLayout(user, isOwnProfile: isOwnProfile);
              },
            ),
    );
  }

  Widget _buildMobileLayout(UserModel user, {required bool isOwnProfile}) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildProfileOverview(user, isMobile: true, isOwnProfile: isOwnProfile),
          _buildMyPostsSection(user.userId, isMobile: true),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout(UserModel user, {required bool isOwnProfile}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: _buildProfileOverview(user, isOwnProfile: isOwnProfile),
          ),
          const SizedBox(width: 20),
          Expanded(flex: 6, child: _buildMyPostsSection(user.userId)),
        ],
      ),
    );
  }

  Widget _buildProfileOverview(
    UserModel user, {
    bool isMobile = false,
    required bool isOwnProfile,
  }) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 144,
          height: 144,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [UnhingedColors.primaryPurple, UnhingedColors.accentPink],
            ),
            boxShadow: [
              BoxShadow(
                color: UnhingedColors.primaryPurple.withValues(alpha: 0.32),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: UnhingedColors.bgMain,
                border: Border.all(
                  color: UnhingedColors.borderColor.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: ClipOval(
                clipBehavior: Clip.antiAlias,
                child: AvatarWidget(
                  params: AvatarWidgetParams(
                    userId: user.userId,
                    username: user.username,
                    avatar: user.avatar,
                    size: 128,
                    showUsername: false,
                    onTap: isOwnProfile ? () => _navigateToEdit(context) : null,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [UnhingedColors.primaryPurple, UnhingedColors.accentPink],
          ).createShader(bounds),
          child: Text(
            user.username,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: UnhingedColors.bgMain.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: UnhingedColors.borderColor.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_today,
                size: 14,
                color: UnhingedColors.accentPink.withValues(alpha: 0.95),
              ),
              const SizedBox(width: 6),
              Text(
                "Joined ${_getMonthName(user.createdAt.month)} ${user.createdAt.year}",
                style: const TextStyle(
                  color: UnhingedColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: UnhingedColors.textSecondary.withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              StreamBuilder<int>(
                stream: _firestoreService.getUserPostCountStream(user.userId),
                builder: (context, countSnapshot) {
                  final count = countSnapshot.data ?? 0;
                  return Text(
                    "$count posts",
                    style: const TextStyle(
                      color: UnhingedColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (isOwnProfile)
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _showLogoutConfirmation,
              style: ElevatedButton.styleFrom(
                backgroundColor: UnhingedColors.primaryPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text(
                'Sign Out',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => _startSecureChat(user),
              style: ElevatedButton.styleFrom(
                backgroundColor: UnhingedColors.primaryPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.lock, size: 18),
              label: const Text(
                'Message Securely',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ),
      ],
    );

    final card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            UnhingedColors.bgSurface,
            UnhingedColors.bgSurface.withValues(alpha: 0.86),
          ],
        ),
        border: Border.all(
          color: UnhingedColors.borderColor.withValues(alpha: 0.35),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: content,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            UnhingedColors.bgMain,
            UnhingedColors.bgSurface.withValues(alpha: 0.62),
            UnhingedColors.bgMain,
          ],
        ),
      ),
      padding: EdgeInsets.fromLTRB(24, isMobile ? 20 : 8, 24, 12),
      child: isMobile
          ? card
          : Align(alignment: Alignment.topCenter, child: card),
    );
  }

  Widget _buildMyPostsSection(String userId, {bool isMobile = false}) {
    return Container(
      margin: EdgeInsets.fromLTRB(24, isMobile ? 0 : 8, 24, 24),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
          colors: [
            UnhingedColors.bgSurface,
            UnhingedColors.bgSurface.withValues(alpha: 0.8),
            UnhingedColors.bgMain,
          ],
        ),
        border: Border.all(
          color: UnhingedColors.borderColor.withValues(alpha: 0.35),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      UnhingedColors.primaryPurple,
                      UnhingedColors.accentPink,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.article, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                "My Posts",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: UnhingedColors.textPrimary,
                  letterSpacing: 0.4,
                ),
              ),
              const Spacer(),
              StreamBuilder<int>(
                stream: _firestoreService.getUserPostCountStream(userId),
                builder: (context, countSnapshot) {
                  final count = countSnapshot.data ?? 0;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          UnhingedColors.accentPink.withValues(alpha: 0.3),
                          UnhingedColors.primaryPurple.withValues(alpha: 0.2),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "$count",
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: UnhingedColors.accentPink,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: UnhingedColors.bgMain.withValues(alpha: 0.52),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: UnhingedColors.borderColor.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: const Text(
              "Recent posts are hidden for now.",
              style: TextStyle(
                color: UnhingedColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  void _navigateToEdit(BuildContext context) {
    if (_currentUserId == null) {
      return;
    }

    final userStream = _firestoreService.getUserStream(_currentUserId!);
    userStream.first.then((user) {
      if (user != null && mounted) {
        // ignore: use_build_context_synchronously
        Navigator.pushNamed(context, AppRoutes.profileEdit, arguments: user);
      }
    });
  }

  Future<void> _startSecureChat(UserModel targetUser) async {
    if (_currentUserId == null || targetUser.userId == _currentUserId) {
      return;
    }

    try {
      final chatId = await _firestoreService.getOrCreateDirectChat(targetUser.userId);
      if (!mounted) return;
      Navigator.of(context).pushNamed(
        AppRoutes.chatDetail,
        arguments: {
          'chatId': chatId,
          'otherId': targetUser.userId,
          'otherName': targetUser.username,
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to open secure chat: $e')),
      );
    }
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: UnhingedColors.bgSurface,
        title: const Text(
          "Sign Out",
          style: TextStyle(color: UnhingedColors.textPrimary),
        ),
        content: const Text(
          "Your session will end. You can sign back in anytime.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Stay"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: UnhingedColors.primaryPurple,
            ),
            onPressed: () async {
              Navigator.pop(context);
              await _authService.signOut();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            child: const Text(
              "Sign Out",
              style: TextStyle(color: UnhingedColors.bgMain),
            ),
          ),
        ],
      ),
    );
  }
}
