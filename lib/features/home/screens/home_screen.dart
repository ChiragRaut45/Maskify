import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/models/post_model.dart';
import 'package:maskify/models/community_model.dart';
import 'package:maskify/widgets/post_card_widget.dart';
import 'package:maskify/routes/app_routes.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/core/theme/button_gradients.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late FirestoreService _firestoreService;
  late AuthService _authService;
  String _selectedCommunity = 'Maskify';
  List<CommunityModel> _accessibleCommunities = [];
  bool _isLoadingData = true;

  @override
  void initState() {
    super.initState();
    _firestoreService = FirestoreService.instance;
    _authService = AuthService.instance;
    _loadData();
  }

  String getSelectedCommunity() => _selectedCommunity;

  Future<void> _loadData() async {
    final communities = await _firestoreService.getAccessibleCommunities();
    if (!mounted) return;
    setState(() {
      _accessibleCommunities = communities;
      _isLoadingData = false;
    });
  }

  List<PostModel> _buildFeaturedPosts(List<PostModel> posts) {
    final featured = List<PostModel>.from(posts)
      ..sort((a, b) {
        final aScore = a.upvotes.length - a.downvotes.length;
        final bScore = b.upvotes.length - b.downvotes.length;
        return bScore.compareTo(aScore);
      });
    return featured.take(3).toList();
  }

  Widget _buildFeaturedSection(List<PostModel> featuredPosts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            'Featured posts',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(
          height: 120,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: featuredPosts.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final post = featuredPosts[index];
              return GestureDetector(
                onTap: () {
                  Navigator.of(context).pushNamed(
                    AppRoutes.postDetail,
                    arguments: {'postId': post.postId},
                  );
                },
                child: Container(
                  width: 180,

                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: UnhingedColors.bgSurface.withValues(alpha: 0.98),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: UnhingedColors.borderColor,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: UnhingedColors.bgMain.withValues(alpha: 0.20),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.community,
                        style: const TextStyle(
                          fontSize: 12,
                          color: UnhingedColors.primaryPurple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Text(
                          post.content,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: UnhingedColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.thumb_up,
                            size: 14,
                            color: UnhingedColors.greenUpvote,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${post.upvotes.length}',
                            style: const TextStyle(
                              color: UnhingedColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Comment count removed - now in PostCard
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Delete a post
  Future<void> _deletePost(PostModel post) async {
    // Confirm deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: UnhingedColors.redToxic),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _firestoreService.deletePost(post.postId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Post deleted'),
              backgroundColor: UnhingedColors.greenUpvote,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting post: $e'),
              backgroundColor: UnhingedColors.redToxic,
            ),
          );
        }
      }
    }
  }

  /// Check if current user can delete this post
  Future<bool> _canDeletePost(PostModel post) async {
    try {
      final currentUser = await _authService.getCurrentUser();
      return currentUser != null && currentUser.userId == post.userId;
    } catch (_) {
      return false;
    }
  }

  /// Edit a post
  Future<void> _editPost(PostModel post) async {
    final controller = TextEditingController(text: post.content);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Post'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Edit your post...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && result != post.content) {
      try {
        await _firestoreService.updatePost(post.postId, {
          'content': result,
          'updatedAt': DateTime.now(),
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Post updated'),
              backgroundColor: UnhingedColors.greenUpvote,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating post: $e'),
              backgroundColor: UnhingedColors.redToxic,
            ),
          );
        }
      }
    }
  }

  Widget _buildCommunityChipWithCreatePost(String name, {bool isDefault = false}) {
    final isSelected = _selectedCommunity == name;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
          label: Text(name),
          selected: isSelected,
          onSelected: (selected) {
            setState(() => _selectedCommunity = name);
          },
          selectedColor: UnhingedColors.primaryPurple.withValues(alpha: 0.34),
          avatar: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              gradient: ButtonGradients.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Text(
              name[0].toUpperCase(),
              style: TextStyle(
                color: UnhingedColors.bgMain,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          backgroundColor: UnhingedColors.bgSurface,
          side: BorderSide(
            color: isSelected
                ? UnhingedColors.primaryPurple
                : UnhingedColors.borderColor.withValues(alpha: 0.95),
            width: isSelected ? 1.3 : 1,
          ),
          labelStyle: TextStyle(
            color: isSelected
                ? UnhingedColors.textPrimary
                : UnhingedColors.textPrimary.withValues(alpha: 0.9),
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Maskify',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            height: 1.1,
            letterSpacing: -0.5,
            color: Colors.white,
            shadows: const [
              Shadow(
                color: Color(0x80000000),
                offset: Offset(0, 2),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: ButtonGradients.primaryGradient,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
          ),
        ),
        elevation: 0,
        backgroundColor: UnhingedColors.bgMain,
        iconTheme: const IconThemeData(color: UnhingedColors.textPrimary),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications,
              color: UnhingedColors.textPrimary,
            ),
            onPressed: () => Navigator.of(context).pushNamed('/notifications'),
            tooltip: 'Notifications',
          ),
          IconButton(
            icon: const Icon(Icons.person, color: UnhingedColors.primaryPurple),
            onPressed: () {}, // Profile now in bottom nav tab
            tooltip: 'My Profile',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Community Filter
            SizedBox(
              height: 90,
              child: _isLoadingData
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 72,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: UnhingedColors.bgSurface.withValues(
                              alpha: 0.96,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: UnhingedColors.borderColor.withValues(
                                alpha: 0.92,
                              ),
                            ),
                          ),
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 14,
                            ),
                            children: [
                              _buildCommunityChipWithCreatePost('Maskify', isDefault: true),
                              ..._accessibleCommunities.map(
                                (community) => _buildCommunityChipWithCreatePost(community.name),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            // Posts Feed
            Expanded(
              child: StreamBuilder<List<PostModel>>(
                stream: _firestoreService.getPostsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final posts = snapshot.data ?? <PostModel>[];
                  if (posts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.inbox,
                            size: 64,
                            color: UnhingedColors.textSecondary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No posts yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: UnhingedColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Be the first to share your thoughts!',
                            style: TextStyle(
                              fontSize: 14,
                              color: UnhingedColors.textSecondary.withValues(
                                alpha: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final filteredPosts = _selectedCommunity == 'Maskify'
                      ? posts
                      : posts
                            .where(
                              (post) => post.community == _selectedCommunity,
                            )
                            .toList();

                  if (filteredPosts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.inbox,
                            size: 64,
                            color: UnhingedColors.textSecondary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _selectedCommunity == 'Maskify'
                                ? 'No posts yet'
                                : 'No posts in $_selectedCommunity yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: UnhingedColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _selectedCommunity == 'Maskify'
                                ? 'Be the first to share your thoughts!'
                                : 'Try a different community or create the first post here.',
                            style: TextStyle(
                              fontSize: 14,
                              color: UnhingedColors.textSecondary.withValues(
                                alpha: 0.8,
                              ),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  final featuredPosts = _buildFeaturedPosts(filteredPosts);

                  return ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount:
                        filteredPosts.length +
                        (featuredPosts.isNotEmpty ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == 0 && featuredPosts.isNotEmpty) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selected community: $_selectedCommunity',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: UnhingedColors.textPrimary,
                                    ),
                                  ),
                                  if (_selectedCommunity == 'Maskify')
                                    const SizedBox(height: 4),
                                  if (_selectedCommunity == 'Maskify')
                                    Text(
                                      'Maskify is open to everyone for opinions and community sharing.',
                                      style: TextStyle(
                                        color: UnhingedColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            _buildFeaturedSection(featuredPosts),
                          ],
                        );
                      }

                      final postIndex = featuredPosts.isNotEmpty
                          ? index - 1
                          : index;
                      final post = filteredPosts[postIndex];
                      return FutureBuilder<bool>(
                        future: _canDeletePost(post),
                        builder: (context, snapshot) {
                          final canDelete = snapshot.data ?? false;
                          final canEdit =
                              snapshot.data ?? false; // Same logic as delete
                          return PostCardWidget(
                            post: post,
                            onTap: () {
                              Navigator.of(context).pushNamed(
                                AppRoutes.postDetail,
                                arguments: {'postId': post.postId},
                              );
                            },
                            onVote: (isUpvote) async {
                              final messenger = ScaffoldMessenger.of(context);
                              final userId =
                                  FirebaseAuth.instance.currentUser?.uid;
                              if (userId == null || userId.isEmpty) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please sign in to vote on posts.',
                                    ),
                                    backgroundColor: UnhingedColors.redToxic,
                                  ),
                                );
                                return;
                              }

                              try {
                                if (isUpvote) {
                                  await _firestoreService.upvotePost(
                                    post.postId,
                                    userId,
                                  );
                                } else {
                                  await _firestoreService.downvotePost(
                                    post.postId,
                                    userId,
                                  );
                                }

                                if (!mounted) return;
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isUpvote
                                          ? 'Upvoted! 👍'
                                          : 'Downvoted! 👎',
                                    ),
                                    duration: const Duration(milliseconds: 500),
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('Vote failed: $e'),
                                    backgroundColor: UnhingedColors.redToxic,
                                  ),
                                );
                              }
                            },
                            onEdit: canEdit ? () => _editPost(post) : null,
                            onDelete: canDelete
                                ? () => _deletePost(post)
                                : null,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
