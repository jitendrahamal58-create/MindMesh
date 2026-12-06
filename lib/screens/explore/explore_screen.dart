import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/idea_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/idea_card.dart';
import '../../widgets/mindmesh_avatar.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _sortBy = 'recent'; // 'recent', 'likes', 'discussed'
  List<String> _recentSearches = [];
  bool _isSearching = false;
  List<IdeaModel>? _searchResults;
  String? _searchError;

  static const _recentSearchesKey = 'mindmesh_recent_searches';

  @override
  void initState() {
    super.initState();
    _loadRecentSearches();
  }

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _recentSearches = prefs.getStringList(_recentSearchesKey) ?? [];
      });
    } catch (_) {}
  }

  Future<void> _recordSearch(String query) async {
    final cleaned = query.trim();
    if (cleaned.length < 2) return;
    final updated = [
      cleaned,
      ..._recentSearches.where((s) => s.toLowerCase() != cleaned.toLowerCase()),
    ].take(6).toList();
    setState(() => _recentSearches = updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchesKey, updated);
    } catch (_) {}
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    setState(() => _searchQuery = value.trim());
    if (value.trim().isEmpty) {
      setState(() {
        _searchResults = null;
        _searchError = null;
        _isSearching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _runSearch(value.trim());
    });
  }

  Future<void> _runSearch(String query) async {
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    setState(() {
      _isSearching = true;
      _searchError = null;
    });
    try {
      final results = await ideaService.searchIdeas(
        queryText: query,
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
      await _recordSearch(query);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = e.toString();
        _isSearching = false;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final user = authService.currentUser;

    return MindMeshShell(
      activeRoute: '/explore',
      pageTitle: 'Explore & Visual Discovery',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final columns = isWide ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 28 : 16,
              vertical: 20,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Global Search & Sort Bar
                    PremiumGlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: _onQueryChanged,
                                  onSubmitted: (v) => _runSearch(v.trim()),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Search ideas, tags, categories, or anonymous creators...',
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      color: AppTheme.primary,
                                    ),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.close_rounded),
                                            onPressed: () {
                                              _searchController.clear();
                                              _onQueryChanged('');
                                            },
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              DropdownButtonHideUnderline(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppTheme.divider),
                                  ),
                                  child: DropdownButton<String>(
                                    value: _sortBy,
                                    items: const [
                                      DropdownMenuItem(
                                        value: 'recent',
                                        child: Text('Most Recent'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'likes',
                                        child: Text('Most Liked'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'discussed',
                                        child: Text('Most Discussed'),
                                      ),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) setState(() => _sortBy = v);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_recentSearches.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  'Recent:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textSubtle,
                                  ),
                                ),
                                ..._recentSearches.map(
                                  (term) => ActionChip(
                                    label: Text(
                                      term,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onPressed: () {
                                      _searchController.text = term;
                                      _onQueryChanged(term);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Category Filter Chips
                    SizedBox(
                      height: 42,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _buildCatChip('All'),
                          ...AppConstants.categories.map(_buildCatChip),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Results or Live Discovery Feed
                    if (_isSearching)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(color: AppTheme.primary),
                        ),
                      )
                    else if (_searchError != null)
                      MindMeshEmptyState(
                        icon: Icons.error_outline_rounded,
                        title: 'Search encountered an error',
                        subtitle: _searchError!,
                        actionLabel: 'Retry Search',
                        onAction: () => _runSearch(_searchQuery),
                      )
                    else if (_searchResults != null)
                      _buildResultsSection(
                        context: context,
                        title: 'Search Results (${_searchResults!.length})',
                        ideas: _searchResults!,
                        columns: columns,
                        user: user,
                        ideaService: ideaService,
                      )
                    else
                      StreamBuilder<List<IdeaModel>>(
                        stream: ideaService.getIdeasStream(
                          category: _selectedCategory,
                          sortBy: _sortBy,
                          limit: 45,
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.primary,
                                ),
                              ),
                            );
                          }
                          final ideas = snapshot.data ?? [];
                          return _buildResultsSection(
                            context: context,
                            title: _selectedCategory == 'All'
                                ? 'Discover Ideas (${ideas.length})'
                                : '$_selectedCategory (${ideas.length})',
                            ideas: ideas,
                            columns: columns,
                            user: user,
                            ideaService: ideaService,
                          );
                        },
                      ),

                    const SizedBox(height: 28),

                    // Popular Anonymous Creators (Real Firestore Users Only)
                    if (user != null) ...[
                      MindMeshSectionHeader(
                        icon: Icons.people_alt_outlined,
                        title: 'Active Anonymous Creators',
                        subtitle:
                            'Real registered thinkers visible in MindMesh discovery',
                        actionLabel: 'Open Community',
                        onAction: () => context.go('/community'),
                      ),
                      const SizedBox(height: 12),
                      StreamBuilder<List<UserModel>>(
                        stream: socialService.discoverUsersStream(user.uid, limit: 8),
                        builder: (context, snap) {
                          final creators = snap.data ?? [];
                          if (creators.isEmpty) {
                            return const PremiumGlassCard(
                              child: Text(
                                'No additional discoverable creators yet. Invite teammates or create a second account to test social discovery.',
                                style: TextStyle(color: AppTheme.textMuted),
                              ),
                            );
                          }
                          return SizedBox(
                            height: 144,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: creators.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 12),
                              itemBuilder: (context, i) {
                                final c = creators[i];
                                return SizedBox(
                                  width: 220,
                                  child: PremiumGlassCard(
                                    padding: const EdgeInsets.all(14),
                                    onTap: () =>
                                        context.push('/user-profile/${c.uid}'),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            MindMeshAvatar(
                                              seed: c.avatarSeed,
                                              radius: 18,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                c.anonymousAlias,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          c.bio.isNotEmpty
                                              ? c.bio
                                              : 'Exploring ideas on MindMesh',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${c.followerCount} followers · ${c.friendsCount} friends',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCatChip(String cat) {
    final selected = _selectedCategory == cat;
    final col = cat == 'All'
        ? AppTheme.primary
        : AppConstants.colorForCategory(cat);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        label: Text(cat),
        selectedColor: col,
        backgroundColor: AppTheme.surface,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.textMain,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
        onSelected: (_) {
          setState(() => _selectedCategory = cat);
          if (_searchQuery.isNotEmpty) {
            _runSearch(_searchQuery);
          }
        },
      ),
    );
  }

  Widget _buildResultsSection({
    required BuildContext context,
    required String title,
    required List<IdeaModel> ideas,
    required int columns,
    required UserModel? user,
    required IdeaService ideaService,
  }) {
    if (ideas.isEmpty) {
      return MindMeshEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matching ideas found',
        subtitle:
            'Try clearing your filters or be the first to publish an idea on this topic.',
        actionLabel: 'Share an Idea',
        onAction: () => context.push('/create'),
      );
    }

    // Staggered Masonry-style balanced column distribution
    final colLists = List.generate(columns, (_) => <IdeaModel>[]);
    for (int i = 0; i < ideas.length; i++) {
      colLists[i % columns].add(ideas[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MindMeshSectionHeader(title: title),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int c = 0; c < columns; c++) ...[
              if (c > 0) const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: colLists[c].asMap().entries.map((entry) {
                    final idea = entry.value;
                    final variant = (entry.key + c) % 3 == 0
                        ? IdeaCardVariant.featured
                        : IdeaCardVariant.standard;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: MindMeshIdeaCard(
                        idea: idea,
                        currentUserId: user?.uid,
                        isBookmarked:
                            user?.bookmarkedIdeaIds.contains(idea.id) ?? false,
                        variant: variant,
                        onUpvote: user == null
                            ? null
                            : () => ideaService.toggleUpvote(idea.id, user.uid),
                        onBookmark: user == null
                            ? null
                            : () => ideaService.toggleBookmark(user.uid, idea.id),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
