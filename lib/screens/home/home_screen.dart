import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../models/idea_model.dart';
import '../../widgets/mindmesh_avatar.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/network_illustration.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = 'All';
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          children: [
            const Text('🧠 ', style: TextStyle(fontSize: 22)),
            Text(AppConstants.appName, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
        actions: [
          IconButton(
            icon: const Text('⚡', style: TextStyle(fontSize: 18)),
            tooltip: 'Daily MindSpark',
            onPressed: () => context.push('/mindspark'),
          ),
          IconButton(
            icon: const Text('🌌', style: TextStyle(fontSize: 18)),
            tooltip: 'Idea Universe',
            onPressed: () => context.push('/universe'),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/notifications'),
          ),
          IconButton(
            icon: const Icon(Icons.smart_toy_outlined),
            onPressed: () => context.push('/ai-assistant'),
            tooltip: 'AI Brainstorm Assistant',
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth > 850;

          return Row(
            children: [
              // Desktop Navigation Rail / Side Panel
              if (isDesktop)
                NavigationRail(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                    if (index == 0) context.go('/home');
                    if (index == 1) context.go('/explore');
                    if (index == 2) context.go('/community');
                    if (index == 3) context.go('/saved');
                    if (index == 4) context.go('/profile');
                  },
                  labelType: NavigationRailLabelType.all,
                  selectedIconTheme: const IconThemeData(color: AppTheme.primary),
                  selectedLabelTextStyle: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 12),
                  unselectedLabelTextStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  destinations: const [
                    NavigationRailDestination(icon: Icon(Icons.home_filled), label: Text('Home')),
                    NavigationRailDestination(icon: Icon(Icons.explore_rounded), label: Text('Explore')),
                    NavigationRailDestination(icon: Icon(Icons.people_alt_rounded), label: Text('Community')),
                    NavigationRailDestination(icon: Icon(Icons.bookmark_rounded), label: Text('Saved')),
                    NavigationRailDestination(icon: Icon(Icons.person_rounded), label: Text('Profile')),
                  ],
                ),
              if (isDesktop) const VerticalDivider(width: 1),

              // Main Responsive Body Content
              Expanded(
                child: SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // PROOF TEST VERIFICATION LABEL
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'MINDMESH BUILD VERIFICATION',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),

                        // Sophisticated Animated Constellation Hero Banner
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.deepIndigo, AppTheme.primary, AppTheme.primaryDark],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primary.withValues(alpha: 0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              const MindMeshNetworkGraphic(height: 180),
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.18),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Hello, ${user?.anonymousAlias ?? 'Thinker'} ✨',
                                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppTheme.secondary.withValues(alpha: 0.25),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.5)),
                                          ),
                                          child: const Text('⚡ MindSpark Live', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Every idea deserves a place to grow.',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        height: 1.25,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Share revolutionary concepts anonymously, discover connected networks, and brainstorm with AI co-pilots.',
                                      style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                                    ),
                                    const SizedBox(height: 18),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 8,
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: () => context.push('/create'),
                                          icon: const Icon(Icons.add_rounded, size: 18),
                                          label: const Text('Share Idea 🚀', style: TextStyle(fontWeight: FontWeight.bold)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            foregroundColor: AppTheme.primary,
                                            minimumSize: const Size(130, 42),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () => context.push('/universe'),
                                          icon: const Icon(Icons.blur_on_rounded, size: 18, color: Colors.white),
                                          label: const Text('Idea Universe 🌌', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                          style: OutlinedButton.styleFrom(
                                            side: BorderSide(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
                                            minimumSize: const Size(130, 42),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Category Filter Chips
                        SizedBox(
                          height: 48,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            children: [
                              _buildCategoryChip('All', '✨'),
                              ...AppConstants.categories.map((cat) => _buildCategoryChip(cat, AppConstants.categoryIcons[cat] ?? '💡')),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Section Header
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                          child: Row(
                            children: [
                              Text(
                                _selectedCategory == 'All' ? 'Trending Ideas & Concepts' : '$_selectedCategory Ideas',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textMain),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: () => context.push('/explore'),
                                icon: const Icon(Icons.explore_rounded, size: 16, color: AppTheme.primary),
                                label: const Text('Explore All', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                              ),
                            ],
                          ),
                        ),

                        // Stream Feed Ideas Grid
                        StreamBuilder<List<IdeaModel>>(
                          stream: ideaService.getIdeasStream(category: _selectedCategory),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Padding(
                                padding: EdgeInsets.all(40),
                                child: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
                              );
                            }

                            final ideas = snapshot.data ?? [];

                            if (ideas.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.all(32),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text('📭', style: TextStyle(fontSize: 48)),
                                      const SizedBox(height: 12),
                                      const Text('No ideas in this category yet.', style: TextStyle(color: AppTheme.textMuted, fontSize: 16, fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: () => context.push('/create'),
                                        style: ElevatedButton.styleFrom(minimumSize: const Size(160, 44)),
                                        child: const Text('Be the first to share'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            final columnCount = isDesktop ? 2 : 1;

                            if (columnCount > 1) {
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  childAspectRatio: 1.55,
                                ),
                                itemCount: ideas.length,
                                itemBuilder: (context, index) {
                                  return _buildIdeaCard(context, ideas[index], user?.uid, user?.bookmarkedIdeaIds, ideaService);
                                },
                              );
                            }

                            return ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                              itemCount: ideas.length,
                              itemBuilder: (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildIdeaCard(context, ideas[index], user?.uid, user?.bookmarkedIdeaIds, ideaService),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: MediaQuery.of(context).size.width <= 850
          ? BottomNavigationBar(
              currentIndex: _currentIndex,
              selectedItemColor: AppTheme.primary,
              unselectedItemColor: AppTheme.textMuted,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
                if (index == 0) context.go('/home');
                if (index == 1) context.go('/explore');
                if (index == 2) context.go('/community');
                if (index == 3) context.go('/saved');
                if (index == 4) context.go('/profile');
              },
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Home'),
                BottomNavigationBarItem(icon: Icon(Icons.explore_outlined), label: 'Explore'),
                BottomNavigationBarItem(icon: Icon(Icons.people_alt_outlined), label: 'Community'),
                BottomNavigationBarItem(icon: Icon(Icons.bookmark_outline), label: 'Saved'),
                BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
              ],
            )
          : null,
    );
  }

  Widget _buildIdeaCard(
    BuildContext context,
    IdeaModel idea,
    String? currentUserId,
    List<String>? bookmarkedIds,
    IdeaService ideaService,
  ) {
    final isUpvoted = currentUserId != null && idea.upvotedUserIds.contains(currentUserId);
    final isBookmarked = bookmarkedIds != null && bookmarkedIds.contains(idea.id);

    return PremiumGlassCard(
      onTap: () => context.push('/idea-detail', extra: idea),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MindMeshAvatar(seed: idea.anonymousAlias, radius: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  idea.anonymousAlias,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textMain),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${AppConstants.categoryIcons[idea.category] ?? '💡'} ${idea.category}',
                  style: const TextStyle(color: AppTheme.primary, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            idea.title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textMain, height: 1.3),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              idea.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.4),
            ),
          ),
          if (idea.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: idea.tags.take(3).map((tag) {
                return Text('#$tag', style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600));
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              InkWell(
                onTap: currentUserId == null ? null : () => ideaService.toggleUpvote(idea.id, currentUserId),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isUpvoted ? AppTheme.primary : AppTheme.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isUpvoted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                        size: 15,
                        color: isUpvoted ? Colors.white : AppTheme.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${idea.upvotes}',
                        style: TextStyle(
                          color: isUpvoted ? Colors.white : AppTheme.textMain,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Row(
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: AppTheme.textMuted),
                  const SizedBox(width: 6),
                  Text('${idea.commentCount}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: isBookmarked ? AppTheme.primary : AppTheme.textMuted,
                  size: 20,
                ),
                onPressed: currentUserId == null ? null : () => ideaService.toggleBookmark(currentUserId, idea.id),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String category, String emoji) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$emoji $category'),
        selected: isSelected,
        selectedColor: AppTheme.primary,
        backgroundColor: Colors.white,
        elevation: isSelected ? 2 : 0,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.textMain,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        onSelected: (selected) {
          setState(() {
            _selectedCategory = category;
          });
        },
      ),
    );
  }
}
