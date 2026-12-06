import 'package:material_ui/material_ui.dart';

class MindMeshAvatar extends StatelessWidget {
  final String seed;
  final double radius;
  final bool showBorder;

  const MindMeshAvatar({
    super.key,
    required this.seed,
    this.radius = 20,
    this.showBorder = false,
  });

  static const List<List<Color>> _palettes = [
    [Color(0xFF6558F5), Color(0xFF29215E)],
    [Color(0xFF22B8A7), Color(0xFF0F766E)],
    [Color(0xFF7C3AED), Color(0xFF4338CA)],
    [Color(0xFF0EA5E9), Color(0xFF1D4ED8)],
    [Color(0xFFEC4899), Color(0xFF9D174D)],
    [Color(0xFFF59E0B), Color(0xFFB45309)],
  ];

  String _initials(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z\s]'), '').trim();
    if (cleaned.isEmpty) return 'MM';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hash = seed.codeUnits.fold<int>(0, (acc, c) => acc * 31 + c);
    final colors = _palettes[hash.abs() % _palettes.length];

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: showBorder
            ? Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2.2)
            : null,
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(
          _initials(seed),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.72,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}
