import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/idea_service.dart';
import '../../models/idea_model.dart';
import '../../widgets/glass_card.dart';
import '../../core/theme/app_theme.dart';

class IdeaUniverseScreen extends StatefulWidget {
  const IdeaUniverseScreen({super.key});

  @override
  State<IdeaUniverseScreen> createState() => _IdeaUniverseScreenState();
}

class _IdeaUniverseScreenState extends State<IdeaUniverseScreen> {
  IdeaModel? _selectedNode;

  @override
  Widget build(BuildContext context) {
    final ideaService = Provider.of<IdeaService>(context, listen: false);

    return Scaffold(
      backgroundColor: const Color(0xFF0F0E26), // Deep constellation galaxy background
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0E26),
        foregroundColor: Colors.white,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('🌌 ', style: TextStyle(fontSize: 20)),
            Text('Idea Universe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: StreamBuilder<List<IdeaModel>>(
        stream: ideaService.getIdeasStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
          }

          final ideas = snapshot.data ?? [];

          return Stack(
            children: [
              // Interactive Constellation Node Graph Canvas
              InteractiveViewer(
                boundaryMargin: const EdgeInsets.all(200),
                minScale: 0.5,
                maxScale: 2.5,
                child: CustomPaint(
                  size: const Size(1200, 1200),
                  painter: IdeaUniversePainter(
                    ideas: ideas,
                    selectedIdea: _selectedNode,
                  ),
                  child: SizedBox(
                    width: 1200,
                    height: 1200,
                    child: Stack(
                      children: ideas.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final idea = entry.value;
                        final pos = _getNodePosition(idx, ideas.length, 1200, 1200);

                        final isSelected = _selectedNode?.id == idea.id;

                        return Positioned(
                          left: pos.dx - 28,
                          top: pos.dy - 28,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedNode = idea;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: isSelected ? 64 : 56,
                              height: isSelected ? 64 : 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: isSelected
                                      ? [AppTheme.secondary, AppTheme.primary]
                                      : [AppTheme.primary, AppTheme.deepIndigo],
                                ),
                                border: Border.all(
                                  color: isSelected ? Colors.white : AppTheme.secondary.withValues(alpha: 0.6),
                                  width: isSelected ? 3 : 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isSelected ? AppTheme.secondary : AppTheme.primary).withValues(alpha: 0.6),
                                    blurRadius: isSelected ? 18 : 8,
                                    spreadRadius: isSelected ? 4 : 1,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  _getCategoryEmoji(idea.category),
                                  style: TextStyle(fontSize: isSelected ? 26 : 22),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),

              // Selected Node Detail Preview Overlay Card
              if (_selectedNode != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: PremiumGlassCard(
                    backgroundColor: Colors.white,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(_selectedNode!.category, style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () => setState(() => _selectedNode = null),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(_selectedNode!.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textMain)),
                        const SizedBox(height: 4),
                        Text(_selectedNode!.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text('Authored by ${_selectedNode!.anonymousAlias}', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                            const Spacer(),
                            ElevatedButton(
                              onPressed: () => context.push('/idea-detail', extra: _selectedNode!),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(110, 36),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Open Node', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static Offset _getNodePosition(int index, int total, double width, double height) {
    if (total == 0) return Offset(width / 2, height / 2);
    final rand = Random(index * 997 + 13);
    final angle = (2 * pi * index) / total;
    final radius = 180.0 + (rand.nextDouble() * 280.0);
    final cx = width / 2 + cos(angle) * radius;
    final cy = height / 2 + sin(angle) * radius;
    return Offset(cx, cy);
  }

  static String _getCategoryEmoji(String category) {
    switch (category) {
      case 'Technology':
        return '💻';
      case 'Design':
        return '🎨';
      case 'Education':
        return '📚';
      case 'Business':
        return '💼';
      case 'Environment':
        return '🌱';
      case 'Science':
        return '🔬';
      default:
        return '💡';
    }
  }
}

class IdeaUniversePainter extends CustomPainter {
  final List<IdeaModel> ideas;
  final IdeaModel? selectedIdea;

  IdeaUniversePainter({required this.ideas, this.selectedIdea});

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final List<Offset> positions = [];
    for (int i = 0; i < ideas.length; i++) {
      positions.add(_IdeaUniverseScreenState._getNodePosition(i, ideas.length, size.width, size.height));
    }

    // Draw constellation lines connecting ideas with matching categories
    for (int i = 0; i < ideas.length; i++) {
      for (int j = i + 1; j < ideas.length; j++) {
        final sameCategory = ideas[i].category == ideas[j].category;
        final dist = (positions[i] - positions[j]).distance;

        if (sameCategory || dist < 260) {
          final isSelectedConnection = selectedIdea != null &&
              (selectedIdea!.id == ideas[i].id || selectedIdea!.id == ideas[j].id);

          linePaint.color = isSelectedConnection
              ? const Color(0xFF22B8A7).withValues(alpha: 0.8)
              : const Color(0xFF6558F5).withValues(alpha: sameCategory ? 0.35 : 0.15);

          linePaint.strokeWidth = isSelectedConnection ? 2.2 : 1.0;
          canvas.drawLine(positions[i], positions[j], linePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
