import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/models/user_model.dart';
import 'package:mindmesh/services/gemini_service.dart';
import 'package:mindmesh/core/constants/app_constants.dart';

void main() {
  group('Full-Stack Professional Upgrade Tests', () {
    test('UserModel supports isAdmin field and serialization correctly', () {
      final now = DateTime.now();
      final adminUser = UserModel(
        uid: 'admin_123',
        name: 'Super Admin',
        email: 'admin@mindmesh.app',
        anonymousAlias: 'Chief Moderator #001',
        isAdmin: true,
        bookmarkedIdeaIds: [],
        createdAt: now,
      );

      final json = adminUser.toJson();
      expect(json['isAdmin'], isTrue);
      expect(json['anonymousAlias'], 'Chief Moderator #001');
    });

    test('GeminiService generates contextual responses for all 5 modes when API key is unconfigured', () async {
      const prompt = 'Autonomous AI agent platform';

      final generalResp = await GeminiService.generateBrainstormResponse(
        history: [],
        currentPrompt: prompt,
        mode: 'general',
      );
      expect(generalResp.contains('MindMesh AI'), isTrue);

      final generateResp = await GeminiService.generateBrainstormResponse(
        history: [],
        currentPrompt: prompt,
        mode: 'generate',
      );
      expect(generateResp.contains('Generated Idea'), isTrue);

      final improveResp = await GeminiService.generateBrainstormResponse(
        history: [],
        currentPrompt: prompt,
        mode: 'improve',
      );
      expect(improveResp.contains('Idea Improvement'), isTrue);

      final projectResp = await GeminiService.generateBrainstormResponse(
        history: [],
        currentPrompt: prompt,
        mode: 'project',
      );
      expect(projectResp.contains('Project Development Plan'), isTrue);

      final challengeResp = await GeminiService.generateBrainstormResponse(
        history: [],
        currentPrompt: prompt,
        mode: 'challenge',
      );
      expect(challengeResp.contains('Critical Thinking'), isTrue);
    });

    test('AppConstants collection names are defined consistently', () {
      expect(AppConstants.usersCollection, 'users');
      expect(AppConstants.ideasCollection, 'ideas');
      expect(AppConstants.commentsCollection, 'comments');
      expect(AppConstants.notificationsCollection, 'notifications');
      expect(AppConstants.reportsCollection, 'reports');
    });
  });
}
