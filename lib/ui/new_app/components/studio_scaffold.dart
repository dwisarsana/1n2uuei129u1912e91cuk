import 'package:flutter/material.dart';
import '../theme.dart';

class StudioScaffold extends StatelessWidget {
  final Widget body;
  final Widget? bottomNavigationBar;
  final PreferredSizeWidget? appBar;
  final Widget? drawer;
  final Widget? endDrawer;

  const StudioScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.appBar,
    this.drawer,
    this.endDrawer,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: appBar,
      drawer: drawer,
      endDrawer: endDrawer,
      body: Stack(
        children: [
          // Aurora Background
          Positioned.fill(
            child: CustomPaint(
              painter: _AuroraPainter(),
            ),
          ),
          // Content
          SafeArea(child: body),
        ],
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

class _AuroraPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Top-left teal glow
    final paint1 = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.auroraTeal.withOpacity(0.15),
          Colors.transparent,
        ],
        radius: 0.6,
        center: const Alignment(-0.8, -0.8),
      ).createShader(rect);
    canvas.drawRect(rect, paint1);

    // Bottom-right lavender glow
    final paint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.auroraLavender.withOpacity(0.12),
          Colors.transparent,
        ],
        radius: 0.7,
        center: const Alignment(0.8, 0.6),
      ).createShader(rect);
    canvas.drawRect(rect, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
