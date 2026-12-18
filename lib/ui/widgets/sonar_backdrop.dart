import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../arena_theme.dart';

class SonarBackdrop extends StatelessWidget {
  final Color accent;
  final Widget child;

  const SonarBackdrop({
    super.key,
    this.accent = ArenaTheme.teal,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF07111F),
                  Color(0xFF0C1D35),
                  Color(0xFF081426),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _CartographyPainter(accent: accent),
          ),
        ),
        child,
      ],
    );
  }
}

class _CartographyPainter extends CustomPainter {
  final Color accent;

  const _CartographyPainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..color = accent.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final center = Offset(size.width * 0.85, size.height * 0.14);
    for (var i = 1; i <= 5; i++) {
      canvas.drawCircle(center, i * 68.0, ringPaint);
    }

    final contourPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var row = 0; row < 6; row++) {
      final path = Path();
      final baseY = size.height * (0.22 + row * 0.15);
      path.moveTo(0, baseY);
      for (var x = 0.0; x <= size.width; x += 28) {
        final wave = math.sin((x / 95.0) + row * 1.1) * 14.0;
        path.lineTo(x, baseY + wave);
      }
      canvas.drawPath(path, contourPaint);
    }

    final dotPaint = Paint()..color = accent.withValues(alpha: 0.14);
    for (var i = 0; i < 14; i++) {
      final dx = ((i * 97) % 100) / 100.0 * size.width;
      final dy = ((i * 53 + 19) % 100) / 100.0 * size.height;
      canvas.drawCircle(Offset(dx, dy), (i % 3) + 1.4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CartographyPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
