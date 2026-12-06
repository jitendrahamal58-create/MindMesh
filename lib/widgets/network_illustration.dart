import 'dart:math';
import 'package:flutter/material.dart';

class NetworkConstellationPainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;
  final double animationValue;

  NetworkConstellationPainter({
    this.primaryColor = const Color(0xFF6558F5),
    this.secondaryColor = const Color(0xFF22B8A7),
    this.animationValue = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rand = Random(42);
    final List<Offset> basePoints = [];

    for (int i = 0; i < 22; i++) {
      basePoints.add(Offset(
        rand.nextDouble() * size.width,
        rand.nextDouble() * size.height,
      ));
    }

    final List<Offset> animatedPoints = [];
    for (int i = 0; i < basePoints.length; i++) {
      final p = basePoints[i];
      final dx = sin(animationValue * 2 * pi + i) * 6.0;
      final dy = cos(animationValue * 2 * pi + i * 2) * 6.0;
      animatedPoints.add(Offset((p.dx + dx).clamp(0, size.width), (p.dy + dy).clamp(0, size.height)));
    }

    final linePaint = Paint()
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < animatedPoints.length; i++) {
      for (int j = i + 1; j < animatedPoints.length; j++) {
        final dist = (animatedPoints[i] - animatedPoints[j]).distance;
        final maxDist = size.width * 0.35;
        if (dist < maxDist) {
          final opacity = ((1.0 - (dist / maxDist)) * 0.35).clamp(0.04, 0.35);
          linePaint.color = (i % 2 == 0 ? primaryColor : secondaryColor).withValues(alpha: opacity);
          canvas.drawLine(animatedPoints[i], animatedPoints[j], linePaint);
        }
      }
    }

    final nodePaint = Paint()..style = PaintingStyle.fill;
    final glowPaint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < animatedPoints.length; i++) {
      final p = animatedPoints[i];
      final isAccent = i % 3 == 0;
      final color = isAccent ? secondaryColor : primaryColor;
      final pulseRadius = 8.0 + sin(animationValue * 2 * pi + i) * 3.0;

      glowPaint.color = color.withValues(alpha: 0.22);
      canvas.drawCircle(p, pulseRadius, glowPaint);

      nodePaint.color = color.withValues(alpha: 0.95);
      canvas.drawCircle(p, 3.5, nodePaint);
    }
  }

  @override
  bool shouldRepaint(covariant NetworkConstellationPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}

class MindMeshNetworkGraphic extends StatefulWidget {
  final double height;
  const MindMeshNetworkGraphic({super.key, this.height = 160});

  @override
  State<MindMeshNetworkGraphic> createState() => _MindMeshNetworkGraphicState();
}

class _MindMeshNetworkGraphicState extends State<MindMeshNetworkGraphic> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return SizedBox(
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(
            painter: NetworkConstellationPainter(
              animationValue: _controller.value,
            ),
          ),
        );
      },
    );
  }
}
