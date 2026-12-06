import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'services/idea_service.dart';
import 'services/social_service.dart';
import 'services/mindspark_service.dart';
import 'services/collaboration_service.dart';
import 'services/messaging_service.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_router.dart';

class MindMeshApp extends StatelessWidget {
  const MindMeshApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        Provider(create: (_) => IdeaService()),
        ChangeNotifierProvider(create: (_) => SocialService()),
        Provider(create: (_) => MindSparkService()),
        Provider(create: (_) => CollaborationService()),
        Provider(create: (_) => MessagingService()),
      ],
      child: Builder(
        builder: (context) {
          final authService = Provider.of<AuthService>(context);
          final router = AppRouter.router(authService);

          return MaterialApp.router(
            title: 'MindMesh',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            routerConfig: router,
          );
        },
      ),
    );
  }
}
