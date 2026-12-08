import 'package:flutter/material.dart';
import 'package:maskify/core/theme/unhinged_colors.dart';
import 'dart:math' as math;

// ─────────────────────────────────────────────
//  STEP 1: Avatar registry
//  Use these IDs exactly in your existing code
// ─────────────────────────────────────────────
class MaskifyAvatars {
  static const List<(String, String)> all = [
    ('ghost', 'Ghost'),
    ('ninja', 'Ninja'),
    ('hacker', 'Hacker'),
    ('raven', 'Raven'),
    ('glitch', 'Glitch'),
    ('plague', 'Plague'),
    ('venom', 'Venom'),
    ('oni', 'Oni'),
    ('mirror', 'Mirror'),
    ('jester', 'Jester'),
    ('anon', 'Anon'),
    ('cipher', 'Cipher'),
  ];

  /// Maps legacy avatar strings (avatar1.png, avatar_1) to new painter IDs
  static String mapLegacyAvatar(String input) {
    final clean = input.replaceAll(RegExp(r'\.png$'), '').replaceAll('_', '');
    final modernIds = all.map((entry) => entry.$1).toSet();
    if (modernIds.contains(clean)) {
      return clean;
    }
    if (clean.startsWith('avatar')) {
      final numStr = clean.substring(6);
      final num = int.tryParse(numStr) ?? 1;
      final mappings = <String>[
        'ghost',
        'ninja',
        'hacker',
        'raven',
        'glitch',
        'plague',
        'venom',
        'oni',
        'mirror',
        'jester',
        'anon',
        'cipher',
      ];
      return mappings[(num - 1).clamp(0, mappings.length - 1)];
    }
    return 'ghost';
  }

  /// Returns the correct CustomPainter for a given avatar id
  static CustomPainter painterFor(String id) {
    switch (id) {
      case 'ghost':
        return GhostAvatarPainter();
      case 'ninja':
        return NinjaAvatarPainter();
      case 'hacker':
        return HackerAvatarPainter();
      case 'raven':
        return RavenAvatarPainter();
      case 'glitch':
        return GlitchAvatarPainter();
      case 'plague':
        return PlagueAvatarPainter();
      case 'venom':
        return VenomAvatarPainter();
      case 'oni':
        return OniAvatarPainter();
      case 'mirror':
        return MirrorAvatarPainter();
      case 'jester':
        return JesterAvatarPainter();
      case 'anon':
        return AnonAvatarPainter();
      case 'cipher':
        return CipherAvatarPainter();
      default:
        return GhostAvatarPainter();
    }
  }
}

// ─────────────────────────────────────────────
//  STEP 2: Drop-in avatar widget
//  Wrap any painter in a fixed-size canvas
// ─────────────────────────────────────────────
class MaskifyAvatarWidget extends StatelessWidget {
  final String avatarId;
  final double size;

  const MaskifyAvatarWidget({
    super.key,
    required this.avatarId,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: MaskifyAvatars.painterFor(avatarId)),
    );
  }
}

// ─────────────────────────────────────────────
//  STEP 3: Updated AvatarSelectorWidget
//  Swap emoji Text() → MaskifyAvatarWidget()
// ─────────────────────────────────────────────
class AvatarSelectorWidget extends StatelessWidget {
  final String selectedAvatar;
  final Function(String) onAvatarChanged;

  const AvatarSelectorWidget({
    super.key,
    required this.selectedAvatar,
    required this.onAvatarChanged,
  });

  @override
  Widget build(BuildContext context) {
    final avatars = MaskifyAvatars.all;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1,
      ),
      itemCount: avatars.length,
      itemBuilder: (context, index) {
        final (id, label) = avatars[index];
        final isSelected = selectedAvatar == id;

        return GestureDetector(
          onTap: () => onAvatarChanged(id),
          child: AnimatedScale(
            scale: isSelected ? 1.05 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        colors: [
                          UnhingedColors.primaryPurple.withValues(alpha: 0.95),
                          UnhingedColors.accentPink.withValues(alpha: 0.9),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : LinearGradient(
                        colors: [Colors.grey[800]!, Colors.grey[900]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? UnhingedColors.primaryPurple
                      : Colors.transparent,
                  width: 3,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: UnhingedColors.primaryPurple.withValues(
                            alpha: 0.5,
                          ),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ✅ CustomPainter avatar replaces emoji
                  MaskifyAvatarWidget(avatarId: id, size: 72),
                  const SizedBox(height: 8),

                  // Label
                  Text(
                    label,
                    style: TextStyle(
                      color: isSelected
                          ? UnhingedColors.bgMain
                          : Colors.grey[400],
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),

                  // Check mark
                  if (isSelected)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.check,
                          color: UnhingedColors.primaryPurple,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═════════════════════════════════════════════
//  PAINTERS — one per avatar
//  All painters use a 100×100 logical canvas
// ═════════════════════════════════════════════

// ── 1. Ghost ──────────────────────────────────
class GhostAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final bg = Paint()..color = const Color(0xFFEEEDFE);
    canvas.drawCircle(Offset(50 * s, 50 * s), 50 * s, bg);

    final body = Paint()..color = const Color(0xFF534AB7);
    // ghost body
    final path = Path()
      ..moveTo(25 * s, 60 * s)
      ..quadraticBezierTo(25 * s, 25 * s, 50 * s, 25 * s)
      ..quadraticBezierTo(75 * s, 25 * s, 75 * s, 60 * s)
      ..lineTo(75 * s, 80 * s)
      ..quadraticBezierTo(68 * s, 72 * s, 62 * s, 80 * s)
      ..quadraticBezierTo(56 * s, 72 * s, 50 * s, 80 * s)
      ..quadraticBezierTo(44 * s, 72 * s, 38 * s, 80 * s)
      ..quadraticBezierTo(32 * s, 72 * s, 25 * s, 80 * s)
      ..close();
    canvas.drawPath(path, body);

    // eyes
    final eyeWhite = Paint()..color = Colors.white;
    final eyeDark = Paint()..color = const Color(0xFF26215C);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(40 * s, 50 * s),
        width: 14 * s,
        height: 14 * s,
      ),
      eyeWhite,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(60 * s, 50 * s),
        width: 14 * s,
        height: 14 * s,
      ),
      eyeWhite,
    );
    canvas.drawCircle(Offset(42 * s, 52 * s), 5 * s, eyeDark);
    canvas.drawCircle(Offset(62 * s, 52 * s), 5 * s, eyeDark);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 2. Ninja ──────────────────────────────────
class NinjaAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFE1F5EE),
    );

    final dark = Paint()..color = const Color(0xFF0F6E56);
    final darker = Paint()..color = const Color(0xFF04342C);
    final accent = Paint()..color = const Color(0xFF9FE1CB);

    // face
    canvas.drawCircle(Offset(50 * s, 52 * s), 28 * s, dark);
    // headband
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(22 * s, 28 * s, 56 * s, 10 * s),
        Radius.circular(5 * s),
      ),
      darker,
    );
    // eye mask
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(22 * s, 40 * s, 56 * s, 18 * s),
        Radius.circular(9 * s),
      ),
      darker,
    );

    // eyes
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(38 * s, 49 * s),
        width: 14 * s,
        height: 10 * s,
      ),
      accent,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(62 * s, 49 * s),
        width: 14 * s,
        height: 10 * s,
      ),
      accent,
    );
    canvas.drawCircle(Offset(38 * s, 49 * s), 4 * s, darker);
    canvas.drawCircle(Offset(62 * s, 49 * s), 4 * s, darker);

    // mouth wrap
    final mouth = Paint()
      ..color = const Color(0xFF9FE1CB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(35 * s, 65 * s), Offset(65 * s, 65 * s), mouth);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 3. Hacker ─────────────────────────────────
class HackerAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFE6F1FB),
    );

    final hood = Paint()..color = const Color(0xFF0C447C);
    final visor = Paint()..color = const Color(0xFF378ADD);
    final scan = Paint()..color = Colors.white.withValues(alpha: 0.5);

    // hoodie body
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 78 * s),
        width: 70 * s,
        height: 44 * s,
      ),
      hood,
    );
    canvas.drawCircle(Offset(50 * s, 50 * s), 26 * s, hood);

    // visor
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(26 * s, 38 * s, 48 * s, 22 * s),
        Radius.circular(5 * s),
      ),
      visor,
    );

    // scan line
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(26 * s, 47 * s, 48 * s, 4 * s),
        Radius.circular(2 * s),
      ),
      scan,
    );

    // code text  </> drawn as shapes
    final codePaint = Paint()
      ..color = const Color(0xFF042C53)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s
      ..strokeCap = StrokeCap.round;
    // <
    canvas.drawLine(Offset(38 * s, 45 * s), Offset(34 * s, 49 * s), codePaint);
    canvas.drawLine(Offset(34 * s, 49 * s), Offset(38 * s, 53 * s), codePaint);
    // >
    canvas.drawLine(Offset(62 * s, 45 * s), Offset(66 * s, 49 * s), codePaint);
    canvas.drawLine(Offset(66 * s, 49 * s), Offset(62 * s, 53 * s), codePaint);
    // /
    canvas.drawLine(Offset(53 * s, 45 * s), Offset(47 * s, 53 * s), codePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 4. Raven ──────────────────────────────────
class RavenAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFFBEAF0),
    );

    final dark = Paint()..color = const Color(0xFF72243E);
    final mid = Paint()..color = const Color(0xFF993556);
    final light = Paint()..color = const Color(0xFFD4537E);

    void feather(double cx, double cy, double angle, Color c) {
      canvas.save();
      canvas.translate(cx * s, cy * s);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 14 * s, height: 28 * s),
        Paint()..color = c,
      );
      canvas.restore();
    }

    feather(22, 36, -0.6, mid.color);
    feather(14, 30, -0.9, light.color);
    feather(78, 36, 0.6, mid.color);
    feather(86, 30, 0.9, light.color);

    // mask base
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 50 * s),
        width: 60 * s,
        height: 44 * s,
      ),
      dark,
    );

    // eye cutouts
    final eyeBg = Paint()..color = const Color(0xFFFBEAF0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(36 * s, 48 * s),
        width: 20 * s,
        height: 16 * s,
      ),
      eyeBg,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(64 * s, 48 * s),
        width: 20 * s,
        height: 16 * s,
      ),
      eyeBg,
    );

    // pupils
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(36 * s, 48 * s),
        width: 12 * s,
        height: 10 * s,
      ),
      Paint()..color = const Color(0xFF4B1528),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(64 * s, 48 * s),
        width: 12 * s,
        height: 10 * s,
      ),
      Paint()..color = const Color(0xFF4B1528),
    );

    // beak
    final beak = Path()
      ..moveTo(50 * s, 58 * s)
      ..lineTo(44 * s, 70 * s)
      ..lineTo(56 * s, 70 * s)
      ..close();
    canvas.drawPath(beak, dark);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 5. Glitch ─────────────────────────────────
class GlitchAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFFAEEDA),
    );

    canvas.drawCircle(
      Offset(50 * s, 52 * s),
      28 * s,
      Paint()..color = const Color(0xFF633806),
    );

    // glitch bars
    final bars = [(28.0, 42.0, 0.7), (28.0, 50.0, 0.5), (28.0, 57.0, 0.6)];
    for (final (y, _, op) in bars) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(28 * s, y * s, 48 * s, 5 * s),
          Radius.circular(1 * s),
        ),
        Paint()..color = const Color(0xFFF472B6).withValues(alpha: op),
      );
    }

    // left eye box
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(28 * s, 41 * s, 20 * s, 14 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFF412402),
    );
    canvas.drawCircle(
      Offset(38 * s, 48 * s),
      5 * s,
      Paint()..color = const Color(0xFFF472B6),
    );
    canvas.drawCircle(
      Offset(38 * s, 48 * s),
      2.5 * s,
      Paint()..color = const Color(0xFF412402),
    );

    // right eye box (offset for glitch)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(55 * s, 45 * s, 20 * s, 14 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFF412402),
    );
    canvas.drawCircle(
      Offset(65 * s, 52 * s),
      5 * s,
      Paint()..color = const Color(0xFFF472B6),
    );
    canvas.drawCircle(
      Offset(65 * s, 52 * s),
      2.5 * s,
      Paint()..color = const Color(0xFF412402),
    );

    // segmented mouth
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(36 * s, 66 * s, 32 * s, 6 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFF412402),
    );
    for (double x = 38; x < 66; x += 7) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x * s, 67 * s, 4 * s, 4 * s),
          Radius.circular(1 * s),
        ),
        Paint()..color = const Color(0xFFF472B6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 6. Plague ─────────────────────────────────
class PlagueAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFEAF3DE),
    );

    final dark = Paint()..color = const Color(0xFF27500A);
    final mid = Paint()..color = const Color(0xFF3B6D11);

    // hat brim
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(18 * s, 36 * s, 64 * s, 8 * s),
        Radius.circular(4 * s),
      ),
      mid,
    );
    // hat top
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(28 * s, 8 * s, 44 * s, 30 * s),
        Radius.circular(5 * s),
      ),
      dark,
    );
    // face
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(30 * s, 42 * s, 40 * s, 40 * s),
        Radius.circular(8 * s),
      ),
      dark,
    );
    // beak
    final beak = Path()
      ..moveTo(38 * s, 62 * s)
      ..lineTo(62 * s, 62 * s)
      ..lineTo(50 * s, 84 * s)
      ..close();
    canvas.drawPath(beak, mid);

    // goggles
    final goggleFill = Paint()
      ..color = const Color(0xFF97C459).withValues(alpha: 0.4);
    final goggleStroke = Paint()
      ..color = const Color(0xFF97C459)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * s;
    canvas.drawCircle(Offset(40 * s, 52 * s), 9 * s, goggleFill);
    canvas.drawCircle(Offset(40 * s, 52 * s), 9 * s, goggleStroke);
    canvas.drawCircle(Offset(60 * s, 52 * s), 9 * s, goggleFill);
    canvas.drawCircle(Offset(60 * s, 52 * s), 9 * s, goggleStroke);
    // goggle bridge
    canvas.drawLine(
      Offset(49 * s, 52 * s),
      Offset(51 * s, 52 * s),
      goggleStroke,
    );
    // pupils
    canvas.drawCircle(
      Offset(40 * s, 52 * s),
      4 * s,
      Paint()..color = const Color(0xFF173404),
    );
    canvas.drawCircle(
      Offset(60 * s, 52 * s),
      4 * s,
      Paint()..color = const Color(0xFF173404),
    );
    // shine
    canvas.drawCircle(
      Offset(42 * s, 50 * s),
      1.5 * s,
      Paint()..color = const Color(0xFFC0DD97).withValues(alpha: 0.8),
    );
    canvas.drawCircle(
      Offset(62 * s, 50 * s),
      1.5 * s,
      Paint()..color = const Color(0xFFC0DD97).withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 7. Venom ──────────────────────────────────
class VenomAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFF1EFE8),
    );

    // dark head
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 50 * s),
        width: 60 * s,
        height: 64 * s,
      ),
      Paint()..color = const Color(0xFF2C2C2A),
    );

    // white eyes (angular)
    void angularEye(double cx, double cy, double angle) {
      canvas.save();
      canvas.translate(cx * s, cy * s);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 24 * s, height: 16 * s),
        Paint()..color = Colors.white,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 14 * s, height: 10 * s),
        Paint()..color = const Color(0xFF2C2C2A),
      );
      canvas.restore();
    }

    angularEye(38, 42, -0.15);
    angularEye(62, 42, 0.15);

    // grin
    final grin = Path()
      ..moveTo(24 * s, 64 * s)
      ..quadraticBezierTo(50 * s, 84 * s, 76 * s, 64 * s)
      ..lineTo(76 * s, 72 * s)
      ..quadraticBezierTo(50 * s, 94 * s, 24 * s, 72 * s)
      ..close();
    canvas.drawPath(grin, Paint()..color = const Color(0xFF2C2C2A));
    canvas.drawPath(
      grin,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * s,
    );

    // teeth
    final tooth = Paint()..color = Colors.white;
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH((30 + i * 11) * s, 67 * s, 8 * s, 10 * s),
          Radius.circular(1 * s),
        ),
        tooth,
      );
    }
    // tongue
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 82 * s),
        width: 14 * s,
        height: 8 * s,
      ),
      Paint()..color = const Color(0xFFD85A30),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 8. Oni ────────────────────────────────────
class OniAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFFCEBEB),
    );

    final red = Paint()..color = const Color(0xFFA32D2D);
    final dark = Paint()..color = const Color(0xFF791F1F);

    // horns
    final lHorn = Path()
      ..moveTo(38 * s, 34 * s)
      ..lineTo(28 * s, 8 * s)
      ..lineTo(50 * s, 30 * s)
      ..close();
    final rHorn = Path()
      ..moveTo(62 * s, 34 * s)
      ..lineTo(72 * s, 8 * s)
      ..lineTo(50 * s, 30 * s)
      ..close();
    canvas.drawPath(lHorn, dark);
    canvas.drawPath(rHorn, dark);

    // face
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 58 * s),
        width: 58 * s,
        height: 54 * s,
      ),
      red,
    );

    // angry brows
    final browPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round;
    final lBrow = Path()
      ..moveTo(26 * s, 44 * s)
      ..quadraticBezierTo(38 * s, 36 * s, 46 * s, 44 * s);
    final rBrow = Path()
      ..moveTo(54 * s, 44 * s)
      ..quadraticBezierTo(62 * s, 36 * s, 74 * s, 44 * s);
    canvas.drawPath(lBrow, browPaint);
    canvas.drawPath(rBrow, browPaint);

    // eyes
    canvas.drawCircle(
      Offset(38 * s, 54 * s),
      9 * s,
      Paint()..color = const Color(0xFFF472B6),
    );
    canvas.drawCircle(
      Offset(62 * s, 54 * s),
      9 * s,
      Paint()..color = const Color(0xFFF472B6),
    );
    canvas.drawCircle(
      Offset(38 * s, 54 * s),
      5 * s,
      Paint()..color = const Color(0xFF501313),
    );
    canvas.drawCircle(
      Offset(62 * s, 54 * s),
      5 * s,
      Paint()..color = const Color(0xFF501313),
    );

    // nose ring
    final nosePaint = Paint()
      ..color = const Color(0xFFF472B6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(50 * s, 67 * s),
        width: 12 * s,
        height: 8 * s,
      ),
      0,
      math.pi,
      false,
      nosePaint,
    );

    // fangs
    final fang = Paint()..color = Colors.white;
    final lFang = Path()
      ..moveTo(40 * s, 76 * s)
      ..lineTo(36 * s, 88 * s)
      ..lineTo(44 * s, 88 * s)
      ..close();
    final rFang = Path()
      ..moveTo(60 * s, 76 * s)
      ..lineTo(56 * s, 88 * s)
      ..lineTo(64 * s, 88 * s)
      ..close();
    canvas.drawPath(lFang, fang);
    canvas.drawPath(rFang, fang);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 9. Mirror ─────────────────────────────────
class MirrorAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFEEEDFE),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 52 * s),
        width: 56 * s,
        height: 58 * s,
      ),
      Paint()..color = const Color(0xFF3C3489),
    );

    // left panel
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, 50 * s, 100 * s));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(38 * s, 52 * s),
        width: 38 * s,
        height: 46 * s,
      ),
      Paint()..color = const Color(0xFF7F77DD).withValues(alpha: 0.6),
    );
    canvas.restore();

    // right panel
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(50 * s, 0, 50 * s, 100 * s));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(62 * s, 52 * s),
        width: 38 * s,
        height: 46 * s,
      ),
      Paint()..color = const Color(0xFF7F77DD).withValues(alpha: 0.6),
    );
    canvas.restore();

    // dividing line
    canvas.drawLine(
      Offset(50 * s, 22 * s),
      Offset(50 * s, 80 * s),
      Paint()
        ..color = const Color(0xFFCECBF6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s
        ..strokeCap = StrokeCap.round,
    );

    // reflection lines
    for (double y = 42; y <= 66; y += 8) {
      canvas.drawLine(
        Offset(26 * s, (y - 4) * s),
        Offset(48 * s, y * s),
        Paint()
          ..color = const Color(0xFFCECBF6).withValues(alpha: 0.7)
          ..strokeWidth = 1 * s,
      );
      canvas.drawLine(
        Offset(74 * s, (y - 4) * s),
        Offset(52 * s, y * s),
        Paint()
          ..color = const Color(0xFFCECBF6).withValues(alpha: 0.7)
          ..strokeWidth = 1 * s,
      );
    }

    // mouth line
    canvas.drawLine(
      Offset(38 * s, 73 * s),
      Offset(62 * s, 73 * s),
      Paint()
        ..color = const Color(0xFFCECBF6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 10. Jester ────────────────────────────────
class JesterAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFFBEAF0),
    );

    // hat left
    final lHat = Path()
      ..moveTo(50 * s, 24 * s)
      ..lineTo(22 * s, 46 * s)
      ..lineTo(46 * s, 46 * s)
      ..close();
    canvas.drawPath(lHat, Paint()..color = const Color(0xFF993556));
    canvas.drawCircle(
      Offset(20 * s, 42 * s),
      7 * s,
      Paint()..color = const Color(0xFFF472B6),
    );

    // hat right
    final rHat = Path()
      ..moveTo(50 * s, 24 * s)
      ..lineTo(78 * s, 46 * s)
      ..lineTo(54 * s, 46 * s)
      ..close();
    canvas.drawPath(rHat, Paint()..color = const Color(0xFF7F77DD));
    canvas.drawCircle(
      Offset(80 * s, 42 * s),
      7 * s,
      Paint()..color = const Color(0xFF9FE1CB),
    );

    // face
    canvas.drawCircle(
      Offset(50 * s, 62 * s),
      26 * s,
      Paint()..color = const Color(0xFFF472B6),
    );

    // left half mask
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, 50 * s, 100 * s));
    canvas.drawCircle(
      Offset(50 * s, 62 * s),
      26 * s,
      Paint()..color = const Color(0xFFD4537E).withValues(alpha: 0.7),
    );
    canvas.restore();

    // left diamond eye
    final dPath = Path()
      ..moveTo(38 * s, 54 * s)
      ..lineTo(32 * s, 62 * s)
      ..lineTo(38 * s, 70 * s)
      ..lineTo(44 * s, 62 * s)
      ..close();
    canvas.drawPath(dPath, Paint()..color = Colors.white);
    canvas.drawPath(
      dPath
        ..reset()
        ..moveTo(38 * s, 56 * s)
        ..lineTo(33 * s, 62 * s)
        ..lineTo(38 * s, 68 * s)
        ..lineTo(43 * s, 62 * s)
        ..close(),
      Paint()..color = const Color(0xFF72243E),
    );

    // right round eye
    canvas.drawCircle(
      Offset(62 * s, 62 * s),
      9 * s,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(62 * s, 62 * s),
      6 * s,
      Paint()..color = const Color(0xFF3C3489),
    );
    canvas.drawCircle(
      Offset(60 * s, 60 * s),
      2 * s,
      Paint()..color = Colors.white.withValues(alpha: 0.6),
    );

    // smile
    final smile = Paint()
      ..color = const Color(0xFF72243E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(50 * s, 70 * s),
        width: 36 * s,
        height: 20 * s,
      ),
      0,
      math.pi,
      false,
      smile,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 11. Anon ──────────────────────────────────
class AnonAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFE6F1FB),
    );

    // white mask
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 56 * s),
        width: 58 * s,
        height: 56 * s,
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(50 * s, 56 * s),
        width: 58 * s,
        height: 56 * s,
      ),
      Paint()
        ..color = const Color(0xFFB5D4F4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s,
    );

    // rosy cheeks
    canvas.drawCircle(
      Offset(34 * s, 64 * s),
      9 * s,
      Paint()..color = const Color(0xFFF7C1C1).withValues(alpha: 0.6),
    );
    canvas.drawCircle(
      Offset(66 * s, 64 * s),
      9 * s,
      Paint()..color = const Color(0xFFF7C1C1).withValues(alpha: 0.6),
    );

    final dark = Paint()..color = const Color(0xFF2C2C2A);

    // brows
    final bPaint = Paint()
      ..color = const Color(0xFF2C2C2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(38 * s, 46 * s),
        width: 24 * s,
        height: 14 * s,
      ),
      math.pi + 0.4,
      math.pi * 0.7,
      false,
      bPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(62 * s, 46 * s),
        width: 24 * s,
        height: 14 * s,
      ),
      -0.4,
      -(math.pi * 0.7),
      false,
      bPaint,
    );

    // eyes
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(38 * s, 54 * s),
        width: 16 * s,
        height: 14 * s,
      ),
      dark,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(62 * s, 54 * s),
        width: 16 * s,
        height: 14 * s,
      ),
      dark,
    );
    canvas.drawCircle(
      Offset(40 * s, 52 * s),
      2.5 * s,
      Paint()..color = Colors.white.withValues(alpha: 0.4),
    );
    canvas.drawCircle(
      Offset(64 * s, 52 * s),
      2.5 * s,
      Paint()..color = Colors.white.withValues(alpha: 0.4),
    );

    // mustache
    final mPaint = Paint()
      ..color = const Color(0xFF2C2C2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(40 * s, 70 * s),
        width: 20 * s,
        height: 10 * s,
      ),
      0,
      -math.pi,
      false,
      mPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(60 * s, 70 * s),
        width: 20 * s,
        height: 10 * s,
      ),
      math.pi,
      -math.pi,
      false,
      mPaint,
    );

    // smile
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(50 * s, 72 * s),
        width: 28 * s,
        height: 14 * s,
      ),
      0,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFF2C2C2A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── 12. Cipher ────────────────────────────────
class CipherAvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.drawCircle(
      Offset(50 * s, 50 * s),
      50 * s,
      Paint()..color = const Color(0xFFE1F5EE),
    );

    canvas.drawCircle(
      Offset(50 * s, 52 * s),
      28 * s,
      Paint()..color = const Color(0xFF04342C),
    );

    final accent = const Color(0xFF9FE1CB);
    final mid = const Color(0xFF5DCAA5);

    // terminal eye left
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(28 * s, 42 * s, 18 * s, 14 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFF0F6E56),
    );
    // terminal eye right
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(54 * s, 42 * s, 18 * s, 14 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFF0F6E56),
    );

    // cursor underscore in each eye
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(30 * s, 51 * s, 8 * s, 2.5 * s),
        Radius.circular(1 * s),
      ),
      Paint()..color = accent,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(56 * s, 51 * s, 8 * s, 2.5 * s),
        Radius.circular(1 * s),
      ),
      Paint()..color = accent,
    );

    // binary bits around face
    final bitPaint = Paint()..color = const Color(0xFF1D9E75);
    void bit(double x, double y) =>
        canvas.drawCircle(Offset(x * s, y * s), 2 * s, bitPaint);
    for (final (x, y) in [
      (26.0, 36.0),
      (32.0, 28.0),
      (42.0, 24.0),
      (58.0, 24.0),
      (68.0, 28.0),
      (74.0, 36.0),
      (74.0, 68.0),
      (68.0, 76.0),
      (32.0, 76.0),
      (26.0, 68.0),
    ]) {
      bit(x, y);
    }

    // mouth led bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(34 * s, 66 * s, 32 * s, 7 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFF0F6E56),
    );
    // led segments
    for (int i = 0; i < 5; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH((36 + i * 6) * s, 67.5 * s, 4 * s, 4 * s),
          Radius.circular(1 * s),
        ),
        Paint()..color = i.isEven ? accent : mid,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
