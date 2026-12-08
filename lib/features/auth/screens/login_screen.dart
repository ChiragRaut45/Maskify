import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/models/user_model.dart';
import 'package:maskify/widgets/avatar_selector_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthService _authService;
  late final FirestoreService _firestoreService;

  bool _isLoading = false;
  int _currentStep = 0; // 0: Login, 1: Avatar, 2: Username

  String _selectedAvatar = 'ghost';
  String? _googleEmail;
  User? _firebaseUser;

  final TextEditingController _usernameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _authService = AuthService.instance;
    _firestoreService = FirestoreService.instance;
    _checkAuthState();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }

  Future<void> _checkAuthState() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null || !mounted) {
      return;
    }

    final usesEmailPassword = currentUser.providerData.any(
      (provider) => provider.providerId == 'password',
    );

    if (usesEmailPassword && !currentUser.emailVerified) {
      await FirebaseAuth.instance.signOut();
      return;
    }

    try {
      final existingUser = await _firestoreService.getUser(currentUser.uid);
      if (existingUser != null) {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/home');
        }
        return;
      }
    } catch (_) {
      // Continue with onboarding flow.
    }

    if (mounted) {
      setState(() {
        _firebaseUser = currentUser;
        _googleEmail = currentUser.email;
        _currentStep = 1;
      });
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final user = await _authService.signInWithGoogle();
      if (user != null && mounted) {
        setState(() {
          _firebaseUser = user;
          _googleEmail = user.email;
          _currentStep = 1;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Google login failed: $e'),
            backgroundColor: UnhingedColors.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<bool> _signInWithEmail(String email, String password) async {
    setState(() => _isLoading = true);
    try {
      final user = await _authService.signInWithEmail(email, password);
      if (user != null && mounted) {
        setState(() {
          _firebaseUser = user;
          _googleEmail = user.email;
          _currentStep = 1;
        });
        return true;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Email login failed: $e'),
            backgroundColor: UnhingedColors.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }

    return false;
  }

  Future<bool> _signUpWithEmail(String email, String password) async {
    setState(() => _isLoading = true);
    try {
      final user = await _authService.signUpWithEmail(email, password);
      if (mounted && user != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification email sent. Check your inbox.'),
            backgroundColor: UnhingedColors.secondaryCyan,
          ),
        );
        return true;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Email signup failed: $e'),
            backgroundColor: UnhingedColors.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }

    return false;
  }

  Future<bool> _resendVerificationEmail(String email, String password) async {
    setState(() => _isLoading = true);
    try {
      await _authService.resendVerificationEmail(email, password);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification email sent again. Check your inbox.'),
            backgroundColor: UnhingedColors.secondaryCyan,
          ),
        );
        return true;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$e'),
            backgroundColor: UnhingedColors.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }

    return false;
  }

  void _showEmailDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return _EmailAuthDialog(
          isLoading: _isLoading,
          isValidEmail: _isValidEmail,
          onSignIn: _signInWithEmail,
          onSignUp: _signUpWithEmail,
          onResendVerification: _resendVerificationEmail,
        );
      },
    );
  }

  Future<void> _continueToNext() async {
    if (_currentStep == 1) {
      if (_firebaseUser != null) {
        setState(() => _isLoading = true);
        try {
          final existingUser = await _firestoreService.getUser(_firebaseUser!.uid);
          if (existingUser != null) {
            if (mounted) {
              Navigator.of(context).pushReplacementNamed('/home');
            }
            return;
          }
        } catch (_) {
          // Continue with profile creation if check fails.
        }
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }

      if (_selectedAvatar.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select an avatar'),
            backgroundColor: UnhingedColors.accentPink,
          ),
        );
        return;
      }

      setState(() => _currentStep = 2);
    } else if (_currentStep == 2) {
      _createProfile();
    }
  }

  Future<void> _createProfile() async {
    if (_usernameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a username'),
          backgroundColor: UnhingedColors.accentPink,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_firebaseUser == null) {
        throw Exception('Authentication failed');
      }

      final username = _usernameController.text.trim();

      final userModel = UserModel(
        userId: _firebaseUser!.uid,
        username: username,
        avatar: _selectedAvatar,
        level: 1,
        tags: <String>[],
        createdAt: DateTime.now(),
        googleEmail: _googleEmail,
        googleId: _firebaseUser!.uid,
      );

      await _firestoreService.createUser(userModel);

      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating profile: $e'),
            backgroundColor: UnhingedColors.errorRed,
            duration: const Duration(seconds: 5),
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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF090F24), Color(0xFF111A35), Color(0xFF0F172A)],
          ),
        ),
        child: SafeArea(child: _buildCurrentStep()),
      ),
    );
  }

  Widget _buildCurrentStep() {
    if (_currentStep == 0) {
      return _buildLoginStep();
    } else if (_currentStep == 1) {
      return _buildAvatarStep();
    } else {
      return _buildUsernameStep();
    }
  }

  Widget _buildLoginStep() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: UnhingedColors.bgSurface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: UnhingedColors.borderColor.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      UnhingedColors.primaryPurple,
                      UnhingedColors.accentPink,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.masks, size: 50, color: Colors.white),
              ),
              const SizedBox(height: 18),
              const Text(
                'Maskify',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: UnhingedColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Express freely. Stay anonymous.',
                style: TextStyle(
                  fontSize: 15,
                  color: UnhingedColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isLoading ? null : _signInWithGoogle,
                  icon: const Icon(Icons.g_mobiledata, size: 30),
                  label: const Text('Continue with Google'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: UnhingedColors.bgMain,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Container(height: 1, color: UnhingedColors.borderColor)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'OR',
                      style: TextStyle(color: UnhingedColors.textSecondary),
                    ),
                  ),
                  Expanded(child: Container(height: 1, color: UnhingedColors.borderColor)),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _showEmailDialog,
                  icon: const Icon(Icons.email_outlined),
                  label: const Text('Continue with Email'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: UnhingedColors.textPrimary,
                    side: BorderSide(
                      color: UnhingedColors.borderColor.withValues(alpha: 0.7),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: UnhingedColors.bgMain.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Secure sign-in, custom avatar, and one anonymous identity across sessions.',
                  style: TextStyle(
                    color: UnhingedColors.textSecondary,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarStep() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: UnhingedColors.bgSurface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: UnhingedColors.borderColor.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Step 1 of 3',
                style: TextStyle(
                  color: UnhingedColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: 1 / 3,
                  minHeight: 6,
                  backgroundColor: UnhingedColors.bgMain,
                  valueColor: const AlwaysStoppedAnimation(
                    UnhingedColors.primaryPurple,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Choose Your Mask',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: UnhingedColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pick the avatar that matches your vibe.',
                style: TextStyle(
                  color: UnhingedColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              AvatarSelectorWidget(
                selectedAvatar: _selectedAvatar,
                onAvatarChanged: (avatar) {
                  setState(() => _selectedAvatar = avatar);
                },
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _isLoading ? null : _continueToNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: UnhingedColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUsernameStep() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: UnhingedColors.bgSurface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: UnhingedColors.borderColor.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Step 2 of 3',
                style: TextStyle(
                  color: UnhingedColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: 2 / 3,
                  minHeight: 6,
                  backgroundColor: UnhingedColors.bgMain,
                  valueColor: const AlwaysStoppedAnimation(
                    UnhingedColors.primaryPurple,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: UnhingedColors.bgMain.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: UnhingedColors.primaryPurple,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: MaskifyAvatarWidget(
                    avatarId: MaskifyAvatars.mapLegacyAvatar(_selectedAvatar),
                    size: 64,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Create Your Name',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: UnhingedColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This name appears publicly in conversations.',
                style: TextStyle(
                  color: UnhingedColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _usernameController,
                maxLength: 20,
                style: const TextStyle(
                  color: UnhingedColors.textPrimary,
                  fontSize: 16,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter your anonymous name',
                  hintStyle: const TextStyle(
                    color: UnhingedColors.textSecondary,
                  ),
                  prefixIcon: const Icon(
                    Icons.person_outline,
                    color: UnhingedColors.textSecondary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: UnhingedColors.primaryPurple,
                    ),
                  ),
                  filled: true,
                  fillColor: UnhingedColors.bgMain.withValues(alpha: 0.6),
                  counterStyle: const TextStyle(
                    color: UnhingedColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _isLoading ? null : _continueToNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: UnhingedColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Create Account',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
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

class _EmailAuthDialog extends StatefulWidget {
  const _EmailAuthDialog({
    required this.isLoading,
    required this.isValidEmail,
    required this.onSignIn,
    required this.onSignUp,
    required this.onResendVerification,
  });

  final bool isLoading;
  final bool Function(String email) isValidEmail;
  final Future<bool> Function(String email, String password) onSignIn;
  final Future<bool> Function(String email, String password) onSignUp;
  final Future<bool> Function(String email, String password) onResendVerification;

  @override
  State<_EmailAuthDialog> createState() => _EmailAuthDialogState();
}

class _EmailAuthDialogState extends State<_EmailAuthDialog> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isSignUp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.transparent,
      contentPadding: EdgeInsets.zero,
      content: Container(
        width: 360,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: UnhingedColors.bgSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: UnhingedColors.borderColor.withValues(alpha: 0.5),
          ),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isSignUp ? 'Create Account' : 'Sign In',
                style: const TextStyle(
                  color: UnhingedColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isSignUp
                    ? 'Start your anonymous journey.'
                    : 'Continue with your account.',
                style: const TextStyle(
                  color: UnhingedColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                style: const TextStyle(color: UnhingedColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Email',
                  labelStyle: const TextStyle(
                    color: UnhingedColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: UnhingedColors.bgMain.withValues(alpha: 0.55),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: UnhingedColors.primaryPurple,
                    ),
                  ),
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) {
                    return 'Email is required';
                  }
                  if (!widget.isValidEmail(email)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                style: const TextStyle(color: UnhingedColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Password',
                  labelStyle: const TextStyle(
                    color: UnhingedColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: UnhingedColors.bgMain.withValues(alpha: 0.55),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: UnhingedColors.primaryPurple,
                    ),
                  ),
                ),
                validator: (value) {
                  final password = value?.trim() ?? '';
                  if (password.isEmpty) {
                    return 'Password is required';
                  }
                  if (password.length < 6) {
                    return 'Use at least 6 characters';
                  }
                  return null;
                },
              ),
              if (_isSignUp) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  style: const TextStyle(color: UnhingedColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Confirm password',
                    labelStyle: const TextStyle(
                      color: UnhingedColors.textSecondary,
                    ),
                    filled: true,
                    fillColor: UnhingedColors.bgMain.withValues(alpha: 0.55),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: UnhingedColors.primaryPurple,
                      ),
                    ),
                  ),
                  validator: (value) {
                    final confirmPassword = value?.trim() ?? '';
                    if (confirmPassword.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (confirmPassword != _passwordController.text.trim()) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 10),
              if (!_isSignUp) ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: widget.isLoading
                        ? null
                        : () async {
                            final email = _emailController.text.trim();
                            final password = _passwordController.text.trim();

                            if (email.isEmpty || password.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Enter email and password first'),
                                  backgroundColor: UnhingedColors.accentPink,
                                ),
                              );
                              return;
                            }

                            if (!widget.isValidEmail(email)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Enter a valid email address'),
                                  backgroundColor: UnhingedColors.accentPink,
                                ),
                              );
                              return;
                            }

                            final success = await widget.onResendVerification(email, password);
                            if (success && context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                    child: const Text('Resend verification email'),
                  ),
                ),
              ],
              Row(
                children: [
                  Checkbox(
                    value: _isSignUp,
                    onChanged: (value) => setState(() => _isSignUp = value ?? false),
                    activeColor: UnhingedColors.primaryPurple,
                    side: const BorderSide(
                      color: UnhingedColors.textSecondary,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Create a new account',
                      style: TextStyle(
                        color: UnhingedColors.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: UnhingedColors.textSecondary,
                        side: BorderSide(
                          color: UnhingedColors.borderColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final isValid = _formKey.currentState?.validate() ?? false;
                        if (!isValid) {
                          return;
                        }

                        final email = _emailController.text.trim();
                        final password = _passwordController.text.trim();

                        if (_isSignUp) {
                          final success = await widget.onSignUp(email, password);
                          if (success && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        } else {
                          final success = await widget.onSignIn(email, password);
                          if (success && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: UnhingedColors.primaryPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(_isSignUp ? 'Sign Up' : 'Sign In'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
