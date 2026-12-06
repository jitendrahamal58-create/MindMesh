import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';

class MindMeshLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool lightText;

  const MindMeshLogo({
    super.key,
    this.size = 36,
    this.showWordmark = true,
    this.lightText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            gradient: const LinearGradient(
              colors: [AppTheme.deepIndigo, AppTheme.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.30),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CustomPaint(
            painter: _MindMeshMarkPainter(),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'MindMesh',
                style: TextStyle(
                  fontSize: size * 0.50,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: lightText ? Colors.white : AppTheme.deepIndigo,
                  height: 1.05,
                ),
              ),
              Text(
                'IDEA UNIVERSE',
                style: TextStyle(
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: lightText
                      ? const Color(0xFF7DF7E8)
                      : AppTheme.secondary,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MindMeshMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final pts = [
      Offset(w * 0.24, h * 0.72),
      Offset(w * 0.24, h * 0.32),
      Offset(w * 0.50, h * 0.54),
      Offset(w * 0.76, h * 0.32),
      Offset(w * 0.76, h * 0.72),
      Offset(w * 0.50, h * 0.24),
    ];

    final linePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFA79FFF), Color(0xFF5EF0DF)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..strokeWidth = w * 0.068
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Neural M geometry
    canvas.drawLine(pts[0], pts[1], linePaint);
    canvas.drawLine(pts[1], pts[2], linePaint);
    canvas.drawLine(pts[2], pts[3], linePaint);
    canvas.drawLine(pts[3], pts[4], linePaint);

    // Subtle mesh crosslinks
    final thinPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.38)
      ..strokeWidth = w * 0.032
      ..style = PaintingStyle.stroke;
    canvas.drawLine(pts[1], pts[5], thinPaint);
    canvas.drawLine(pts[3], pts[5], thinPaint);
    canvas.drawLine(pts[5], pts[2], thinPaint);

    final nodePaint = Paint()..color = Colors.white;
    final tealNode = Paint()..color = const Color(0xFF5EF0DF);
    for (int i = 0; i < pts.length; i++) {
      canvas.drawCircle(
        pts[i],
        i == 2 || i == 5 ? w * 0.072 : w * 0.056,
        i >= 3 ? tealNode : nodePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
