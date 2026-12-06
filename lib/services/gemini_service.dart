import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class GeminiResult {
  final String text;
  final bool isLiveApi;
  final String? errorMessage;

  const GeminiResult({
    required this.text,
    required this.isLiveApi,
    this.errorMessage,
  });

  bool get hasError => errorMessage != null;
}

class GeminiService {
  /// Configure via `--dart-define=GEMINI_PROXY_URL=https://<region>-<project>.cloudfunctions.net/mindmeshAi`
  /// Never hardcode private Gemini API keys inside Flutter client code.
  static String proxyEndpoint = const String.fromEnvironment(
    'GEMINI_PROXY_URL',
    defaultValue: '',
  );

  /// Optional test hook for unit tests without live network.
  static http.Client? httpClientOverride;

  static bool get isBackendConfigured => proxyEndpoint.trim().isNotEmpty;

  static const List<String> supportedModes = [
    'general',
    'generate',
    'improve',
    'project',
    'challenge',
    'copilot',
    'builder',
  ];

  static String getSystemInstructionForMode(String mode) {
    switch (mode) {
      case 'generate':
        return 'You are MindMesh AI, an expert innovation strategist. Generate original, practical concepts with clear sections: Title, Problem Solved, Target Audience, Core Mechanism, and Key Challenges.';
      case 'improve':
        return 'You are MindMesh AI, a senior product strategist. Evaluate the user\'s idea objectively across: Strengths, Blind Spots, Missing Capabilities, Differentiation, and Next 3 Actionable Steps.';
      case 'project':
        return 'You are MindMesh AI, a technical project architect. Turn the user\'s concept into an actionable execution plan: Overview, Core Objectives, Feature Scope, Suggested Tech Stack, Milestones, and Risks.';
      case 'challenge':
        return 'You are MindMesh AI, a rigorous red-team advisor. Stress-test the user\'s assumptions, surface feasibility and adoption risks, and propose stronger alternative solutions.';
      case 'copilot':
        return 'You are MindMesh AI Idea Co-Pilot. Perform a structured full-spectrum evaluation: Concept Score & Feasibility Analysis, Target Audience Segments, Technical Recommendations, Alternative Approaches, Risk Matrix, and 90-Day Roadmap.';
      case 'builder':
        return 'You are MindMesh AI Project Builder. Produce a complete engineering blueprint: Project Objectives, Functional & Non-Functional Requirements, System Architecture, Phased Development Plan, Resource Requirements, Milestones, Risks, and Expected Outcomes.';
      default:
        return 'You are MindMesh AI, a sharp, creative, and practical brainstorming partner. Respond directly to what the user asked, maintain multi-turn context, and ask concise clarifying questions when helpful.';
    }
  }

  /// Calls the secure MindMesh backend Cloud Function proxy that holds the Gemini API key.
  /// Never returns a fake static greeting when the backend fails; surfaces clear error details for Retry.
  static Future<GeminiResult> generateBrainstormResult({
    required List<Map<String, String>> history,
    required String currentPrompt,
    required String mode,
  }) async {
    final trimmedPrompt = currentPrompt.trim();
    if (trimmedPrompt.isEmpty) {
      return const GeminiResult(
        text: '',
        isLiveApi: false,
        errorMessage: 'Please enter a prompt before sending.',
      );
    }

    if (!isBackendConfigured) {
      return const GeminiResult(
        text: '',
        isLiveApi: false,
        errorMessage:
            'MindMesh AI backend endpoint is not configured yet. Deploy the Cloud Function in functions/index.js and launch with --dart-define=GEMINI_PROXY_URL=<your-function-url>.',
      );
    }

    final client = httpClientOverride ?? http.Client();
    try {
      String? idToken;
      try {
        idToken = await fb.FirebaseAuth.instance.currentUser?.getIdToken();
      } catch (_) {}

      final normalizedHistory = <Map<String, String>>[];
      for (final msg in history) {
        final role = msg['role'] == 'model' ? 'model' : 'user';
        final text = (msg['text'] ?? '').trim();
        if (text.isEmpty) continue;
        if (normalizedHistory.isNotEmpty &&
            normalizedHistory.last['role'] == role) {
          continue;
        }
        normalizedHistory.add({'role': role, 'text': text});
      }

      final response = await client
          .post(
            Uri.parse(proxyEndpoint.trim()),
            headers: {
              'Content-Type': 'application/json',
              if (idToken != null) 'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({
              'mode': mode,
              'systemInstruction': getSystemInstructionForMode(mode),
              'history': normalizedHistory,
              'prompt': trimmedPrompt,
            }),
          )
          .timeout(const Duration(seconds: 35));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text = (data['text'] ?? data['reply'] ?? '').toString().trim();
        if (text.isNotEmpty) {
          return GeminiResult(text: text, isLiveApi: true);
        }
        return const GeminiResult(
          text: '',
          isLiveApi: false,
          errorMessage: 'Gemini returned an empty response. Please try again.',
        );
      }

      String detail = 'HTTP ${response.statusCode}';
      try {
        final errJson = jsonDecode(response.body);
        if (errJson is Map && errJson['error'] != null) {
          detail = errJson['error'].toString();
        }
      } catch (_) {}

      return GeminiResult(
        text: '',
        isLiveApi: false,
        errorMessage: 'AI service request failed ($detail). Tap Retry to try again.',
      );
    } catch (e) {
      debugPrint('GeminiService error: $e');
      return GeminiResult(
        text: '',
        isLiveApi: false,
        errorMessage: 'Network error reaching AI backend: $e',
      );
    } finally {
      if (httpClientOverride == null) {
        client.close();
      }
    }
  }

  /// Backward-compatible helper that throws on error instead of faking success.
  static Future<String> generateBrainstormResponse({
    required List<Map<String, String>> history,
    required String currentPrompt,
    required String mode,
  }) async {
    final result = await generateBrainstormResult(
      history: history,
      currentPrompt: currentPrompt,
      mode: mode,
    );
    if (result.hasError) {
      throw StateError(result.errorMessage!);
    }
    return result.text;
  }
}
