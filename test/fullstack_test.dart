import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mindmesh/core/constants/app_constants.dart';
import 'package:mindmesh/models/community_group_model.dart';
import 'package:mindmesh/models/idea_model.dart';
import 'package:mindmesh/models/user_model.dart';
import 'package:mindmesh/screens/universe/idea_universe_screen.dart';
import 'package:mindmesh/services/gemini_service.dart';
import 'package:mindmesh/services/idea_service.dart';
import 'package:mindmesh/services/messaging_service.dart';

void main() {
  group('Security & Privacy Isolation Tests', () {
    test('UserModel.toPublicJson NEVER leaks private email or real name', () {
      final user = UserModel(
        uid: 'uid_alice',
        name: 'Alice Realname',
        email: 'alice@private.edu',
        anonymousAlias: 'QuietNova #402',
        isAdmin: false,
        bookmarkedIdeaIds: const [],
        createdAt: DateTime(2026, 1, 1),
      );

      final publicJson = user.toPublicJson();
      final privateJson = user.toPrivateJson();

      expect(publicJson.containsKey('email'), isFalse);
      expect(publicJson.containsKey('name'), isFalse);
      expect(publicJson['anonymousAlias'], 'QuietNova #402');
      expect(privateJson['email'], 'alice@private.edu');
      expect(privateJson['name'], 'Alice Realname');
    });

    test('UserModel supports isAdmin and profileTheme serialization', () {
      final admin = UserModel(
        uid: 'admin_1',
        name: 'Admin',
        email: 'admin@mindmesh.app',
        anonymousAlias: 'Chief Mod #001',
        profileTheme: 'midnight',
        isAdmin: true,
        xp: 250,
        achievements: const ['first_idea'],
        bookmarkedIdeaIds: const ['idea_1'],
        createdAt: DateTime.now(),
      );

      final json = admin.toJson();
      expect(json['isAdmin'], isTrue);
      expect(json['profileTheme'], 'midnight');
      expect(json['xp'], 250);
      expect(json['achievements'], ['first_idea']);
    });
  });

  group('Idea Discovery, Keywords, Related & Idea Universe Graph Tests', () {
    final ideaA = IdeaModel(
      id: 'idea_a',
      title: 'AI Study Room Matcher',
      description: 'Matches campus students anonymously by study style.',
      category: 'Artificial Intelligence',
      authorId: 'user_a',
      anonymousAlias: 'SilentSpark #101',
      tags: const ['campus', 'ai', 'study'],
      upvotes: 12,
      upvotedUserIds: const ['user_b'],
      commentCount: 3,
      createdAt: DateTime(2026, 5, 1),
    );

    final ideaB = IdeaModel(
      id: 'idea_b',
      title: 'AI Study Room Matcher (Mobile Remix)',
      description: 'Adds live quiet-level indicators for university libraries.',
      category: 'Artificial Intelligence',
      authorId: 'user_b',
      anonymousAlias: 'EchoMind #202',
      tags: const ['campus', 'mobile'],
      upvotes: 8,
      upvotedUserIds: const [],
      commentCount: 1,
      parentIdeaId: 'idea_a',
      parentIdeaTitle: 'AI Study Room Matcher',
      isRemix: true,
      createdAt: DateTime(2026, 5, 2),
    );

    final ideaC = IdeaModel(
      id: 'idea_c',
      title: 'Zero Waste Compost Bin',
      description: 'Smart sensors for neighborhood food waste.',
      category: 'Environment',
      authorId: 'user_c',
      anonymousAlias: 'GreenOrbit #303',
      tags: const ['compost', 'eco'],
      upvotes: 4,
      upvotedUserIds: const [],
      commentCount: 0,
      createdAt: DateTime(2026, 5, 3),
    );

    test('IdeaModel generates searchable lowercase keywords', () {
      final kw = IdeaModel.buildSearchKeywords(
        title: 'Smart Campus AI Hub',
        category: 'Technology',
        tags: const ['AI', 'Students'],
      );
      expect(kw, containsAll(['technology', 'ai', 'students', 'smart', 'campus']));
    });

    test('IdeaService.findRelatedIdeas ranks remix & tag overlap accurately', () {
      final related = IdeaService.findRelatedIdeas(ideaA, [ideaA, ideaB, ideaC]);
      expect(related.length, 1);
      expect(related.first.id, 'idea_b');
    });

    test('IdeaUniverseGraph connects only metadata-validated relationships', () {
      final edges = IdeaUniverseGraph.computeEdges([ideaA, ideaB, ideaC]);
      expect(edges.length, 1);
      expect(edges.first.fromIndex, 0);
      expect(edges.first.toIndex, 1);
      expect(edges.first.reason, 'remix');
    });
  });

  group('Gemini AI Studio Proxy & Error Recovery Tests', () {
    tearDown(() {
      GeminiService.proxyEndpoint = '';
      GeminiService.httpClientOverride = null;
    });

    test('Unconfigured Gemini backend returns honest error instead of fake text', () async {
      GeminiService.proxyEndpoint = '';
      final res = await GeminiService.generateBrainstormResult(
        history: const [],
        currentPrompt: 'Build a student startup hub',
        mode: 'copilot',
      );
      expect(res.hasError, isTrue);
      expect(res.isLiveApi, isFalse);
      expect(res.errorMessage, contains('GEMINI_PROXY_URL'));
    });

    test('Configured Gemini proxy parses response across all 7 modes', () async {
      GeminiService.proxyEndpoint = 'https://example.cloudfunctions.net/mindmeshAi';
      GeminiService.httpClientOverride = MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        final mode = body['mode'] as String;
        return http.Response(
          jsonEncode({'text': 'Live response for $mode mode'}),
          200,
        );
      });

      for (final mode in GeminiService.supportedModes) {
        final res = await GeminiService.generateBrainstormResult(
          history: const [
            {'role': 'user', 'text': 'Initial idea'},
            {'role': 'model', 'text': 'Tell me more'},
          ],
          currentPrompt: 'Evaluate feasibility',
          mode: mode,
        );
        expect(res.hasError, isFalse);
        expect(res.isLiveApi, isTrue);
        expect(res.text, 'Live response for $mode mode');
      }
    });

    test('HTTP 500 from Gemini proxy surfaces error cleanly for retry', () async {
      GeminiService.proxyEndpoint = 'https://example.cloudfunctions.net/mindmeshAi';
      GeminiService.httpClientOverride = MockClient((_) async {
        return http.Response(jsonEncode({'error': 'Upstream quota exceeded'}), 500);
      });

      final res = await GeminiService.generateBrainstormResult(
        history: const [],
        currentPrompt: 'Test prompt',
        mode: 'general',
      );
      expect(res.hasError, isTrue);
      expect(res.errorMessage, contains('Upstream quota exceeded'));
    });
  });

  group('Social, Messaging, Polls & Constants Integrity Tests', () {
    test('Direct chat conversation ID is symmetric for two test users', () {
      const userA = 'test_account_alpha';
      const userB = 'test_account_beta';
      expect(
        MessagingService.getConversationId(userA, userB),
        equals(MessagingService.getConversationId(userB, userA)),
      );
    });

    test('PollModel computes totalVotes and expiration accurately', () {
      final poll = PollModel(
        id: 'poll_1',
        question: 'Which feature next?',
        category: 'Technology',
        authorId: 'user_a',
        anonymousAlias: 'SilentSpark',
        options: [
          PollOptionModel(id: 'o1', label: 'AI Co-Pilot', votes: 7),
          PollOptionModel(id: 'o2', label: 'Whiteboard', votes: 5),
        ],
        userVotes: const {'user_a': ['o1']},
        expiresAt: DateTime.now().add(const Duration(days: 2)),
        createdAt: DateTime.now(),
      );
      expect(poll.totalVotes, 12);
      expect(poll.isExpired, isFalse);
    });

    test('AppConstants defines all 10 required discovery categories and collections', () {
      expect(AppConstants.categories.length, 10);
      expect(
        AppConstants.categories,
        containsAll([
          'Technology',
          'Artificial Intelligence',
          'Design',
          'Business',
          'Education',
          'Science',
          'Environment',
          'Lifestyle',
          'Innovation',
          'Research',
        ]),
      );
      expect(AppConstants.usersCollection, 'users');
      expect(AppConstants.usersPrivateCollection, 'users_private');
      expect(AppConstants.ideasCollection, 'ideas');
      expect(AppConstants.communitiesCollection, 'communities');
      expect(AppConstants.pollsCollection, 'polls');
      expect(AchievementDefinition.catalog.length, 7);
    });
  });
}
