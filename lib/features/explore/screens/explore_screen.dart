import 'package:flutter/material.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/models/community_model.dart';
import 'package:maskify/routes/app_routes.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/widgets/community_icon_widget.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _firestoreService = FirestoreService.instance;
  final _authService = AuthService.instance;
  final _searchController = TextEditingController();
  String _searchTerm = '';
  String? _currentUserId;
  final Map<String, bool> _joiningState = {};

  @override
  void initState() {
    super.initState();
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

  bool _matchesSearch(CommunityModel community) {
    if (_searchTerm.isEmpty) return true;
    return community.name.toLowerCase().contains(_searchTerm) ||
        community.description.toLowerCase().contains(_searchTerm);
  }

  bool _canDeleteCommunity(CommunityModel community) {
    final userId = _currentUserId;
    if (userId == null) return false;
    return community.creatorId == userId || community.admins.contains(userId);
  }

  Future<void> _confirmDeleteCommunity(CommunityModel community) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete community'),
        content: Text(
          'Delete ${community.name}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: UnhingedColors.errorRed),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _firestoreService.deleteCommunity(community.communityId);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('${community.name} deleted'),
          backgroundColor: UnhingedColors.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to delete community: $e'),
          backgroundColor: UnhingedColors.errorRed,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Explore',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: UnhingedColors.bgMain,
        surfaceTintColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      UnhingedColors.primaryPurple,
                      UnhingedColors.accentPink,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: UnhingedColors.primaryPurple.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.createCommunity),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          const Icon(Icons.add, size: 22),
                          const SizedBox(width: 4),
                          const Text(
                            'New',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(
                  color: UnhingedColors.textPrimary,
                  fontSize: 14,
                ),
              decoration: InputDecoration(
                hintText: 'Search communities or topics',
                hintStyle: TextStyle(
                  color: UnhingedColors.textSecondary.withValues(alpha: 0.6),
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: UnhingedColors.textSecondary,
                  size: 20,
                ),
                filled: true,
                fillColor: UnhingedColors.bgSurface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: UnhingedColors.borderColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: UnhingedColors.borderColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: UnhingedColors.primaryPurple,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<CommunityModel>>(
              stream: _firestoreService.getCommunitiesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final communities = (snapshot.data ?? []).where(_matchesSearch).toList();
                if (communities.isEmpty) {
                  return const Center(child: Text('No communities found.'));
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Trending communities',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: UnhingedColors.textPrimary,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 178,
                      child: SizedBox(
                        height: 170,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: communities.length > 5 ? 5 : communities.length,
                          separatorBuilder: (context, index) => const SizedBox(width: 16),
                          itemBuilder: (context, index) {
                            final community = communities[index];
                            return GestureDetector(
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.communityDetail,
                                arguments: {'communityId': community.communityId},
                              ),
                              child: Container(
                                width: 210,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      UnhingedColors.bgSurface,
                                      UnhingedColors.bgMain,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: UnhingedColors.bgMain.withValues(alpha: 0.22),
                                      blurRadius: 10,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                  border: Border.all(
                                  color: UnhingedColors.primaryPurple.withValues(alpha: 0.24),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: UnhingedColors.primaryPurple,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: CommunityIconWidget(
                                            icon: community.icon,
                                            name: community.name,
                                            size: 36,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        if (index < 3)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: UnhingedColors.errorRed,
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: const Text(
                                              '🔥 Trending',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: UnhingedColors.textPrimary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            community.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.people,
                                                size: 12,
                                                color: UnhingedColors.textSecondary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${community.memberCount} members',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: UnhingedColors.textSecondary,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: community.isPrivate
                                                  ? UnhingedColors.errorRed.withValues(alpha: 0.18)
                                                  : UnhingedColors.successGreen.withValues(alpha: 0.18),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(
                                                color: community.isPrivate
                                                    ? UnhingedColors.errorRed
                                                    : UnhingedColors.successGreen,
                                                width: 1,
                                              ),
                                            ),
                                            child: Text(
                                              community.isPrivate ? 'Private' : 'Public',
                                              style: TextStyle(
                                                color: community.isPrivate
                                                    ? UnhingedColors.errorRed
                                                    : UnhingedColors.successGreen,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Explore communities',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: UnhingedColors.textPrimary,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...communities.map((community) {
                      final isMember = _currentUserId != null && community.members.contains(_currentUserId);
                      final isPending = _currentUserId != null && community.pendingRequests.contains(_currentUserId);
                      final canDelete = _canDeleteCommunity(community);
                      final actionLabel = isMember
                          ? 'Joined'
                          : community.isPrivate
                              ? (isPending ? 'Requested' : 'Request')
                              : 'Join';
                      final canPress = _currentUserId != null && !isMember && !isPending;

                      return Card(
                        color: UnhingedColors.bgSurface,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                              color: UnhingedColors.borderColor.withValues(alpha: 0.5),
                            width: 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.communityDetail,
                            arguments: {'communityId': community.communityId},
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    UnhingedColors.primaryPurple,
                                    UnhingedColors.accentPink,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: UnhingedColors.primaryPurple.withValues(alpha: 0.2),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                                child: CommunityIconWidget(
                                  icon: community.icon,
                                  name: community.name,
                                  size: 48,
                                ),
                            ),
                            title: Text(
                              community.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: UnhingedColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '${community.memberCount} members • ${community.isPrivate ? 'Private' : 'Public'}',
                              style: TextStyle(
                                color: UnhingedColors.textSecondary.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (canDelete)
                                  IconButton(
                                    tooltip: 'Delete community',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: UnhingedColors.errorRed,
                                      size: 20,
                                    ),
                                    onPressed: () => _confirmDeleteCommunity(community),
                                  ),
                                ElevatedButton(
                                  onPressed: canPress
                                      ? () async {
                                          setState(() {
                                            _joiningState[community.communityId] = true;
                                          });
                                          final messenger = ScaffoldMessenger.of(context);
                                          try {
                                            await _firestoreService.joinCommunity(
                                              community.communityId,
                                              _currentUserId!,
                                            );
                                            if (mounted) {
                                              messenger.showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    community.isPrivate
                                                        ? 'Request sent to ${community.name}'
                                                        : 'Joined ${community.name}',
                                                  ),
                                                  backgroundColor: UnhingedColors.successGreen,
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              messenger.showSnackBar(
                                                SnackBar(
                                                  content: Text('Error: $e'),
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
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: canPress
                                        ? UnhingedColors.primaryPurple
                                        : UnhingedColors.bgMain,
                                    disabledBackgroundColor: UnhingedColors.bgMain.withValues(alpha: 0.6),
                                    foregroundColor: UnhingedColors.textPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    elevation: canPress ? 2 : 0,
                                  ),
                                  child: _joiningState[community.communityId] ?? false
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(UnhingedColors.textPrimary),
                                          ),
                                        )
                                      : Text(
                                          actionLabel,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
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
