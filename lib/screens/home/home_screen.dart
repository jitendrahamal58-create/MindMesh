import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/community_group_model.dart';
import '../../models/idea_model.dart';
import '../../models/mindspark_model.dart';
import '../../services/auth_service.dart';
import '../../services/community_service.dart';
import '../../services/idea_service.dart';
import '../../services/mindspark_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/idea_card.dart';
import '../../widgets/network_illustration.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = 'All';

  Future<void> _handleUpvote(
    BuildContext context,
    IdeaService ideaService,
    String ideaId,
    String? uid,
  ) async {
    if (uid == null) return;
    try {
      await ideaService.toggleUpvote(ideaId, uid);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update vote: $e'), backgroundColor: AppTheme.error),
      );
    }
  }

  Future<void> _handleBookmark(
    BuildContext context,
    IdeaService ideaService,
    String ideaId,
    String? uid,
  ) async {
    if (uid == null) return;
    try {
      await ideaService.toggleBookmark(uid, ideaId);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save idea: $e'), backgroundColor: AppTheme.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final mindsparkService = Provider.of<MindSparkService>(context, listen: false);
    final communityService = Provider.of<CommunityService>(context, listen: false);
    final user = authService.currentUser;

    return MindMeshShell(
      activeRoute: '/home',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final horizontalPad = isWide ? 28.0 : 16.0;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: 20,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Signature Animated Hero Section
                    _HeroUniverseBanner(
                      userAlias: user?.anonymousAlias ?? 'Anonymous Thinker',
                      isWide: isWide,
                      onShare: () => context.push('/create'),
                      onExplore: () => context.go('/explore'),
                      onUniverse: () => context.go('/universe'),
                    ),
                    const SizedBox(height: 22),

                    // 2. 10 Discovery Categories Bar
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _CategoryPill(
                            label: 'All',
                            icon: Icons.grid_view_rounded,
                            color: AppTheme.primary,
                            selected: _selectedCategory == 'All',
                            onTap: () => setState(() => _selectedCategory = 'All'),
                          ),
                          ...AppConstants.categories.map(
                            (cat) => _CategoryPill(
                              label: cat,
                              icon: AppConstants.iconForCategory(cat),
                              color: AppConstants.colorForCategory(cat),
                              selected: _selectedCategory == cat,
                              onTap: () => setState(() => _selectedCategory = cat),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),

                    // 3. Real Database-Driven Discovery Sections
                    StreamBuilder<List<IdeaModel>>(
                      stream: ideaService.getIdeasStream(
                        category: _selectedCategory,
                        limit: 50,
                      ),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: CircularProgressIndicator(color: AppTheme.primary),
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          return MindMeshEmptyState(
                            icon: Icons.cloud_off_rounded,
                            title: 'Could not load ideas from Firestore',
                            subtitle:
                                'Check your connection or Firebase security rules: ${snapshot.error}',
                          );
                        }

                        final ideas = snapshot.data ?? [];
                        final trending = List<IdeaModel>.from(ideas)
                          ..sort((a, b) => (b.upvotes * 2 + b.commentCount)
                              .compareTo(a.upvotes * 2 + a.commentCount));
                        final featured = trending.take(2).toList();
                        final recent = ideas.take(6).toList();

                        // Recommended based on user interests
                        final interests = (user?.interests ?? [])
                            .map((e) => e.toLowerCase())
                            .toSet();
                        final recommended = interests.isEmpty
                            ? trending.skip(2).take(4).toList()
                            : ideas
                                .where((i) =>
                                    interests.contains(i.category.toLowerCase()) ||
                                    i.tags.any((t) =>
                                        interests.contains(t.toLowerCase())))
                                .take(4)
                                .toList();

                        // Popular topics computed honestly from real idea tags
                        final tagCounts = <String, int>{};
                        for (final idea in ideas) {
                          for (final t in idea.tags) {
                            final key = t.trim().toLowerCase();
                            if (key.isNotEmpty) {
                              tagCounts[key] = (tagCounts[key] ?? 0) + 1;
                            }
                          }
                        }
                        final popularTags = tagCounts.entries.toList()
                          ..sort((a, b) => b.value.compareTo(a.value));

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (ideas.isEmpty)
                              MindMeshEmptyState(
                                icon: Icons.lightbulb_outline_rounded,
                                title: _selectedCategory == 'All'
                                    ? 'Be the first to spark the MindMesh universe'
                                    : 'No ideas in $_selectedCategory yet',
                                subtitle:
                                    'Every concept published here is real and stored in Cloud Firestore. Share an anonymous idea to get the conversation started.',
                                actionLabel: 'Share First Idea',
                                onAction: () => context.push('/create'),
                              )
                            else ...[
                              // Featured Ideas (larger showcase cards)
                              MindMeshSectionHeader(
                                icon: Icons.auto_awesome_rounded,
                                title: 'Featured Ideas',
                                subtitle:
                                    'Top community concepts ranked by real votes and discussion',
                                actionLabel: 'Explore All',
                                onAction: () => context.go('/explore'),
                              ),
                              const SizedBox(height: 14),
                              _ResponsiveIdeaGrid(
                                ideas: featured,
                                crossAxisCount: isWide ? 2 : 1,
                                variant: IdeaCardVariant.featured,
                                currentUserId: user?.uid,
                                bookmarkedIds: user?.bookmarkedIdeaIds ?? const [],
                                onUpvote: (id) =>
                                    _handleUpvote(context, ideaService, id, user?.uid),
                                onBookmark: (id) =>
                                    _handleBookmark(context, ideaService, id, user?.uid),
                              ),
                              const SizedBox(height: 28),

                              // Recently Published
                              MindMeshSectionHeader(
                                icon: Icons.schedule_rounded,
                                title: _selectedCategory == 'All'
                                    ? 'Recently Published'
                                    : 'Recent in $_selectedCategory',
                                subtitle: 'Fresh anonymous ideas from the community',
                                actionLabel: 'Share Yours',
                                onAction: () => context.push('/create'),
                              ),
                              const SizedBox(height: 14),
                              _ResponsiveIdeaGrid(
                                ideas: recent,
                                crossAxisCount: isWide ? 3 : (constraints.maxWidth >= 600 ? 2 : 1),
                                variant: IdeaCardVariant.standard,
                                currentUserId: user?.uid,
                                bookmarkedIds: user?.bookmarkedIdeaIds ?? const [],
                                onUpvote: (id) =>
                                    _handleUpvote(context, ideaService, id, user?.uid),
                                onBookmark: (id) =>
                                    _handleBookmark(context, ideaService, id, user?.uid),
                              ),
                              const SizedBox(height: 28),

                              // Recommended For You
                              if (recommended.isNotEmpty) ...[
                                MindMeshSectionHeader(
                                  icon: Icons.recommend_outlined,
                                  title: 'Recommended For You',
                                  subtitle: interests.isEmpty
                                      ? 'Add interests in your Profile to personalize recommendations'
                                      : 'Matched to your interests: ${user!.interests.take(3).join(', ')}',
                                ),
                                const SizedBox(height: 14),
                                _ResponsiveIdeaGrid(
                                  ideas: recommended,
                                  crossAxisCount: isWide ? 2 : 1,
                                  variant: IdeaCardVariant.compact,
                                  currentUserId: user?.uid,
                                  bookmarkedIds: user?.bookmarkedIdeaIds ?? const [],
                                  onUpvote: (id) =>
                                      _handleUpvote(context, ideaService, id, user?.uid),
                                  onBookmark: (id) =>
                                      _handleBookmark(context, ideaService, id, user?.uid),
                                ),
                                const SizedBox(height: 28),
                              ],

                              // Ideas From Following
                              if (user != null)
                                StreamBuilder<Set<String>>(
                                  stream: socialService.getFollowingIdsStream(user.uid),
                                  builder: (context, followSnap) {
                                    final followingIds = followSnap.data ?? const <String>{};
                                    final fromFollowing = ideas
                                        .where((i) => followingIds.contains(i.authorId))
                                        .take(4)
                                        .toList();
                                    if (fromFollowing.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        MindMeshSectionHeader(
                                          icon: Icons.people_outline_rounded,
                                          title: 'Ideas From Following',
                                          subtitle:
                                              'Latest concepts from anonymous creators you follow',
                                          actionLabel: 'Community',
                                          onAction: () => context.go('/community'),
                                        ),
                                        const SizedBox(height: 14),
                                        _ResponsiveIdeaGrid(
                                          ideas: fromFollowing,
                                          crossAxisCount: isWide ? 2 : 1,
                                          variant: IdeaCardVariant.compact,
                                          currentUserId: user.uid,
                                          bookmarkedIds: user.bookmarkedIdeaIds,
                                          onUpvote: (id) => _handleUpvote(
                                              context, ideaService, id, user.uid),
                                          onBookmark: (id) => _handleBookmark(
                                              context, ideaService, id, user.uid),
                                        ),
                                        const SizedBox(height: 28),
                                      ],
                                    );
                                  },
                                ),
                            ],

                            // 4. Lower Ecosystem Strip: Daily MindSpark + Featured Communities + Popular Topics
                            if (isWide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: _DailyMindSparkWidget(
                                      service: mindsparkService,
                                      onOpen: () => context.go('/mindspark'),
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    flex: 4,
                                    child: _FeaturedCommunitiesWidget(
                                      service: communityService,
                                      onOpen: () => context.go('/community'),
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    flex: 3,
                                    child: _PopularTopicsWidget(
                                      tags: popularTags.take(10).toList(),
                                      onTapTag: () => context.go('/explore'),
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              _DailyMindSparkWidget(
                                service: mindsparkService,
                                onOpen: () => context.go('/mindspark'),
                              ),
                              const SizedBox(height: 16),
                              _FeaturedCommunitiesWidget(
                                service: communityService,
                                onOpen: () => context.go('/community'),
                              ),
                              const SizedBox(height: 16),
                              _PopularTopicsWidget(
                                tags: popularTags.take(10).toList(),
                                onTapTag: () => context.go('/explore'),
                              ),
                            ],
                            const SizedBox(height: 36),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeroUniverseBanner extends StatelessWidget {
  final String userAlias;
  final bool isWide;
  final VoidCallback onShare;
  final VoidCallback onExplore;
  final VoidCallback onUniverse;

  const _HeroUniverseBanner({
    required this.userAlias,
    required this.isWide,
    required this.onShare,
    required this.onExplore,
    required this.onUniverse,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepIndigo.withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(
              child: MindMeshNetworkGraphic(height: isWide ? 248 : 290),
            ),
            Padding(
              padding: EdgeInsets.all(isWide ? 32 : 22),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWide ? 620 : double.infinity),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.shield_outlined,
                                size: 14,
                                color: Color(0xFF7DF7E8),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                userAlias,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.secondary.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Every idea deserves a place to grow.',
                            style: TextStyle(
                              color: Color(0xFF9BF9EE),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppConstants.appHeroHeadline,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isWide ? 34 : 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppConstants.appHeroSubtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.84),
                        fontSize: isWide ? 15 : 13.5,
                        height: 1.48,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: onShare,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Share Idea'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.deepIndigo,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 13,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: onExplore,
                          icon: const Icon(
                            Icons.explore_outlined,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Explore Ideas',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: onUniverse,
                          icon: const Icon(
                            Icons.hub_rounded,
                            size: 18,
                            color: Color(0xFF7DF7E8),
                          ),
                          label: const Text(
                            'Idea Universe',
                            style: TextStyle(color: Color(0xFF7DF7E8)),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.08),
                            side: BorderSide(
                              color: AppTheme.secondary.withValues(alpha: 0.55),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? color : AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? color : AppTheme.divider,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : color,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppTheme.textMain,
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

class _ResponsiveIdeaGrid extends StatelessWidget {
  final List<IdeaModel> ideas;
  final int crossAxisCount;
  final IdeaCardVariant variant;
  final String? currentUserId;
  final List<String> bookmarkedIds;
  final void Function(String ideaId) onUpvote;
  final void Function(String ideaId) onBookmark;

  const _ResponsiveIdeaGrid({
    required this.ideas,
    required this.crossAxisCount,
    required this.variant,
    required this.currentUserId,
    required this.bookmarkedIds,
    required this.onUpvote,
    required this.onBookmark,
  });

  @override
  Widget build(BuildContext context) {
    if (crossAxisCount <= 1) {
      return Column(
        children: ideas
            .map(
              (idea) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: MindMeshIdeaCard(
                  idea: idea,
                  currentUserId: currentUserId,
                  isBookmarked: bookmarkedIds.contains(idea.id),
                  variant: variant,
                  onUpvote: () => onUpvote(idea.id),
                  onBookmark: () => onBookmark(idea.id),
                ),
              ),
            )
            .toList(),
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < ideas.length; i += crossAxisCount) {
      final slice = ideas.skip(i).take(crossAxisCount).toList();
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int j = 0; j < crossAxisCount; j++) ...[
                if (j > 0) const SizedBox(width: 16),
                Expanded(
                  child: j < slice.length
                      ? MindMeshIdeaCard(
                          idea: slice[j],
                          currentUserId: currentUserId,
                          isBookmarked: bookmarkedIds.contains(slice[j].id),
                          variant: variant,
                          onUpvote: () => onUpvote(slice[j].id),
                          onBookmark: () => onBookmark(slice[j].id),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _DailyMindSparkWidget extends StatelessWidget {
  final MindSparkService service;
  final VoidCallback onOpen;

  const _DailyMindSparkWidget({
    required this.service,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MindSparkModel>(
      stream: service.getChallengeStream(cadence: 'daily'),
      builder: (context, snap) {
        final challenge = snap.data ??
            MindSparkService.defaultChallengeForCadence('daily');
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.deepIndigo, Color(0xFF392E8A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.secondary.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded,
                            size: 14, color: Color(0xFF7DF7E8)),
                        SizedBox(width: 4),
                        Text(
                          'DAILY MINDSPARK',
                          style: TextStyle(
                            color: Color(0xFF7DF7E8),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${challenge.submissionCount} entries',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                challenge.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                challenge.prompt,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onOpen,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Join Daily Challenge'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeaturedCommunitiesWidget extends StatelessWidget {
  final CommunityService service;
  final VoidCallback onOpen;

  const _FeaturedCommunitiesWidget({
    required this.service,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded,
                  color: AppTheme.primary, size: 19),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Featured Communities',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepIndigo,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpen,
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<CommunityGroupModel>>(
            stream: service.getCommunitiesStream(),
            builder: (context, snap) {
              final groups = snap.data ?? [];
              if (groups.isEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'No topic communities created yet. Start the first group for AI Innovators, Student Thinkers, or Startup Lab.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textMuted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Create Community'),
                    ),
                  ],
                );
              }
              return Column(
                children: groups.take(3).map((g) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: CircleAvatar(
                      radius: 17,
                      backgroundColor:
                          AppConstants.colorForCategory(g.category)
                              .withValues(alpha: 0.14),
                      child: Icon(
                        AppConstants.iconForCategory(g.category),
                        size: 16,
                        color: AppConstants.colorForCategory(g.category),
                      ),
                    ),
                    title: Text(
                      g.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      '${g.memberCount} members · ${g.category}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onTap: onOpen,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PopularTopicsWidget extends StatelessWidget {
  final List<MapEntry<String, int>> tags;
  final VoidCallback onTapTag;

  const _PopularTopicsWidget({
    required this.tags,
    required this.onTapTag,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.tag_rounded, color: AppTheme.secondary, size: 19),
              SizedBox(width: 8),
              Text(
                'Popular Topics',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepIndigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (tags.isEmpty)
            const Text(
              'Tags will appear here as users publish tagged ideas.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
            )
          else
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: tags.map((e) {
                return ActionChip(
                  onPressed: onTapTag,
                  backgroundColor: AppTheme.background,
                  side: const BorderSide(color: AppTheme.divider),
                  label: Text(
                    '#${e.key} (${e.value})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
