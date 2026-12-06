import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/explore/explore_screen.dart';
import '../screens/community/community_screen.dart';
import '../screens/create/create_idea_screen.dart';
import '../screens/idea/idea_detail_screen.dart';
import '../screens/saved/saved_ideas_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/ai_assistant/ai_brainstorm_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/mindspark/mindspark_screen.dart';
import '../screens/universe/idea_universe_screen.dart';
import '../screens/collaboration/brainstorm_room_screen.dart';
import '../screens/messaging/direct_chat_screen.dart';
import '../models/idea_model.dart';

class AppRouter {
  static GoRouter router(AuthService authService) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: authService,
      redirect: (context, state) {
        final isLoggedIn = authService.isAuthenticated;
        final isAuthRoute = state.uri.path.startsWith('/login') ||
            state.uri.path.startsWith('/register') ||
            state.uri.path.startsWith('/forgot-password') ||
            state.uri.path.startsWith('/onboarding') ||
            state.uri.path.startsWith('/splash');

        if (!isLoggedIn && !isAuthRoute && state.uri.path != '/') {
          return '/login';
        }
        if (isLoggedIn && (state.uri.path == '/login' || state.uri.path == '/register' || state.uri.path == '/onboarding')) {
          return '/home';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/explore',
          builder: (context, state) => const ExploreScreen(),
        ),
        GoRoute(
          path: '/mindspark',
          builder: (context, state) => const MindSparkScreen(),
        ),
        GoRoute(
          path: '/universe',
          builder: (context, state) => const IdeaUniverseScreen(),
        ),
        GoRoute(
          path: '/community',
          builder: (context, state) {
            final tabIndex = state.extra is int ? state.extra as int : 0;
            return CommunityScreen(initialTabIndex: tabIndex);
          },
        ),
        GoRoute(
          path: '/room/:roomId',
          builder: (context, state) {
            final roomId = state.pathParameters['roomId'] ?? 'room_ai_lab';
            return BrainstormRoomScreen(roomId: roomId);
          },
        ),
        GoRoute(
          path: '/chat/:targetUserId',
          builder: (context, state) {
            final targetUserId = state.pathParameters['targetUserId'] ?? '';
            final extraMap = state.extra as Map<String, dynamic>?;
            final targetUserAlias = extraMap?['targetUserAlias'] ?? 'Anonymous Friend';
            return DirectChatScreen(
              targetUserId: targetUserId,
              targetUserAlias: targetUserAlias,
            );
          },
        ),
        GoRoute(
          path: '/create',
          builder: (context, state) => const CreateIdeaScreen(),
        ),
        GoRoute(
          path: '/idea-detail',
          builder: (context, state) {
            final idea = state.extra as IdeaModel;
            return IdeaDetailScreen(idea: idea);
          },
        ),
        GoRoute(
          path: '/saved',
          builder: (context, state) => const SavedIdeasScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/user-profile/:userId',
          builder: (context, state) {
            final userId = state.pathParameters['userId'];
            return ProfileScreen(targetUserId: userId);
          },
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/admin',
          builder: (context, state) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/ai-assistant',
          builder: (context, state) => const AiBrainstormScreen(),
        ),
        GoRoute(
          path: '/notifications',
          builder: (context, state) => const NotificationsScreen(),
        ),
      ],
    );
  }
}
