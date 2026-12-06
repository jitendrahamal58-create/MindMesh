import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/social_service.dart';
import '../mindmesh_avatar.dart';
import 'mindmesh_logo.dart';

class _NavDestination {
  final String route;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSignature;

  const _NavDestination({
    required this.route,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.isSignature = false,
  });
}

class MindMeshShell extends StatelessWidget {
  final String activeRoute;
  final String? pageTitle;
  final Widget child;
  final List<Widget>? appBarActions;
  final Widget? floatingActionButton;

  const MindMeshShell({
    super.key,
    required this.activeRoute,
    this.pageTitle,
    required this.child,
    this.appBarActions,
    this.floatingActionButton,
  });

  static const List<_NavDestination> _destinations = [
    _NavDestination(
      route: '/home',
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _NavDestination(
      route: '/explore',
      label: 'Explore',
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
    ),
    _NavDestination(
      route: '/community',
      label: 'Community',
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups_rounded,
    ),
    _NavDestination(
      route: '/universe',
      label: 'Idea Universe',
      icon: Icons.hub_outlined,
      activeIcon: Icons.hub_rounded,
      isSignature: true,
    ),
    _NavDestination(
      route: '/ai-assistant',
      label: 'AI Studio',
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
      isSignature: true,
    ),
    _NavDestination(
      route: '/mindspark',
      label: 'Daily MindSpark',
      icon: Icons.bolt_outlined,
      activeIcon: Icons.bolt_rounded,
    ),
    _NavDestination(
      route: '/rooms',
      label: 'Brainstorm Rooms',
      icon: Icons.dashboard_customize_outlined,
      activeIcon: Icons.dashboard_customize_rounded,
    ),
    _NavDestination(
      route: '/messages',
      label: 'Messages',
      icon: Icons.forum_outlined,
      activeIcon: Icons.forum_rounded,
    ),
    _NavDestination(
      route: '/saved',
      label: 'Saved',
      icon: Icons.bookmark_outline_rounded,
      activeIcon: Icons.bookmark_rounded,
    ),
    _NavDestination(
      route: '/profile',
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
    _NavDestination(
      route: '/settings',
      label: 'Settings',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
    ),
  ];

  int _mobileTabIndex() {
    switch (activeRoute) {
      case '/home':
        return 0;
      case '/explore':
        return 1;
      case '/community':
        return 2;
      case '/ai-assistant':
        return 3;
      case '/profile':
        return 4;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final social = Provider.of<SocialService>(context, listen: false);
    final user = auth.currentUser;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 960;
        final isTablet = constraints.maxWidth >= 680 && !isDesktop;

        if (isDesktop) {
          return Scaffold(
            backgroundColor: AppTheme.background,
            floatingActionButton: floatingActionButton,
            body: Row(
              children: [
                _DesktopSidebar(
                  activeRoute: activeRoute,
                  destinations: _destinations,
                  userAlias: user?.anonymousAlias ?? 'Anonymous Thinker',
                  avatarSeed: user?.avatarSeed ?? 'mindmesh',
                  isAdmin: user?.isAdmin ?? false,
                  userId: user?.uid,
                  socialService: social,
                ),
                Expanded(
                  child: Column(
                    children: [
                      _DesktopTopBar(
                        title: pageTitle,
                        userId: user?.uid,
                        socialService: social,
                        extraActions: appBarActions,
                      ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        if (isTablet) {
          final idx = _destinations.indexWhere((d) => d.route == activeRoute);
          return Scaffold(
            backgroundColor: AppTheme.background,
            floatingActionButton: floatingActionButton,
            body: Row(
              children: [
                Container(
                  width: 82,
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(right: BorderSide(color: AppTheme.divider)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () => context.go('/home'),
                        child: const MindMeshLogo(size: 38, showWordmark: false),
                      ),
                      const SizedBox(height: 16),
                      IconButton.filled(
                        onPressed: () => context.push('/create'),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                        ),
                        tooltip: 'Share Idea',
                        icon: const Icon(Icons.add_rounded),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView.builder(
                          itemCount: _destinations.length,
                          itemBuilder: (context, i) {
                            final d = _destinations[i];
                            final selected = i == idx;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 3,
                              ),
                              child: Tooltip(
                                message: d.label,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => context.go(d.route),
                                  child: Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppTheme.primarySoft
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      selected ? d.activeIcon : d.icon,
                                      color: selected
                                          ? AppTheme.primary
                                          : AppTheme.textMuted,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _DesktopTopBar(
                        title: pageTitle,
                        userId: user?.uid,
                        socialService: social,
                        extraActions: appBarActions,
                      ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // Mobile Layout (< 680px)
        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            backgroundColor: AppTheme.surface,
            title: pageTitle != null
                ? Text(pageTitle!)
                : const MindMeshLogo(size: 30, showWordmark: true),
            actions: [
              IconButton(
                icon: const Icon(Icons.hub_outlined, color: AppTheme.deepIndigo),
                tooltip: 'Idea Universe',
                onPressed: () => context.go('/universe'),
              ),
              IconButton(
                icon: const Icon(Icons.bolt_rounded, color: AppTheme.secondary),
                tooltip: 'Daily MindSpark',
                onPressed: () => context.go('/mindspark'),
              ),
              _NotificationBell(userId: user?.uid, socialService: social),
              if (appBarActions != null) ...appBarActions!,
            ],
          ),
          drawer: Drawer(
            backgroundColor: AppTheme.surface,
            child: _DesktopSidebar(
              activeRoute: activeRoute,
              destinations: _destinations,
              userAlias: user?.anonymousAlias ?? 'Anonymous Thinker',
              avatarSeed: user?.avatarSeed ?? 'mindmesh',
              isAdmin: user?.isAdmin ?? false,
              userId: user?.uid,
              socialService: social,
              inDrawer: true,
            ),
          ),
          body: child,
          floatingActionButton: floatingActionButton ??
              FloatingActionButton(
                onPressed: () => context.push('/create'),
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                tooltip: 'Share Idea',
                child: const Icon(Icons.add_rounded),
              ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _mobileTabIndex(),
            backgroundColor: AppTheme.surface,
            indicatorColor: AppTheme.primarySoft,
            height: 64,
            onDestinationSelected: (i) {
              const routes = [
                '/home',
                '/explore',
                '/community',
                '/ai-assistant',
                '/profile',
              ];
              context.go(routes[i]);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded, color: AppTheme.primary),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon:
                    Icon(Icons.explore_rounded, color: AppTheme.primary),
                label: 'Explore',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon:
                    Icon(Icons.groups_rounded, color: AppTheme.primary),
                label: 'Community',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon:
                    Icon(Icons.auto_awesome_rounded, color: AppTheme.primary),
                label: 'AI Studio',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon:
                    Icon(Icons.person_rounded, color: AppTheme.primary),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final String activeRoute;
  final List<_NavDestination> destinations;
  final String userAlias;
  final String avatarSeed;
  final bool isAdmin;
  final String? userId;
  final SocialService socialService;
  final bool inDrawer;

  const _DesktopSidebar({
    required this.activeRoute,
    required this.destinations,
    required this.userAlias,
    required this.avatarSeed,
    required this.isAdmin,
    required this.userId,
    required this.socialService,
    this.inDrawer = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: inDrawer
            ? null
            : const Border(right: BorderSide(color: AppTheme.divider)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 14),
              child: InkWell(
                onTap: () {
                  if (inDrawer) Navigator.pop(context);
                  context.go('/home');
                },
                borderRadius: BorderRadius.circular(12),
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: MindMeshLogo(size: 36, showWordmark: true),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (inDrawer) Navigator.pop(context);
                    context.push('/create');
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Share Idea'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  ...destinations.map((dest) {
                    final selected = activeRoute == dest.route;
                    return _SidebarNavItem(
                      destination: dest,
                      selected: selected,
                      onTap: () {
                        if (inDrawer) Navigator.pop(context);
                        context.go(dest.route);
                      },
                    );
                  }),
                  if (isAdmin) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                      child: Divider(height: 1),
                    ),
                    _SidebarNavItem(
                      destination: const _NavDestination(
                        route: '/admin',
                        label: 'Admin Moderation',
                        icon: Icons.admin_panel_settings_outlined,
                        activeIcon: Icons.admin_panel_settings_rounded,
                      ),
                      selected: activeRoute == '/admin',
                      onTap: () {
                        if (inDrawer) Navigator.pop(context);
                        context.go('/admin');
                      },
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: InkWell(
                onTap: () {
                  if (inDrawer) Navigator.pop(context);
                  context.go('/profile');
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: Row(
                    children: [
                      MindMeshAvatar(seed: avatarSeed, radius: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userAlias,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMain,
                              ),
                            ),
                            const Text(
                              'Anonymous Identity',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppTheme.secondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 16,
                        color: AppTheme.secondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final _NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.destination.isSignature
        ? AppTheme.secondary
        : AppTheme.primary;
    final bgColor = widget.selected
        ? activeColor.withValues(alpha: 0.11)
        : (_hovered ? AppTheme.background : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    widget.selected
                        ? widget.destination.activeIcon
                        : widget.destination.icon,
                    size: 19,
                    color: widget.selected ? activeColor : AppTheme.textMuted,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      widget.destination.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            widget.selected ? FontWeight.w700 : FontWeight.w500,
                        color:
                            widget.selected ? activeColor : AppTheme.textMain,
                      ),
                    ),
                  ),
                  if (widget.destination.isSignature && !widget.selected)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppTheme.secondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopTopBar extends StatelessWidget {
  final String? title;
  final String? userId;
  final SocialService socialService;
  final List<Widget>? extraActions;

  const _DesktopTopBar({
    this.title,
    required this.userId,
    required this.socialService,
    this.extraActions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(bottom: BorderSide(color: AppTheme.divider)),
      ),
      child: Row(
        children: [
          if (title != null)
            Text(
              title!,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.deepIndigo,
                letterSpacing: -0.2,
              ),
            )
          else
            InkWell(
              onTap: () => context.go('/explore'),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 340,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.divider),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search_rounded, size: 18, color: AppTheme.textSubtle),
                    SizedBox(width: 8),
                    Text(
                      'Search ideas, tags, communities...',
                      style: TextStyle(fontSize: 13, color: AppTheme.textSubtle),
                    ),
                  ],
                ),
              ),
            ),
          const Spacer(),
          if (extraActions != null) ...extraActions!,
          OutlinedButton.icon(
            onPressed: () => context.go('/ai-assistant'),
            icon: const Icon(Icons.auto_awesome_rounded,
                size: 16, color: AppTheme.secondary),
            label: const Text('AI Co-Pilot'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              side: BorderSide(color: AppTheme.secondary.withValues(alpha: 0.4)),
            ),
          ),
          const SizedBox(width: 10),
          _NotificationBell(userId: userId, socialService: socialService),
        ],
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  final String? userId;
  final SocialService socialService;

  const _NotificationBell({
    required this.userId,
    required this.socialService,
  });

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return IconButton(
        icon: const Icon(Icons.notifications_none_rounded),
        onPressed: () => context.push('/notifications'),
      );
    }

    return StreamBuilder<int>(
      stream: socialService.getUnreadNotificationCountStream(userId!),
      builder: (context, snap) {
        final unread = snap.data ?? 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded),
              tooltip: 'Notifications',
              onPressed: () => context.push('/notifications'),
            ),
            if (unread > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppTheme.error,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
