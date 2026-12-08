import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:maskify/core/constants/app_constants.dart';
import 'package:maskify/core/services/auth_service.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'package:maskify/core/utils/character_generator.dart';
import 'package:maskify/widgets/avatar_selector_widget.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AuthService _authService;
  late final AnimationController _motionController;
  String? _selectedAvatar;
  String? _generatedUsername;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _selectedAvatar = AppConstants.avatarNames.first;
    _generateUsername();
    _checkExistingUser();
  }

  @override
  void dispose() {
    _motionController.dispose();
    super.dispose();
  }

  void _generateUsername() {
    setState(() {
      _generatedUsername = CharacterGenerator.generateUsername();
    });
  }

  Future<void> _checkExistingUser() async {
    final user = await _authService.getCurrentUser();
    if (mounted && user != null) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  Future<void> _createCharacter() async {
    if (_generatedUsername == null || _selectedAvatar == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select avatar')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.createAnonymousCharacter(
        username: _generatedUsername!,
        avatar: _selectedAvatar!,
      );

      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isCompact = width < 420;
    final crossAxisCount = width >= 520 ? 5 : 4;

    return Scaffold(
      body: Stack(
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF070B18),
                  Color(0xFF101A34),
                  Color(0xFF0C1329),
                ],
              ),
            ),
            child: SizedBox.expand(),
          ),
          Positioned(
            top: -110,
            left: -90,
            child: _GlowBlob(
              color: UnhingedColors.primaryPurple.withValues(alpha: 0.18),
              size: 260,
            ),
          ),
          Positioned(
            top: 120,
            right: -70,
            child: _GlowBlob(
              color: UnhingedColors.accentPink.withValues(alpha: 0.16),
              size: 210,
            ),
          ),
          Positioned(
            bottom: -120,
            right: 18,
            child: _GlowBlob(
              color: UnhingedColors.secondaryCyan.withValues(alpha: 0.12),
              size: 280,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: AnimatedBuilder(
                    animation: _motionController,
                    builder: (context, child) {
                      final floatY =
                          math.sin(_motionController.value * math.pi * 2) * 5;
                      return Transform.translate(
                        offset: Offset(0, floatY),
                        child: child,
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: EdgeInsets.fromLTRB(
                            isCompact ? 16 : 20,
                            isCompact ? 18 : 20,
                            isCompact ? 16 : 20,
                            isCompact ? 18 : 20,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                UnhingedColors.bgSurface.withValues(
                                  alpha: 0.90,
                                ),
                                UnhingedColors.bgSurface.withValues(
                                  alpha: 0.72,
                                ),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: UnhingedColors.accentPink.withValues(
                                alpha: 0.34,
                              ),
                              width: 1.15,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                              BoxShadow(
                                color: UnhingedColors.primaryPurple.withValues(
                                  alpha: 0.08,
                                ),
                                blurRadius: 40,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            UnhingedColors.accentPink
                                                .withValues(alpha: 0.20),
                                            UnhingedColors.primaryPurple
                                                .withValues(alpha: 0.18),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: UnhingedColors.accentPink
                                              .withValues(alpha: 0.48),
                                        ),
                                      ),
                                      child: const Text(
                                        'PRIVATE MODE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                          color: UnhingedColors.secondaryCyan,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    AnimatedBuilder(
                                      animation: _motionController,
                                      builder: (context, child) {
                                        final scale =
                                            1 +
                                            (_motionController.value * 0.035);
                                        return Transform.scale(
                                          scale: scale,
                                          child: child,
                                        );
                                      },
                                      child: Container(
                                        width: 96,
                                        height: 96,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              UnhingedColors.primaryPurple,
                                              UnhingedColors.secondaryCyan,
                                              UnhingedColors.accentPink,
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: UnhingedColors
                                                  .primaryPurple
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 22,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.masks,
                                          size: 50,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    AnimatedBuilder(
                                      animation: _motionController,
                                      builder: (context, child) {
                                        final scale =
                                            1 +
                                            (_motionController.value * 0.03);
                                        final glow =
                                            10 + (_motionController.value * 8);
                                        return Transform.scale(
                                          scale: scale,
                                          child: Text(
                                            'Maskify',
                                            style: TextStyle(
                                              fontSize: isCompact ? 34 : 38,
                                              fontWeight: FontWeight.w900,
                                              color: UnhingedColors.textPrimary,
                                              letterSpacing: 0.15,
                                              shadows: [
                                                Shadow(
                                                  color: UnhingedColors
                                                      .primaryPurple
                                                      .withValues(alpha: 0.38),
                                                  blurRadius: glow,
                                                ),
                                                Shadow(
                                                  color: UnhingedColors
                                                      .accentPink
                                                      .withValues(alpha: 0.24),
                                                  blurRadius: glow * 0.75,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Anonymous social identity',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                        color: UnhingedColors.accentPink,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Create a bold mask, stay hidden, and build your reputation from zero.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: isCompact ? 13 : 14,
                                        height: 1.45,
                                        color: UnhingedColors.textSecondary
                                            .withValues(alpha: 0.96),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              _SectionCard(
                                title: 'Mask Name',
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 13,
                                        ),
                                        decoration: BoxDecoration(
                                          color: UnhingedColors.bgMain
                                              .withValues(alpha: 0.72),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: UnhingedColors.accentPink
                                                .withValues(alpha: 0.20),
                                          ),
                                        ),
                                        child: Text(
                                          _generatedUsername ?? 'Generating...',
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: UnhingedColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    FilledButton.icon(
                                      onPressed: _generateUsername,
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            UnhingedColors.accentPink,
                                        foregroundColor: UnhingedColors.bgMain,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.casino_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Shuffle'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Choose Avatar',
                                trailing: Text(
                                  '${AppConstants.avatarNames.length} options',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: UnhingedColors.textSecondary
                                        .withValues(alpha: 0.9),
                                  ),
                                ),
                                child: GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: crossAxisCount,
                                        crossAxisSpacing: 10,
                                        mainAxisSpacing: 10,
                                      ),
                                  itemCount: AppConstants.avatarNames.length,
                                  itemBuilder: (context, index) {
                                    final avatar =
                                        AppConstants.avatarNames[index];
                                    final isSelected =
                                        _selectedAvatar == avatar;

                                    return GestureDetector(
                                      onTap: () => setState(
                                        () => _selectedAvatar = avatar,
                                      ),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? UnhingedColors.primaryPurple
                                                    .withValues(alpha: 0.16)
                                              : UnhingedColors.bgMain
                                                    .withValues(alpha: 0.72),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? UnhingedColors.primaryPurple
                                                : UnhingedColors.borderColor
                                                      .withValues(alpha: 0.32),
                                            width: isSelected ? 2 : 1,
                                          ),
                                          boxShadow: isSelected
                                              ? [
                                                  BoxShadow(
                                                    color: UnhingedColors
                                                        .primaryPurple
                                                        .withValues(
                                                          alpha: 0.26,
                                                        ),
                                                    blurRadius: 16,
                                                    offset: const Offset(0, 8),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Stack(
                                          children: [
                                            Center(
                                              child: MaskifyAvatarWidget(
                                                avatarId:
                                                    MaskifyAvatars.mapLegacyAvatar(
                                                      avatar,
                                                    ),
                                                size: 43,
                                              ),
                                            ),
                                            if (isSelected)
                                              const Positioned(
                                                top: 6,
                                                right: 6,
                                                child: Icon(
                                                  Icons.verified_rounded,
                                                  size: 16,
                                                  color:
                                                      UnhingedColors.accentPink,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Why it feels different',
                                child: Text(
                                  'You stay anonymous, but your mask carries the identity. Every post, reply, and vote builds the persona you want people to remember.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: UnhingedColors.textSecondary
                                        .withValues(alpha: 0.95),
                                    height: 1.55,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: FilledButton(
                                  onPressed: _isLoading
                                      ? null
                                      : _createCharacter,
                                  style: FilledButton.styleFrom(
                                    backgroundColor:
                                        UnhingedColors.primaryPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                          ),
                                        )
                                      : const Text(
                                          'Enter Maskify',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            UnhingedColors.bgMain.withValues(alpha: 0.56),
            UnhingedColors.bgSurface.withValues(alpha: 0.42),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: UnhingedColors.accentPink.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: UnhingedColors.textPrimary,
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
