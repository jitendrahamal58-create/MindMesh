import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindmesh/core/theme/app_theme.dart';
import 'package:mindmesh/models/idea_model.dart';
import 'package:mindmesh/screens/auth/login_screen.dart';
import 'package:mindmesh/screens/auth/register_screen.dart';
import 'package:mindmesh/screens/onboarding/onboarding_screen.dart';
import 'package:mindmesh/widgets/design_system/mindmesh_logo.dart';
import 'package:mindmesh/widgets/idea_card.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;

    // Load local system/downloaded sans font so golden renders display real legible glyphs
    final candidates = [
      r'C:\Users\JITENDRA\.gemini\antigravity\brain\a7b83d39-1e1c-4fd2-90fd-69f316b9cb56\scratch\fonts\PlusJakartaSans.ttf',
      r'C:\Windows\Fonts\segoeui.ttf',
      r'C:\Windows\Fonts\arial.ttf',
    ];
    for (final p in candidates) {
      final f = File(p);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        final loader = FontLoader('MindMeshTestSans')
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
        break;
      }
    }

    // Load MaterialIcons font so Material icons render crisply in golden PNGs
    final iconFontCandidates = [
      r'C:\src\flutter_windows_3.50.1-stable\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf',
    ];
    for (final p in iconFontCandidates) {
      final f = File(p);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        final loader = FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
        break;
      }
    }
  });

  ThemeData testTheme() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'MindMeshTestSans',
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppTheme.primary,
        primary: AppTheme.primary,
        secondary: AppTheme.secondary,
        surface: AppTheme.surface,
        error: AppTheme.error,
      ),
      scaffoldBackgroundColor: AppTheme.background,
      dividerColor: AppTheme.divider,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppTheme.surface,
        elevation: 0,
        iconTheme: IconThemeData(color: AppTheme.textMain),
        titleTextStyle: TextStyle(
          fontFamily: 'MindMeshTestSans',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppTheme.textMain,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.deepIndigo,
          side: const BorderSide(color: AppTheme.divider, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppTheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppTheme.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppTheme.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppTheme.primary, width: 1.8),
        ),
      ),
    );
  }

  Future<void> pumpAndCapture(
    WidgetTester tester, {
    required Widget child,
    required Size size,
    required String goldenPath,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: testTheme(),
        home: child,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(goldenPath),
    );
  }

  testWidgets('Desktop 1440x900 LoginScreen render', (tester) async {
    await pumpAndCapture(
      tester,
      child: const LoginScreen(),
      size: const Size(1440, 900),
      goldenPath: '../docs/screenshots/desktop_1440_login.png',
    );
  });

  testWidgets('Desktop 1440x900 RegisterScreen render', (tester) async {
    await pumpAndCapture(
      tester,
      child: const RegisterScreen(initialAlias: 'QuietNova #408'),
      size: const Size(1440, 900),
      goldenPath: '../docs/screenshots/desktop_1440_register.png',
    );
  });

  testWidgets('Desktop 1440x900 OnboardingScreen render', (tester) async {
    await pumpAndCapture(
      tester,
      child: const OnboardingScreen(),
      size: const Size(1440, 900),
      goldenPath: '../docs/screenshots/desktop_1440_onboarding.png',
    );
  });

  testWidgets('Mobile 390x844 LoginScreen render', (tester) async {
    await pumpAndCapture(
      tester,
      child: const LoginScreen(),
      size: const Size(390, 844),
      goldenPath: '../docs/screenshots/mobile_390_login.png',
    );
  });

  testWidgets('Mobile 390x844 RegisterScreen render', (tester) async {
    await pumpAndCapture(
      tester,
      child: const RegisterScreen(initialAlias: 'QuietNova #408'),
      size: const Size(390, 844),
      goldenPath: '../docs/screenshots/mobile_390_register.png',
    );
  });

  testWidgets('Desktop 1440x900 MindMesh Design System & Idea Cards render',
      (tester) async {
    final ideas = [
      IdeaModel(
        id: 'preview_1',
        title: 'AI Study-Room Matching Network for University Students',
        description:
            'Match learners anonymously by course topic and quiet-level preference across campus buildings.',
        category: 'Artificial Intelligence',
        authorId: 'u1',
        anonymousAlias: 'QuietNova #408',
        tags: const ['ai', 'campus', 'collaboration'],
        upvotes: 28,
        upvotedUserIds: const ['u1'],
        commentCount: 9,
        remixCount: 3,
        createdAt: DateTime(2026, 11, 15),
      ),
      IdeaModel(
        id: 'preview_2',
        title: 'Zero-Waste QR Reusable Cafe Cup Network',
        description:
            'Track returnable campus cups with automated deposit refunds and sustainability credits.',
        category: 'Environment',
        authorId: 'u2',
        anonymousAlias: 'SilentSpark #219',
        tags: const ['sustainability', 'eco', 'campus'],
        upvotes: 19,
        upvotedUserIds: const [],
        commentCount: 4,
        parentIdeaId: 'preview_0',
        parentIdeaTitle: 'Green Campus Cafe Initiative',
        isRemix: true,
        createdAt: DateTime(2026, 11, 16),
      ),
    ];

    await pumpAndCapture(
      tester,
      size: const Size(1440, 900),
      goldenPath: '../docs/screenshots/desktop_1440_idea_cards.png',
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          title: const MindMeshLogo(size: 32),
        ),
        body: Padding(
          padding: const EdgeInsets.all(28),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MindMeshIdeaCard(
                  idea: ideas[0],
                  currentUserId: 'u1',
                  isBookmarked: true,
                  variant: IdeaCardVariant.featured,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: MindMeshIdeaCard(
                  idea: ideas[1],
                  currentUserId: 'u1',
                  isBookmarked: false,
                  variant: IdeaCardVariant.featured,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  });
}
