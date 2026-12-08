import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/models/community_model.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/widgets/community_icon_widget.dart';

class CreateCommunityScreen extends StatefulWidget {
  const CreateCommunityScreen({super.key});

  @override
  State<CreateCommunityScreen> createState() => _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends State<CreateCommunityScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  bool _isPrivate = false;
  bool _isLoading = false;

  final _authService = AuthService.instance;
  final _firestoreService = FirestoreService.instance;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _getAutoIcon(String name) {
    if (name.isEmpty) return '🌐';
    final firstChar = name[0].toUpperCase();
    return firstChar;
  }

  Future<void> _createCommunity() async {
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final icon = _getAutoIcon(name);

    if (name.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a community name.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (name.length < 3) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Community name must be at least 3 characters.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    if (name.length > 30) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Community name cannot exceed 30 characters.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (description.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add a short description.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final currentUser = await _authService.getCurrentUser();
      if (currentUser == null) {
        throw Exception('User not found. Please log in again.');
      }

      final community = CommunityModel(
        communityId: '',
        name: name,
        description: description,
        icon: icon,
        creatorId: currentUser.userId,
        isPrivate: _isPrivate,
        admins: [currentUser.userId],
        members: [currentUser.userId],
        pendingRequests: [],
        memberCount: 1,
        postCount: 0,
        createdAt: DateTime.now(),
      );

      final communityId = await _firestoreService.createCommunity(community);
      if (communityId.isEmpty) {
        throw Exception('Failed to create community.');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Community "$name" created successfully! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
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
        title: const Text('Create Community'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Community Name',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              maxLength: 30,
              decoration: InputDecoration(
                hintText: 'e.g. TechTalks',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Description',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Describe your community and what people can share.',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: const Text('Private Community'),
              subtitle: const Text(
                'Private communities require owner approval to join.',
              ),
              value: _isPrivate,
              onChanged: (value) {
                setState(() => _isPrivate = value);
              },
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _createCommunity,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('Create Community'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
