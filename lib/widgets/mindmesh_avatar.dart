import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class MindMeshAvatar extends StatelessWidget {
  final String seed;
  final double radius;
  final bool showBorder;
  final bool showBadge;
  final String? badgeEmoji;

  const MindMeshAvatar({
    super.key,
    required this.seed,
    this.radius = 24,
    this.showBorder = false,
    this.showBadge = false,
    this.badgeEmoji,
  });

  static const List<List<Color>> _gradientPalettes = [
    [Color(0xFF6558F5), Color(0xFF29215E)],
    [Color(0xFF22B8A7), Color(0xFF10B981)],
    [Color(0xFFEC4899), Color(0xFF8B5CF6)],
    [Color(0xFFF59E0B), Color(0xFFEF4444)],
    [Color(0xFF3B82F6), Color(0xFF1E1B4B)],
    [Color(0xFF06B6D4), Color(0xFF3B82F6)],
    [Color(0xFF8B5CF6), Color(0xFF4C3EE0)],
  ];

  static const List<String> _avatarEmojis = [
    '🥷', '🌌', '💡', '🚀', '🔮', '⚡', '🤖', '🪐', '🧠', '✨', '🌊', '🎨', '🔥', '🛡️'
  ];

  int _hash(String str) {
    int hash = 0;
    for (int i = 0; i < str.length; i++) {
      hash = (hash * 31 + str.codeUnitAt(i)) & 0xFFFFFFFF;
    }
    return hash.abs();
  }

  @override
  Widget build(BuildContext context) {
    final hashCode = _hash(seed.isEmpty ? 'mindmesh' : seed);
    final palette = _gradientPalettes[hashCode % _gradientPalettes.length];
    final emoji = _avatarEmojis[hashCode % _avatarEmojis.length];

    return Stack(
      children: [
        Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: palette,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: showBorder
                ? Border.all(color: Colors.white, width: 2.5)
                : null,
            boxShadow: [
              BoxShadow(
                color: palette.first.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Text(
              emoji,
              style: TextStyle(fontSize: radius * 0.9),
            ),
          ),
        ),
        if (showBadge)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Container(
                width: radius * 0.6,
                height: radius * 0.6,
                decoration: const BoxDecoration(
                  color: AppTheme.secondary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    badgeEmoji ?? '✨',
                    style: TextStyle(fontSize: radius * 0.35),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
