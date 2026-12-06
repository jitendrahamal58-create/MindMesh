import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_router.dart';
import 'services/auth_service.dart';
import 'services/collaboration_service.dart';
import 'services/community_service.dart';
import 'services/idea_service.dart';
import 'services/messaging_service.dart';
import 'services/mindspark_service.dart';
import 'services/social_service.dart';

class MindMeshApp extends StatefulWidget {
  const MindMeshApp({super.key});

  @override
  State<MindMeshApp> createState() => _MindMeshAppState();
}

class _MindMeshAppState extends State<MindMeshApp> {
  late final AuthService _authService;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    // Memoized GoRouter instance: NEVER recreated when AuthService notifies listeners!
    _router = AppRouter.createRouter(_authService);
  }

  @override
  void dispose() {
    _router.dispose();
    _authService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authService),
        Provider(create: (_) => IdeaService()),
        ChangeNotifierProvider(create: (_) => SocialService()),
        Provider(create: (_) => MindSparkService()),
        Provider(create: (_) => CollaborationService()),
        Provider(create: (_) => MessagingService()),
        Provider(create: (_) => CommunityService()),
      ],
      child: Consumer<AuthService>(
        builder: (context, auth, _) {
          return MaterialApp.router(
            title: 'MindMesh — Anonymous AI Idea Universe',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: auth.themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
