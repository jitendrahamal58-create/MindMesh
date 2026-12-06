import 'dart:math';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/idea_model.dart';
import '../../services/idea_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';

class IdeaRelationshipEdge {
  final int fromIndex;
  final int toIndex;
  final String reason; // 'remix', 'tags', 'category'
  final double strength;

  const IdeaRelationshipEdge({
    required this.fromIndex,
    required this.toIndex,
    required this.reason,
    required this.strength,
  });
}

class IdeaUniverseGraph {
  /// Builds validated edges strictly from real metadata: remix lineage, shared tags, or matching category.
  /// Never generates random connections.
  static List<IdeaRelationshipEdge> computeEdges(List<IdeaModel> ideas) {
    final edges = <IdeaRelationshipEdge>[];
    for (int i = 0; i < ideas.length; i++) {
      final a = ideas[i];
      final tagsA = a.tags.map((t) => t.toLowerCase()).toSet();
      for (int j = i + 1; j < ideas.length; j++) {
        final b = ideas[j];
        if (a.parentIdeaId == b.id || b.parentIdeaId == a.id) {
          edges.add(IdeaRelationshipEdge(
            fromIndex: i,
            toIndex: j,
            reason: 'remix',
            strength: 1.0,
          ));
          continue;
        }
        final tagsB = b.tags.map((t) => t.toLowerCase()).toSet();
        final sharedTags = tagsA.intersection(tagsB);
        if (sharedTags.isNotEmpty) {
          edges.add(IdeaRelationshipEdge(
            fromIndex: i,
            toIndex: j,
            reason: 'tags',
            strength: (0.45 + sharedTags.length * 0.15).clamp(0.45, 0.95),
          ));
          continue;
        }
        if (a.category.toLowerCase() == b.category.toLowerCase()) {
          edges.add(IdeaRelationshipEdge(
            fromIndex: i,
            toIndex: j,
            reason: 'category',
            strength: 0.35,
          ));
        }
      }
    }
    return edges;
  }
}

class IdeaUniverseScreen extends StatefulWidget {
  const IdeaUniverseScreen({super.key});

  @override
  State<IdeaUniverseScreen> createState() => _IdeaUniverseScreenState();
}

class _IdeaUniverseScreenState extends State<IdeaUniverseScreen> {
  final TransformationController _transformController =
      TransformationController();
  IdeaModel? _selectedNode;
  String _searchQuery = '';
  String _categoryFilter = 'All';

  void _zoom(double factor) {
    final current = _transformController.value.clone();
    current.scaleByDouble(factor, factor, factor, 1.0);
    _transformController.value = current;
  }

  void _resetZoom() {
    _transformController.value = Matrix4.identity();
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ideaService = Provider.of<IdeaService>(context, listen: false);

    return MindMeshShell(
      activeRoute: '/universe',
      pageTitle: 'Idea Universe',
      appBarActions: [
        IconButton(
          tooltip: 'Zoom In',
          icon: const Icon(Icons.zoom_in_rounded),
          onPressed: () => _zoom(1.2),
        ),
        IconButton(
          tooltip: 'Zoom Out',
          icon: const Icon(Icons.zoom_out_rounded),
          onPressed: () => _zoom(0.85),
        ),
        IconButton(
          tooltip: 'Reset View',
          icon: const Icon(Icons.center_focus_strong_outlined),
          onPressed: _resetZoom,
        ),
      ],
      child: Container(
        color: const Color(0xFF0E0C24),
        child: StreamBuilder<List<IdeaModel>>(
          stream: ideaService.getIdeasStream(
            category: _categoryFilter,
            limit: 40,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.secondary),
              );
            }

            final allIdeas = snapshot.data ?? [];
            final ideas = _searchQuery.isEmpty
                ? allIdeas
                : allIdeas
                    .where((i) =>
                        i.title.toLowerCase().contains(_searchQuery) ||
                        i.category.toLowerCase().contains(_searchQuery) ||
                        i.tags
                            .any((t) => t.toLowerCase().contains(_searchQuery)))
                    .toList();

            final edges = IdeaUniverseGraph.computeEdges(ideas);
            final positions = _computeClusteredPositions(ideas, 1240, 860);

            return Stack(
              children: [
                if (ideas.isEmpty)
                  Center(
                    child: MindMeshEmptyState(
                      icon: Icons.hub_outlined,
                      title: 'Your Idea Universe is Ready',
                      subtitle:
                          'Publish ideas with categories and tags to watch connected concept constellations form automatically.',
                      actionLabel: 'Publish First Idea',
                      onAction: () => context.push('/create'),
                    ),
                  )
                else
                  InteractiveViewer(
                    transformationController: _transformController,
                    boundaryMargin: const EdgeInsets.all(240),
                    minScale: 0.45,
                    maxScale: 2.6,
                    child: CustomPaint(
                      size: const Size(1240, 860),
                      painter: _UniversePainter(
                        ideas: ideas,
                        positions: positions,
                        edges: edges,
                        selectedId: _selectedNode?.id,
                      ),
                      child: SizedBox(
                        width: 1240,
                        height: 860,
                        child: Stack(
                          children: ideas.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final idea = entry.value;
                            final pos = positions[idx];
                            final selected = _selectedNode?.id == idea.id;
                            final catColor =
                                AppConstants.colorForCategory(idea.category);

                            return Positioned(
                              left: pos.dx - (selected ? 34 : 28),
                              top: pos.dy - (selected ? 34 : 28),
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedNode = idea),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      width: selected ? 68 : 56,
                                      height: selected ? 68 : 56,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [
                                            catColor,
                                            AppTheme.deepIndigo,
                                          ],
                                        ),
                                        border: Border.all(
                                          color: selected
                                              ? Colors.white
                                              : catColor.withValues(alpha: 0.8),
                                          width: selected ? 3 : 1.6,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: catColor.withValues(
                                                alpha: selected ? 0.75 : 0.45),
                                            blurRadius: selected ? 22 : 12,
                                            spreadRadius: selected ? 3 : 0,
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        AppConstants.iconForCategory(
                                            idea.category),
                                        color: Colors.white,
                                        size: selected ? 26 : 21,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      constraints:
                                          const BoxConstraints(maxWidth: 130),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xCC181533),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        idea.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),

                // Top Floating Search + Category Filter Bar
                Positioned(
                  left: 16,
                  right: 16,
                  top: 14,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 280,
                        child: TextField(
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          onChanged: (v) => setState(
                              () => _searchQuery = v.trim().toLowerCase()),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xDD1C183D),
                            hintText: 'Filter nodes by title or tag...',
                            hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55)),
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: Color(0xFF7DF7E8), size: 18),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xDD1C183D),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _categoryFilter,
                            dropdownColor: const Color(0xFF1C183D),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13),
                            items: [
                              const DropdownMenuItem(
                                  value: 'All', child: Text('All Categories')),
                              ...AppConstants.categories.map((c) =>
                                  DropdownMenuItem(value: c, child: Text(c))),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setState(() {
                                  _categoryFilter = v;
                                  _selectedNode = null;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xDD1C183D),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${ideas.length} nodes · ${edges.length} validated links',
                          style: const TextStyle(
                            color: Color(0xFF7DF7E8),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Selected Node Drawer Card
                if (_selectedNode != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 18,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: PremiumGlassCard(
                          backgroundColor: AppTheme.surface,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppConstants.colorForCategory(
                                              _selectedNode!.category)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _selectedNode!.category,
                                      style: TextStyle(
                                        color: AppConstants.colorForCategory(
                                            _selectedNode!.category),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'by ${_selectedNode!.anonymousAlias}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(Icons.close_rounded,
                                        size: 19),
                                    onPressed: () =>
                                        setState(() => _selectedNode = null),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _selectedNode!.title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.deepIndigo,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedNode!.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => context.push('/create',
                                        extra: {'remixParent': _selectedNode!}),
                                    icon: const Icon(Icons.alt_route_rounded,
                                        size: 16),
                                    label: const Text('Branch / Remix'),
                                  ),
                                  const Spacer(),
                                  ElevatedButton.icon(
                                    onPressed: () => context.push(
                                      '/idea-detail',
                                      extra: _selectedNode!,
                                    ),
                                    icon: const Icon(Icons.open_in_new_rounded,
                                        size: 16),
                                    label: const Text('Open Idea'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  static List<Offset> _computeClusteredPositions(
    List<IdeaModel> ideas,
    double width,
    double height,
  ) {
    final cx = width / 2;
    final cy = height / 2;
    final catOrder = AppConstants.categories;
    final list = <Offset>[];
    for (int i = 0; i < ideas.length; i++) {
      final idea = ideas[i];
      final catIdx = catOrder.indexOf(idea.category);
      final sectorAngle =
          (2 * pi * (catIdx >= 0 ? catIdx : i)) / catOrder.length;
      final jitterAngle = ((i % 7) - 3) * 0.14;
      final ring = 140.0 + ((i % 4) * 76.0);
      final x = cx + cos(sectorAngle + jitterAngle) * ring;
      final y = cy + sin(sectorAngle + jitterAngle) * (ring * 0.72);
      list.add(Offset(x.clamp(80, width - 80), y.clamp(80, height - 80)));
    }
    return list;
  }
}

class _UniversePainter extends CustomPainter {
  final List<IdeaModel> ideas;
  final List<Offset> positions;
  final List<IdeaRelationshipEdge> edges;
  final String? selectedId;

  _UniversePainter({
    required this.ideas,
    required this.positions,
    required this.edges,
    required this.selectedId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.stroke;

    for (final e in edges) {
      final a = positions[e.fromIndex];
      final b = positions[e.toIndex];
      final touchesSelected = selectedId != null &&
          (ideas[e.fromIndex].id == selectedId ||
              ideas[e.toIndex].id == selectedId);

      if (e.reason == 'remix') {
        paint.color = AppTheme.secondary
            .withValues(alpha: touchesSelected ? 0.95 : 0.60);
        paint.strokeWidth = touchesSelected ? 2.8 : 1.8;
      } else if (e.reason == 'tags') {
        paint.color = const Color(0xFF9B91FF)
            .withValues(alpha: touchesSelected ? 0.90 : 0.42);
        paint.strokeWidth = touchesSelected ? 2.2 : 1.3;
      } else {
        paint.color = AppTheme.primary
            .withValues(alpha: touchesSelected ? 0.75 : 0.20);
        paint.strokeWidth = touchesSelected ? 1.8 : 0.9;
      }
      canvas.drawLine(a, b, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _UniversePainter oldDelegate) =>
      oldDelegate.selectedId != selectedId ||
      oldDelegate.ideas.length != ideas.length;
}
