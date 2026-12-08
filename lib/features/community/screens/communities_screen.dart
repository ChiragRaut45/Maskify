import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/models/community_model.dart';
import 'package:maskify/routes/app_routes.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/widgets/community_icon_widget.dart';

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  late final FirestoreService _firestoreService;
  late final AuthService _authService;
  late final TextEditingController _searchController;
  String _searchTerm = '';
  String? _currentUserId;
  final Map<String, bool> _joiningState = {};

  @override
  void initState() {
    super.initState();
    _firestoreService = FirestoreService.instance;
    _authService = AuthService.instance;
    _searchController = TextEditingController();
    _loadCurrentUser();
    _searchController.addListener(() {
      setState(() {
        _searchTerm = _searchController.text.trim().toLowerCase();
      });
    });
  }

  Future<void> _loadCurrentUser() async {
    final user = await _authService.getCurrentUser();
    if (!mounted) return;
    setState(() {
      _currentUserId = user?.userId;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesSearch(CommunityModel community) {
    if (_searchTerm.isEmpty) return true;
    return community.name.toLowerCase().contains(_searchTerm) ||
        community.description.toLowerCase().contains(_searchTerm);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Communities'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Create community',
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.createCommunity);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search communities...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<CommunityModel>>(
              stream: _firestoreService.getCommunitiesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final communities = (snapshot.data ?? [])
                    .where(_matchesSearch)
                    .toList();

                if (communities.isEmpty) {
                  return const Center(
                    child: Text('No communities match your search.'),
                  );
                }

                return ListView.builder(
                  itemCount: communities.length,
                  itemBuilder: (context, index) {
                    final community = communities[index];
                    final isMember = _currentUserId != null &&
                        community.members.contains(_currentUserId);
                    final isPending = _currentUserId != null &&
                        community.pendingRequests.contains(_currentUserId);
                    final actionLabel = isMember
                        ? 'Leave'
                        : community.isPrivate
                            ? (isPending ? 'Requested' : 'Request')
                            : 'Join';
                    final canPress = _currentUserId != null &&
                        (!isMember && !isPending || isMember);

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ListTile(
                        onTap: () {
                          Navigator.of(context).pushNamed(
                            AppRoutes.communityDetail,
                            arguments: {'communityId': community.communityId},
                          );
                        },
                        leading: CommunityIconWidget(
                          icon: community.icon,
                          name: community.name,
                          size: 48,
                        ),
                        title: Text(community.name),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${community.memberCount} members • ${community.postCount} posts',
                            ),
                            const SizedBox(height: 4),
                            Text(
                              community.isPrivate ? 'Private community' : 'Public community',
                              style: const TextStyle(
                                color: UnhingedColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        trailing: ElevatedButton(
                          onPressed: canPress
                              ? () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  final communityName = community.name;
                                  final isPrivateCommunity = community.isPrivate;

                                  setState(() {
                                    _joiningState[community.communityId] = true;
                                  });

                                  try {
                                    if (_currentUserId == null) {
                                      throw Exception(
                                        'Please log in to join or request access.',
                                      );
                                    }

                                    if (isMember) {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Leave Community'),
                                          content: Text('Leave $communityName?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, true),
                                              child: const Text('Leave', style: TextStyle(color: UnhingedColors.errorRed)),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirmed != true) {
                                        return;
                                      }
                                      await _firestoreService.leaveCommunity(
                                        community.communityId,
                                        _currentUserId!,
                                      );
                                      if (mounted) {
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text('You left the community'),
                                            backgroundColor: UnhingedColors.successGreen,
                                          ),
                                        );
                                      }
                                    } else {
                                      await _firestoreService.joinCommunity(
                                        community.communityId,
                                        _currentUserId!,
                                      );
                                      if (mounted) {
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isPrivateCommunity
                                                  ? 'Request sent to $communityName.'
                                                  : 'Joined $communityName! 🎉',
                                            ),
                                            backgroundColor: UnhingedColors.successGreen,
                                          ),
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              isMember ? 'Error leaving: $e' : 'Error joining: $e'),
                                          backgroundColor: UnhingedColors.errorRed,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        _joiningState[community.communityId] = false;
                                      });
                                    }
                                  }
                                }
                              : null,
                          child: _joiningState[community.communityId] ?? false
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      UnhingedColors.textPrimary,
                                    ),
                                  ),
                                )
                              : Text(actionLabel),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
