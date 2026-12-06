import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../models/idea_model.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/ai_assistant/ai_brainstorm_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/collaboration/brainstorm_room_screen.dart';
import '../screens/collaboration/rooms_hub_screen.dart';
import '../screens/community/community_screen.dart';
import '../screens/create/create_idea_screen.dart';
import '../screens/explore/explore_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/idea/idea_detail_screen.dart';
import '../screens/messaging/conversations_screen.dart';
import '../screens/messaging/direct_chat_screen.dart';
import '../screens/mindspark/mindspark_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/saved/saved_ideas_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/universe/idea_universe_screen.dart';
import '../services/auth_service.dart';
import '../widgets/design_system/empty_state.dart';

class AppRouter {
  static GoRouter createRouter(AuthService authService) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: authService,
      redirect: (context, state) {
        final isLoggedIn = authService.isAuthenticated;
        final path = state.uri.path;
        final isAuthRoute = path == '/' ||
            path.startsWith('/login') ||
            path.startsWith('/register') ||
            path.startsWith('/forgot-password') ||
            path.startsWith('/onboarding');

        if (!isLoggedIn && !isAuthRoute) {
          return '/login';
        }
        if (isLoggedIn &&
            (path == '/login' || path == '/register' || path == '/onboarding')) {
          return '/home';
        }
        return null;
      },
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Page Not Found')),
        body: MindMeshEmptyState(
          icon: Icons.explore_off_outlined,
          title: 'Route not found',
          subtitle: 'The requested MindMesh page (${state.uri}) does not exist.',
          actionLabel: 'Back to Home',
          onAction: () => context.go('/home'),
        ),
      ),
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
        GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
        GoRoute(
          path: '/forgot-password',
          builder: (_, _) => const ForgotPasswordScreen(),
        ),
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/explore', builder: (_, _) => const ExploreScreen()),
        GoRoute(path: '/mindspark', builder: (_, _) => const MindSparkScreen()),
        GoRoute(path: '/universe', builder: (_, _) => const IdeaUniverseScreen()),
        GoRoute(path: '/rooms', builder: (_, _) => const RoomsHubScreen()),
        GoRoute(
          path: '/room/:roomId',
          builder: (context, state) {
            final roomId = state.pathParameters['roomId'] ?? '';
            return BrainstormRoomScreen(roomId: roomId);
          },
        ),
        GoRoute(
          path: '/messages',
          builder: (_, _) => const ConversationsScreen(),
        ),
        GoRoute(
          path: '/chat/:targetUserId',
          builder: (context, state) {
            final targetUserId = state.pathParameters['targetUserId'] ?? '';
            final extraMap = state.extra as Map<String, dynamic>?;
            final alias =
                extraMap?['targetUserAlias']?.toString() ?? 'Anonymous Friend';
            return DirectChatScreen(
              targetUserId: targetUserId,
              targetUserAlias: alias,
            );
          },
        ),
        GoRoute(
          path: '/community',
          builder: (context, state) {
            final tabIndex = state.extra is int ? state.extra as int : 0;
            return CommunityScreen(initialTabIndex: tabIndex);
          },
        ),
        GoRoute(
          path: '/create',
          builder: (context, state) {
            final extra = state.extra as Map<String, dynamic>?;
            return CreateIdeaScreen(
              editingIdea: extra?['editingIdea'] as IdeaModel?,
              remixParent: extra?['remixParent'] as IdeaModel?,
            );
          },
        ),
        GoRoute(
          path: '/idea-detail',
          builder: (context, state) {
            final idea = state.extra as IdeaModel?;
            if (idea == null) return const HomeScreen();
            return IdeaDetailScreen(idea: idea);
          },
        ),
        GoRoute(path: '/saved', builder: (_, _) => const SavedIdeasScreen()),
        GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        GoRoute(
          path: '/user-profile/:userId',
          builder: (context, state) =>
              ProfileScreen(targetUserId: state.pathParameters['userId']),
        ),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        GoRoute(path: '/admin', builder: (_, _) => const AdminDashboardScreen()),
        GoRoute(
          path: '/ai-assistant',
          builder: (_, _) => const AiBrainstormScreen(),
        ),
        GoRoute(
          path: '/notifications',
          builder: (_, _) => const NotificationsScreen(),
        ),
      ],
    );
  }
}
