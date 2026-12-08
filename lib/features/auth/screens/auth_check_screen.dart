import 'dart:math' as math;
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:maskify/core/services/firestore_service.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';

class AuthCheckScreen extends StatefulWidget {
  const AuthCheckScreen({super.key});

  @override
  State<AuthCheckScreen> createState() => _AuthCheckScreenState();
}

class _AuthCheckScreenState extends State<AuthCheckScreen>
    with SingleTickerProviderStateMixin {
  late final FirestoreService _firestoreService;
  late final AnimationController _motionController;

  @override
  void initState() {
    super.initState();
    _firestoreService = FirestoreService.instance;
    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthState();
    });
  }

  @override
  void dispose() {
    _motionController.dispose();
    super.dispose();
  }

  Future<void> _checkAuthState() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
        return;
      }

      final usesEmailPassword = currentUser.providerData.any(
        (provider) => provider.providerId == 'password',
      );

      if (usesEmailPassword && !currentUser.emailVerified) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
        return;
      }

      try {
        final userProfile = await _firestoreService.getUser(currentUser.uid);

        if (!mounted) {
          return;
        }

        if (userProfile == null) {
          Navigator.of(context).pushReplacementNamed('/login');
        } else {
          Navigator.of(context).pushReplacementNamed('/home');
        }
      } catch (_) {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/home');
        }
      }
    } catch (_) {
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const SizedBox.expand(
            child: DecoratedBox(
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
            ),
          ),
          Positioned(
            top: -100,
            left: -80,
            child: _GlowBlob(
              color: UnhingedColors.primaryPurple.withValues(alpha: 0.20),
              size: 240,
            ),
          ),
          Positioned(
            top: 120,
            right: -60,
            child: _GlowBlob(
              color: UnhingedColors.accentPink.withValues(alpha: 0.16),
              size: 200,
            ),
          ),
          Positioned(
            bottom: -110,
            right: 10,
            child: _GlowBlob(
              color: UnhingedColors.secondaryCyan.withValues(alpha: 0.12),
              size: 260,
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: AnimatedBuilder(
                    animation: _motionController,
                    builder: (context, child) {
                      final floatY =
                          math.sin(_motionController.value * math.pi * 2) * 6;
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
                          padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                UnhingedColors.bgSurface.withValues(
                                  alpha: 0.90,
                                ),
                                UnhingedColors.bgSurface.withValues(
                                  alpha: 0.74,
                                ),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: UnhingedColors.accentPink.withValues(
                                alpha: 0.30,
                              ),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.30),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                              BoxShadow(
                                color: UnhingedColors.primaryPurple.withValues(
                                  alpha: 0.10,
                                ),
                                blurRadius: 40,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedBuilder(
                                animation: _motionController,
                                builder: (context, child) {
                                  final scale =
                                      1 + (_motionController.value * 0.04);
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
                                    borderRadius: BorderRadius.circular(28),
                                    boxShadow: [
                                      BoxShadow(
                                        color: UnhingedColors.primaryPurple
                                            .withValues(alpha: 0.35),
                                        blurRadius: 24,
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
                              const SizedBox(height: 18),
                              const Text(
                                'Maskify',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: UnhingedColors.textPrimary,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Authenticating your mask',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                  color: UnhingedColors.accentPink,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'We are verifying your anonymous identity and preparing your feed.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: UnhingedColors.textSecondary
                                      .withValues(alpha: 0.95),
                                ),
                              ),
                              const SizedBox(height: 24),
                              _LoadingRail(animation: _motionController),
                              const SizedBox(height: 18),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      UnhingedColors.bgMain.withValues(
                                        alpha: 0.58,
                                      ),
                                      UnhingedColors.bgSurface.withValues(
                                        alpha: 0.42,
                                      ),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: UnhingedColors.accentPink.withValues(
                                      alpha: 0.18,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              UnhingedColors.accentPink,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Starting app...',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: UnhingedColors.textPrimary
                                            .withValues(alpha: 0.92),
                                      ),
                                    ),
                                  ],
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

class _LoadingRail extends StatelessWidget {
  const _LoadingRail({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = animation.value;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final delay = index * 0.18;
            final offset = (value + delay) % 1.0;
            final wave = math.sin(offset * math.pi * 2).abs();
            final scale = 0.85 + (wave * 0.25);
            final opacity = 0.35 + (wave * 0.65);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: UnhingedColors.accentPink.withValues(alpha: opacity),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
