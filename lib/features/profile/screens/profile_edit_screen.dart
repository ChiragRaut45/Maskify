import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/models/user_model.dart';
import 'package:maskify/widgets/avatar_selector_widget.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

class ProfileEditScreen extends StatefulWidget {
  final UserModel userModel;

  const ProfileEditScreen({
    super.key,
    required this.userModel,
  });

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late FirestoreService _firestoreService;
  late TextEditingController _usernameController;

  late String _selectedAvatar;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _firestoreService = FirestoreService.instance;
    _usernameController = TextEditingController(text: widget.userModel.username);
    _selectedAvatar = widget.userModel.avatar;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  /// Save profile changes
  Future<void> _saveProfile() async {
    if (_usernameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a username'), backgroundColor: UnhingedColors.accentPink),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception('Not authenticated');

      final username = _usernameController.text.trim();

      // Update user profile
      await _firestoreService.updateUser(userId, {
        'username': username,
        'avatar': _selectedAvatar,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: UnhingedColors.successGreen,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e'), backgroundColor: UnhingedColors.errorRed),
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
      backgroundColor: UnhingedColors.bgMain,
      appBar: AppBar(
        backgroundColor: UnhingedColors.bgMain,
        elevation: 0,
        title: const Text('Edit Profile'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section 1: Change Avatar
              const Text(
                'Choose Your Mask',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: UnhingedColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              AvatarSelectorWidget(
                selectedAvatar: _selectedAvatar,
                onAvatarChanged: (avatar) {
                  setState(() => _selectedAvatar = avatar);
                },
              ),
              const SizedBox(height: 32),

              // Section 2: Change Username
              const Text(
                'Your Anonymous Name',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: UnhingedColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _usernameController,
                maxLength: 20,
                style: const TextStyle(color: UnhingedColors.textPrimary, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Enter your name',
                  hintStyle: const TextStyle(color: UnhingedColors.textSecondary),
                  prefixIcon: const Icon(Icons.person, color: UnhingedColors.textSecondary),
                  filled: true,
                  fillColor: UnhingedColors.bgSurface,
                  counterStyle: const TextStyle(color: UnhingedColors.textSecondary),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: UnhingedColors.bgMain),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: UnhingedColors.primaryPurple),
                  ),
                ),
              ),
              const SizedBox(height: 48),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: UnhingedColors.primaryPurple,
                    disabledBackgroundColor: UnhingedColors.bgMain,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation(UnhingedColors.bgMain),
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save Changes',
                          style: TextStyle(
                            fontSize: 16,
                            color: UnhingedColors.bgMain,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),

              // Cancel Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: UnhingedColors.bgMain),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 16,
                      color: UnhingedColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
