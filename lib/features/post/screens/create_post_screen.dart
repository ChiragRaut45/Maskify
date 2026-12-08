import 'package:flutter/material.dart';
import 'package:maskify/core/constants/app_constants.dart';
import 'package:maskify/core/constants/enums.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/utils/validation_util.dart';
import 'package:maskify/models/post_model.dart';
import 'package:maskify/models/community_model.dart';

class CreatePostScreen extends StatefulWidget {
  final String? initialCommunity;
  const CreatePostScreen({super.key, this.initialCommunity});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  late TextEditingController _contentController;
  late TextEditingController _tagsController;
  PostType _selectedType = PostType.opinion;
  String _selectedCommunity = 'Tech';
  bool _isLoading = false;
  bool _isCommunitiesLoading = true;
  List<CommunityModel> _availableCommunities = [];

  final _authService = AuthService.instance;
  final _firestoreService = FirestoreService.instance;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController();
    _tagsController = TextEditingController();
    _loadCommunities();
  }

  Future<void> _loadCommunities() async {
    final communities = await _firestoreService.getAccessibleCommunities();
    if (!mounted) return;
    setState(() {
      _availableCommunities = communities;
      _isCommunitiesLoading = false;
      
      // Ensure selected community exists in available list or fallback
      String targetCommunity = widget.initialCommunity ?? AppConstants.communities.first;
      final availableNames = _availableCommunities.map((c) => c.name).toSet();
      if (_availableCommunities.isNotEmpty) {
        _selectedCommunity = availableNames.contains(targetCommunity) 
          ? targetCommunity 
          : availableNames.first;
      } else {
        _selectedCommunity = AppConstants.communities.contains(targetCommunity)
          ? targetCommunity
          : AppConstants.communities.first;
      }
    });
  }

  @override
  void dispose() {
    _contentController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _createPost() async {
    final content = _contentController.text.trim();

    // Validate content
    final validationError = ValidationUtil.validatePostContent(content);
    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationError), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Get current user
      final currentUser = await _authService.getCurrentUser();
      if (currentUser == null) {
        throw Exception('User not found. Please log in again.');
      }

      // Parse tags
      final tagsInput = _tagsController.text.trim();
      final tags = ValidationUtil.parseTags(tagsInput);

      // Create post model (use placeholder ID - will be set by Firestore)
      final post = PostModel(
        postId: '', // Firestore will provide the actual ID
        userId: currentUser.userId,
        username: currentUser.username,
        avatar: currentUser.avatar,
        content: content,
        type: _selectedType,
        postTags: tags,
        community: _selectedCommunity,
        upvotes: <String>[],
        downvotes: <String>[],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Create post in Firestore - this returns the actual Firestore document ID
      final actualPostId = await _firestoreService.createPost(post);
      if (actualPostId.isEmpty) {
        throw Exception('Failed to create post: received empty post ID');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Post created successfully! 🚀'),
            backgroundColor: Colors.green,
          ),
        );

        // Clear form
        _contentController.clear();
        _tagsController.clear();

        // Pop back to home
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating post: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Post'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Post Type Selection
            const Text(
              'Post Type',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
              children: PostType.values.map((type) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text('${type.emoji} ${type.displayName}'),
                      selected: _selectedType == type,
                      onSelected: (selected) {
                        setState(() => _selectedType = type);
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Community Selection
            const Text(
              'Community',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            _isCommunitiesLoading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedCommunity,
                    items: _availableCommunities.isNotEmpty
                      ? _availableCommunities.map((c) => DropdownMenuItem(
                          value: c.name,
                          child: Text(c.name),
                        )).toList()
                      : AppConstants.communities.map((name) => DropdownMenuItem(
                          value: name,
                          child: Text(name),
                        )).toList(),
                    onChanged: (value) {
                      setState(() => _selectedCommunity = value ?? _selectedCommunity);
                    },
                  ),
            const SizedBox(height: 24),

            // Content
            const Text(
              'What\'s on your mind?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contentController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: 'Share your opinion, rant, or question...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Tags
            const Text(
              'Tags (comma-separated)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _tagsController,
              decoration: InputDecoration(
                hintText: '#college, #stress, #debate',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Create Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _createPost,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(_isLoading ? 'Posting...' : 'Post'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
