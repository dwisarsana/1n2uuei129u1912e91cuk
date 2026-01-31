// lib/ui/splash_toys.dart — Gentlemen Neon Splash
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinish;
  const SplashScreen({Key? key, required this.onFinish}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _scaleCtrl;
  late final Animation<double> _scaleIn;
  late final AnimationController _spinCtrl;   // crest ring
  late final AnimationController _fadeCtrl;   // staged fades

  // Neon palette (consistent with app)
  static const _bg = Color(0xFF0A0E14);
  static const _panel = Color(0xFF121826);
  static const _accent = Color(0xFF00E7F2);
  static const _secondary = Color(0xFF8A5CF6);

  @override
  void initState() {
    super.initState();

    // Gentle status bar
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));

    _scaleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _scaleIn   = CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeOutBack);

    _spinCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))..repeat();
    _fadeCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();

    // Stay just long enough to feel premium
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) widget.onFinish();
    });
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    _spinCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // Subtle neon backdrop
          Positioned.fill(child: _NeonBackdrop()),

          // Centerpiece
          Center(
            child: ScaleTransition(
              scale: _scaleIn,
              child: _glassCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Crest + rotating ring
                    SizedBox(
                      width: 168,
                      height: 168,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _spinCtrl,
                            builder: (_, __) => Transform.rotate(
                              angle: _spinCtrl.value * math.pi * 2,
                              child: CustomPaint(
                                size: const Size(168, 168),
                                painter: _NeonRingPainter(
                                  strokeWidth: 5.5,
                                  accent: _accent,
                                  secondary: _secondary,
                                ),
                              ),
                            ),
                          ),
                          _MonogramTile(
                            size: 112,
                            panel: _panel,
                            fallbackIcon: CupertinoIcons.car_fill,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Title — refined serif for a “gentleman” tone
                    FadeTransition(
                      opacity: _fadeCtrl.drive(CurveTween(curve: const Interval(.15, .85, curve: Curves.easeOut))),
                      child: ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          colors: [_accent, _secondary],
                        ).createShader(r),
                        child: Text(
                          'AI Supercar',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cinzel(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 26,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),

                    // Signature underline
                    const SizedBox(height: 6),
                    const _SignatureUnderline(colorA: _accent, colorB: _secondary),

                    const SizedBox(height: 8),
                    FadeTransition(
                      opacity: _fadeCtrl.drive(CurveTween(curve: const Interval(.35, 1.0, curve: Curves.easeOut))),
                      child: Text(
                        'Turn any car photo into a photorealistic supercar render with next-gen AI. Pick an image, choose a vibe (neon night, luxury studio, track day, rainy street, retro film, and more), and watch your ride become a magazine-ready poster with realistic lighting, paint, and reflections.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          height: 1.35,
                          letterSpacing: .2,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),
                    // Discreet progress bar
                    const _ShimmerBar(accent: _accent, secondary: _secondary),

                    const SizedBox(height: 10),
                    // Gentle byline
                    FadeTransition(
                      opacity: _fadeCtrl.drive(CurveTween(curve: const Interval(.55, 1.0))),
                      child: Text(
                        'Crafted with care',
                        style: GoogleFonts.poppins(
                          color: Colors.white38,
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                          letterSpacing: .6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Glassmorphism card
  Widget _glassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          decoration: BoxDecoration(
            color: _panel.withOpacity(.62),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(.08)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.34),
                blurRadius: 28,
                offset: const Offset(0, 14),
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Monogram / logo tile with graceful fallback
class _MonogramTile extends StatelessWidget {
  final double size;
  final Color panel;
  final IconData fallbackIcon;

  const _MonogramTile({
    required this.size,
    required this.panel,
    required this.fallbackIcon,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.03),
          border: Border.all(color: Colors.white.withOpacity(.06)),
        ),
        child: Image.asset(
          'assets/splash.png',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            fallbackIcon,
            color: Colors.white.withOpacity(.85),
            size: size * 0.42,
          ),
        ),
      ),
    );
  }
}

/// Elegant underline accent
class _SignatureUnderline extends StatelessWidget {
  final Color colorA;
  final Color colorB;
  const _SignatureUnderline({required this.colorA, required this.colorB});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      height: 6,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(colors: [colorA.withOpacity(.75), colorB.withOpacity(.75)]),
          boxShadow: [
            BoxShadow(color: colorA.withOpacity(.35), blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
      ),
    );
  }
}

/// Neon ring painter
class _NeonRingPainter extends CustomPainter {
  final double strokeWidth;
  final Color accent;
  final Color secondary;
  const _NeonRingPainter({
    required this.strokeWidth,
    required this.accent,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2 - strokeWidth;

    // Base circle (very faint)
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = Colors.white.withOpacity(.06);
    canvas.drawCircle(center, radius, base);

    // Sweep gradient arc with gentle gap
    final shader = SweepGradient(
      colors: [
        accent.withOpacity(0.00),
        accent.withOpacity(0.95),
        secondary.withOpacity(0.95),
        accent.withOpacity(0.95),
        accent.withOpacity(0.00),
      ],
      stops: const [0.00, 0.25, 0.50, 0.75, 1.00],
    ).createShader(rect);

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..shader = shader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth
      ..shader = shader;

    final start = -math.pi / 2;        // 12 o’clock
    final sweep = math.pi * 1.55;      // tasteful gap

    final rectArc = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rectArc, start, sweep, false, glow);
    canvas.drawArc(rectArc, start, sweep, false, arc);
  }

  @override
  bool shouldRepaint(covariant _NeonRingPainter oldDelegate) => false;
}

/// Subtle neon backdrop
class _NeonBackdrop extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _BackdropPainter());
  }
}

class _BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Base dark gradient
    final bg = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0A0E14), Color(0xFF10131B)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Soft corner glows (blend)
    final p = Paint()..blendMode = BlendMode.plus;

    p.shader = const RadialGradient(
      colors: [Color(0x3D8A5CF6), Colors.transparent],
      radius: 0.75,
      center: Alignment(-.85, -.9),
    ).createShader(rect);
    canvas.drawRect(rect, p);

    p.shader = const RadialGradient(
      colors: [Color(0x3000E7F2), Colors.transparent],
      radius: 0.85,
      center: Alignment(.9, .85),
    ).createShader(rect);
    canvas.drawRect(rect, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Discreet shimmer progress bar (no extra package)
class _ShimmerBar extends StatefulWidget {
  final Color accent;
  final Color secondary;
  const _ShimmerBar({required this.accent, required this.secondary});

  @override
  State<_ShimmerBar> createState() => _ShimmerBarState();
}

class _ShimmerBarState extends State<_ShimmerBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const width = 200.0;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        return ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Stack(
            children: [
              Container(
                width: width,
                height: 6,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      widget.accent.withOpacity(.20),
                      Colors.white.withOpacity(.05),
                    ],
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset((t * 2 - 1) * width, 0),
                child: Container(
                  width: 72,
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        widget.accent.withOpacity(.0),
                        widget.accent.withOpacity(.85),
                        widget.secondary.withOpacity(.85),
                        widget.accent.withOpacity(.0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
