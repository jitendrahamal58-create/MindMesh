import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/social_service.dart';
import '../../models/social_relationship_model.dart';
import '../../widgets/network_illustration.dart';
import '../../core/theme/app_theme.dart';
import 'views/discover_view.dart';
import 'views/friends_view.dart';
import 'views/requests_view.dart';
import 'views/followers_view.dart';
import 'views/following_view.dart';

class CommunityScreen extends StatefulWidget {
  final int initialTabIndex;
  const CommunityScreen({super.key, this.initialTabIndex = 0});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentIndex = 2; // Bottom nav index for Community

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this, initialIndex: widget.initialTabIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('🌐 ', style: TextStyle(fontSize: 20)),
            Text('MindMesh Community'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/notifications'),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: AppTheme.primary,
              unselectedLabelColor: AppTheme.textMuted,
              indicatorColor: AppTheme.primary,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              tabs: [
                const Tab(text: 'Discover'),
                Row(
                  children: [
                    const Tab(text: 'Friends'),
                    if (user != null && user.friendsCount > 0) ...[
                      const SizedBox(width: 4),
                      _buildBadge('${user.friendsCount}', AppTheme.success),
                    ],
                  ],
                ),
                StreamBuilder<List<FriendRequestModel>>(
                  stream: user == null
                      ? Stream.value([])
                      : socialService.getIncomingFriendRequestsStream(user.uid),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return Row(
                      children: [
                        const Tab(text: 'Requests'),
                        if (count > 0) ...[
                          const SizedBox(width: 4),
                          _buildBadge('$count', AppTheme.error),
                        ],
                      ],
                    );
                  },
                ),
                Row(
                  children: [
                    const Tab(text: 'Followers'),
                    if (user != null && user.followerCount > 0) ...[
                      const SizedBox(width: 4),
                      _buildBadge('${user.followerCount}', AppTheme.primary),
                    ],
                  ],
                ),
                Row(
                  children: [
                    const Tab(text: 'Following'),
                    if (user != null && user.followingCount > 0) ...[
                      const SizedBox(width: 4),
                      _buildBadge('${user.followingCount}', AppTheme.secondary),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Hero Banner with Constellation Artwork
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.deepIndigo],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  const MindMeshNetworkGraphic(height: 72),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'Anonymous Network Hub ✨',
                                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Connect with creative minds, build real friendships anonymously.',
                                style: TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const Text('🥷', style: TextStyle(fontSize: 28)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  DiscoverView(),
                  FriendsView(),
                  RequestsView(),
                  FollowersView(),
                  FollowingView(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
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
          BottomNavigationBarItem(icon: Icon(Icons.explore_rounded), label: 'Explore'),
          BottomNavigationBarItem(icon: Icon(Icons.people_alt_rounded), label: 'Community'),
          BottomNavigationBarItem(icon: Icon(Icons.bookmark_outline_rounded), label: 'Saved'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
