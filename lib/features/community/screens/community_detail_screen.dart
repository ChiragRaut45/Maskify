
import 'package:flutter/material.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/models/community_model.dart';
import 'package:maskify/models/post_model.dart';
import 'package:maskify/routes/app_routes.dart';
import 'package:maskify/widgets/post_card_widget.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/widgets/community_icon_widget.dart';

class CommunityDetailScreen extends StatefulWidget {
  final String communityId;
  const CommunityDetailScreen({super.key, required this.communityId});

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen> {
  final _firestoreService = FirestoreService.instance;
  final _authService = AuthService.instance;
  String? _currentUserId;
  final Map<String, String> _pendingUsernames = {};

  CommunityModel? _community;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final user = await _authService.getCurrentUser();
    if (!mounted) return;
    setState(() {
      _currentUserId = user?.userId;
    });
  }

  bool get _isAdminOrOwner =>
      _community?.creatorId == _currentUserId ||
      _community?.admins.contains(_currentUserId) == true;

  Future<void> _handleApproval(String userId, bool approve) async {
    try {
      if (approve) {
        await _firestoreService.approveJoinRequest(widget.communityId, userId);
      } else {
        await _firestoreService.rejectJoinRequest(widget.communityId, userId);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approve ? 'Request accepted' : 'Request rejected'),
          backgroundColor: approve ? UnhingedColors.successGreen : UnhingedColors.accentPink,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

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
            const SnackBar(content: Text('Post updated'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating post: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _loadPendingUsernames(List<String> userIds) async {
    if (userIds.isEmpty) return;

    final missingIds =
        userIds.where((id) => !_pendingUsernames.containsKey(id)).toList();

    if (missingIds.isEmpty) return;

    final fetched = await Future.wait(missingIds.map((id) async {
      final user = await _firestoreService.getUser(id);
      return MapEntry(id, user?.username ?? 'Unknown');
    }));

    if (!mounted) return;

    setState(() {
      for (final entry in fetched) {
        _pendingUsernames[entry.key] = entry.value;
      }
    });
  }

  Future<void> _confirmDeleteCommunity() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete community'),
        content: const Text('This will permanently remove the community. Do you want to continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _firestoreService.deleteCommunity(widget.communityId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Community deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete community: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Details'),
        centerTitle: true,
        actions: [
          if (_currentUserId != null && _community?.creatorId == _currentUserId)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') {
                  _confirmDeleteCommunity();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem<String>(
                  value: 'delete',
                  child: Text('Delete community'),
                ),
              ],
            ),
        ],
      ),
      body: StreamBuilder<CommunityModel?>(
        stream: _firestoreService.getCommunityStream(widget.communityId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Community not found'));
          }

          final community = snapshot.data!;
          _community = community;

          final isMember = _currentUserId != null &&
              community.members.contains(_currentUserId);

          final isPending = _currentUserId != null &&
              community.pendingRequests.contains(_currentUserId);

          _loadPendingUsernames(community.pendingRequests);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  color: UnhingedColors.bgMain,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CommunityIconWidget(
                              icon: community.icon,
                              name: community.name,
                              size: 48,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    community.name,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    community.description,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: UnhingedColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            _buildInfoChip('${community.memberCount} members'),
                            _buildInfoChip('${community.postCount} posts'),
                            _buildInfoChip(
                                community.isPrivate ? 'Private' : 'Public'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                if (!_isAdminOrOwner)
                  Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your status',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isMember
                                ? 'You are a member of this community. You can leave at any time.'
                                : isPending
                                    ? 'Your request is pending approval.'
                                    : 'Tap Join to request access or become a member.',
                            style: const TextStyle(color: UnhingedColors.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          if (isMember && _currentUserId != null)
                            ElevatedButton(
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    backgroundColor: UnhingedColors.bgMain,
                                    title: const Text('Leave Community'),
                                    content: Text('Are you sure you want to leave ${community.name}?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.pop(context, true),
                                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                                        child: const Text('Leave'),
                                      ),
                                    ],
                                  ),
                                );

                                if (confirmed == true) {
                                  try {
                                    await _firestoreService.leaveCommunity(
                                      widget.communityId,
                                      _currentUserId!,
                                    );

                                    if (!mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Left ${community.name}'),
                                        backgroundColor: UnhingedColors.accentPink,
                                      ),
                                    );
                                  } catch (e) {
                                    if (!mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error leaving community: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text('Leave Community'),
                            )
                          else if (!isMember &&
                              !isPending &&
                              _currentUserId != null)
                            ElevatedButton(
                              onPressed: () async {
                                try {
                                  await _firestoreService.joinCommunity(
                                    widget.communityId,
                                    _currentUserId!,
                                  );

                                  if (!mounted) return;

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(community.isPrivate
                                          ? 'Request sent to ${community.name}.'
                                          : 'Joined ${community.name}! 🎉'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                } catch (e) {
                                  if (!mounted) return;

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                              child: Text(community.isPrivate
                                  ? 'Request Access'
                                  : 'Join Community'),
                            ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                const Text(
                  'Posts in this community',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                StreamBuilder<List<PostModel>>(
                  stream: _firestoreService.getPostsStream(),
                  builder: (context, postSnapshot) {
                    if (postSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator());
                    }

                    final communityPosts = (postSnapshot.data ?? [])
                        .where(
                            (post) => post.community == community.name)
                        .toList();

                    if (communityPosts.isEmpty) {
                      return Text(
                        'No posts yet.',
                        style: const TextStyle(color: UnhingedColors.textSecondary),
                      );
                    }

                    return Column(
                      children: communityPosts
                          .map((post) => PostCardWidget(
                                post: post,
                                onTap: () =>
                                    Navigator.of(context).pushNamed(
                                  AppRoutes.postDetail,
                                  arguments: {'postId': post.postId},
                                ),
                                onEdit: _currentUserId == post.userId ? () => _editPost(post) : null,
                              ))
                          .toList(),
                    );
                  },
                ),

                if (_isAdminOrOwner) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Pending requests',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (community.pendingRequests.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'No join requests yet.',
                        style: const TextStyle(color: UnhingedColors.textSecondary),
                      ),
                    )
                  else
                    Column(
                      children: community.pendingRequests.map((userId) {
                        final displayName = _pendingUsernames[userId] ?? 'User';
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            title: Text(displayName),
                            subtitle: Text('Pending approval • $userId'),
                            trailing: Wrap(
                              spacing: 8,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.check, color: Colors.green),
                                  tooltip: 'Approve',
                                  onPressed: () => _handleApproval(userId, true),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: Colors.red),
                                  tooltip: 'Reject',
                                  onPressed: () => _handleApproval(userId, false),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoChip(String label) {
    return Chip(
      backgroundColor: Colors.white10,
      label:
          Text(label, style: const TextStyle(color: Colors.white)),
    );
  }
}

