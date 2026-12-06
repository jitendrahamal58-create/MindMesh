import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';

class MindMeshNetworkGraphic extends StatefulWidget {
  final double height;
  const MindMeshNetworkGraphic({super.key, this.height = 200});

  @override
  State<MindMeshNetworkGraphic> createState() => _MindMeshNetworkGraphicState();
}

class _MindMeshNetworkGraphicState extends State<MindMeshNetworkGraphic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ConstellationPainter(phase: _controller.value * 2 * pi),
          );
        },
      ),
    );
  }
}

class _ConstellationPainter extends CustomPainter {
  final double phase;
  _ConstellationPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft ambient radial glow on right side
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppTheme.secondary.withValues(alpha: 0.28),
          AppTheme.primary.withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(w * 0.80, h * 0.45), radius: h * 0.85),
      );
    canvas.drawCircle(Offset(w * 0.80, h * 0.45), h * 0.85, glowPaint);

    // Base node coordinates weighted toward the right for hero visual balance
    final anchors = <Offset>[
      Offset(w * 0.56, h * 0.28),
      Offset(w * 0.68, h * 0.18),
      Offset(w * 0.78, h * 0.42),
      Offset(w * 0.90, h * 0.24),
      Offset(w * 0.93, h * 0.58),
      Offset(w * 0.82, h * 0.78),
      Offset(w * 0.66, h * 0.70),
      Offset(w * 0.60, h * 0.52),
      Offset(w * 0.73, h * 0.56),
    ];

    final animated = <Offset>[];
    for (int i = 0; i < anchors.length; i++) {
      final dx = sin(phase + i * 1.1) * 5.0;
      final dy = cos(phase + i * 0.9) * 4.0;
      animated.add(anchors[i] + Offset(dx, dy));
    }

    final linePaint = Paint()
      ..strokeWidth = 1.15
      ..style = PaintingStyle.stroke;

    const edges = [
      [0, 1],
      [1, 2],
      [1, 3],
      [2, 3],
      [2, 4],
      [3, 4],
      [4, 5],
      [5, 6],
      [6, 7],
      [7, 0],
      [7, 8],
      [2, 8],
      [6, 8],
      [5, 8],
      [0, 2],
    ];

    for (final e in edges) {
      final a = animated[e[0]];
      final b = animated[e[1]];
      linePaint.color = Colors.white.withValues(alpha: 0.20);
      canvas.drawLine(a, b, linePaint);
    }

    for (int i = 0; i < animated.length; i++) {
      final p = animated[i];
      final isTeal = i % 3 == 0;
      final r = i == 2 || i == 8 ? 6.5 : 4.2;
      canvas.drawCircle(
        p,
        r * 2.2,
        Paint()
          ..color = (isTeal ? AppTheme.secondary : Colors.white)
              .withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        p,
        r,
        Paint()..color = isTeal ? const Color(0xFF7DF7E8) : Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ConstellationPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
