import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindmesh/core/theme/app_theme.dart';
import 'package:mindmesh/models/idea_model.dart';
import 'package:mindmesh/widgets/design_system/empty_state.dart';
import 'package:mindmesh/widgets/design_system/mindmesh_logo.dart';
import 'package:mindmesh/widgets/idea_card.dart';
import 'package:mindmesh/widgets/mindmesh_avatar.dart';

void main() {
  testWidgets('MindMeshLogo and MindMeshAvatar render cleanly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Column(
            children: [
              MindMeshLogo(size: 40),
              MindMeshAvatar(seed: 'Cosmic Thinker #408', radius: 28),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(MindMeshLogo), findsOneWidget);
    expect(find.byType(MindMeshAvatar), findsOneWidget);
    expect(find.text('MindMesh'), findsOneWidget);
  });

  testWidgets('MindMeshIdeaCard renders cleanly at mobile 360px width without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final sampleIdea = IdeaModel(
      id: 'idea_widget_1',
      title: 'Anonymous Peer Study Room Matcher for University Students',
      description: 'Matches students by course and quiet level without revealing personal names.',
      category: 'Artificial Intelligence',
      authorId: 'uid_test',
      anonymousAlias: 'QuietNova #108',
      tags: const ['ai', 'campus', 'study'],
      upvotes: 14,
      upvotedUserIds: const ['uid_test'],
      commentCount: 5,
      createdAt: DateTime(2026, 6, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: MindMeshIdeaCard(
              idea: sampleIdea,
              currentUserId: 'uid_test',
              isBookmarked: true,
              onUpvote: () {},
              onBookmark: () {},
              onRemix: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('QuietNova #108'), findsOneWidget);
    expect(find.text('Artificial Intelligence'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MindMeshEmptyState invokes CTA callback when tapped', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MindMeshEmptyState(
            icon: Icons.hub_outlined,
            title: 'Empty Universe',
            subtitle: 'Start sharing ideas.',
            actionLabel: 'Share Now',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Share Now'));
    expect(tapped, isTrue);
  });
}
