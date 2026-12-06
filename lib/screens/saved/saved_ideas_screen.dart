import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/community_group_model.dart';
import '../../models/idea_model.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/idea_card.dart';

class SavedIdeasScreen extends StatefulWidget {
  const SavedIdeasScreen({super.key});

  @override
  State<SavedIdeasScreen> createState() => _SavedIdeasScreenState();
}

class _SavedIdeasScreenState extends State<SavedIdeasScreen> {
  String _search = '';
  String _selectedCategory = 'All';
  String? _selectedCollectionId; // null = All Saved

  void _showCreateCollectionDialog(String userId, IdeaService ideaService) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Saved Collection'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Collection Name',
            hintText: 'e.g., Capstone Ideas, AI Tools',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              await ideaService.createSavedCollection(
                userId,
                controller.text.trim(),
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final user = authService.currentUser;

    return MindMeshShell(
      activeRoute: '/saved',
      pageTitle: 'Saved Ideas & Collections',
      appBarActions: [
        if (user != null)
          TextButton.icon(
            onPressed: () => _showCreateCollectionDialog(user.uid, ideaService),
            icon: const Icon(Icons.create_new_folder_outlined, size: 18),
            label: const Text('New Collection'),
          ),
      ],
      child: user == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Collections Bar
                      StreamBuilder<List<SavedCollectionModel>>(
                        stream: ideaService.getSavedCollectionsStream(user.uid),
                        builder: (context, colSnap) {
                          final collections = colSnap.data ?? [];
                          return SizedBox(
                            height: 40,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(
                                        'All Saved (${user.bookmarkedIdeaIds.length})'),
                                    selected: _selectedCollectionId == null,
                                    selectedColor: AppTheme.primary,
                                    labelStyle: TextStyle(
                                      color: _selectedCollectionId == null
                                          ? Colors.white
                                          : AppTheme.textMain,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    onSelected: (_) => setState(
                                        () => _selectedCollectionId = null),
                                  ),
                                ),
                                ...collections.map((col) {
                                  final selected =
                                      _selectedCollectionId == col.id;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(
                                          '${col.name} (${col.ideaIds.length})'),
                                      selected: selected,
                                      selectedColor: AppTheme.secondary,
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : AppTheme.textMain,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: (_) => setState(
                                          () => _selectedCollectionId = col.id),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // Search + Category filter
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (v) =>
                                  setState(() => _search = v.trim().toLowerCase()),
                              decoration: const InputDecoration(
                                hintText: 'Filter saved ideas...',
                                prefixIcon: Icon(Icons.search_rounded,
                                    color: AppTheme.primary),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          DropdownButtonHideUnderline(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.divider),
                              ),
                              child: DropdownButton<String>(
                                value: _selectedCategory,
                                items: [
                                  const DropdownMenuItem(
                                      value: 'All', child: Text('All Categories')),
                                  ...AppConstants.categories.map((c) =>
                                      DropdownMenuItem(value: c, child: Text(c))),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _selectedCategory = v);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Saved Ideas Stream
                      Expanded(
                        child: StreamBuilder<List<SavedCollectionModel>>(
                          stream: ideaService.getSavedCollectionsStream(user.uid),
                          builder: (context, colSnap) {
                            final collections = colSnap.data ?? [];
                            final activeCollection = _selectedCollectionId == null
                                ? null
                                : collections
                                    .where((c) => c.id == _selectedCollectionId)
                                    .firstOrNull;
                            final allowedIds = activeCollection != null
                                ? activeCollection.ideaIds.toSet()
                                : user.bookmarkedIdeaIds.toSet();

                            if (allowedIds.isEmpty) {
                              return MindMeshEmptyState(
                                icon: Icons.bookmark_border_rounded,
                                title: 'No saved ideas here yet',
                                subtitle:
                                    'Bookmark ideas across Home or Explore to build your private library.',
                                actionLabel: 'Explore Ideas',
                                onAction: () => context.go('/explore'),
                              );
                            }

                            return StreamBuilder<List<IdeaModel>>(
                              stream: ideaService.getIdeasStream(limit: 60),
                              builder: (context, ideaSnap) {
                                if (ideaSnap.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                        color: AppTheme.primary),
                                  );
                                }
                                final filtered = (ideaSnap.data ?? [])
                                    .where((i) => allowedIds.contains(i.id))
                                    .where((i) =>
                                        _selectedCategory == 'All' ||
                                        i.category == _selectedCategory)
                                    .where((i) =>
                                        _search.isEmpty ||
                                        i.title.toLowerCase().contains(_search) ||
                                        i.description
                                            .toLowerCase()
                                            .contains(_search))
                                    .toList();

                                if (filtered.isEmpty) {
                                  return const MindMeshEmptyState(
                                    icon: Icons.filter_list_off_rounded,
                                    title: 'No matching saved ideas',
                                    subtitle:
                                        'Try adjusting your search or category filter.',
                                  );
                                }

                                return ListView.separated(
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 14),
                                  itemBuilder: (context, i) {
                                    final idea = filtered[i];
                                    return MindMeshIdeaCard(
                                      idea: idea,
                                      currentUserId: user.uid,
                                      isBookmarked: true,
                                      variant: IdeaCardVariant.compact,
                                      onUpvote: () => ideaService.toggleUpvote(
                                          idea.id, user.uid),
                                      onBookmark: () => ideaService
                                          .toggleBookmark(user.uid, idea.id),
                                    );
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
