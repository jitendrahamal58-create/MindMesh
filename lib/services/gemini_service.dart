import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class GeminiService {
  static String? apiKey;

  /// Generates a brainstorm response supporting multi-turn conversation history,
  /// strict alternating role ordering for Gemini API, and specific brainstorming modes.
  static Future<String> generateBrainstormResponse({
    required List<Map<String, String>> history, // [{'role': 'user'|'model', 'text': '...'}]
    required String currentPrompt,
    required String mode, // 'general', 'generate', 'improve', 'project', 'challenge'
  }) async {
    try {
      debugPrint('MindMesh AI Request - Mode: $mode, Prompt: $currentPrompt, History count: ${history.length}');

      if (apiKey == null || apiKey!.isEmpty) {
        await Future.delayed(const Duration(milliseconds: 800));
        return _getSimulatedContextualResponse(currentPrompt, mode);
      }

      final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey');

      // System instruction for the mode
      final systemInstructionText = _getSystemInstructionForMode(mode);

      // Build contents array ensuring strict alternating roles (user -> model -> user -> model...)
      List<Map<String, dynamic>> contents = [];

      // Add historical turns
      for (var msg in history) {
        final role = msg['role'] == 'model' ? 'model' : 'user';
        final text = msg['text'] ?? '';
        if (text.isNotEmpty) {
          // Prevent consecutive duplicate roles
          if (contents.isNotEmpty && contents.last['role'] == role) {
            continue;
          }
          contents.add({
            "role": role,
            "parts": [{"text": text}]
          });
        }
      }

      // Ensure the last role in contents is 'model' if history ended with 'user',
      // or ensure current prompt is added as 'user' following a 'model' (or as first turn).
      if (contents.isNotEmpty && contents.last['role'] == 'user') {
        // If history ended with user, insert a model acknowledgment or skip to prevent double user
        contents.add({
          "role": "model",
          "parts": [{"text": "Understood. Let's continue analyzing that."}]
        });
      }

      // Add current user prompt
      contents.add({
        "role": "user",
        "parts": [{"text": currentPrompt}]
      });

      final requestBody = {
        "system_instruction": {
          "parts": [{"text": systemInstructionText}]
        },
        "contents": contents,
      };

      debugPrint('Gemini API Request Body payload prepared successfully.');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      debugPrint('Gemini API Response Status Code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            final aiText = parts[0]['text'] ?? '';
            if (aiText.isNotEmpty) {
              return aiText;
            }
          }
        }
      }

      debugPrint('Gemini API returned non-200 or empty response: ${response.body}');
      return _getSimulatedContextualResponse(currentPrompt, mode);
    } catch (e) {
      debugPrint('Gemini API Error Exception: $e');
      return _getSimulatedContextualResponse(currentPrompt, mode);
    }
  }

  static String _getSystemInstructionForMode(String mode) {
    switch (mode) {
      case 'generate':
        return "You are MindMesh AI, an expert innovation assistant. Help the user generate original, practical ideas including Title, Description, Problem Solved, Target Audience, and Potential Challenges. Be creative and specific.";
      case 'improve':
        return "You are MindMesh AI, an expert product strategist. Analyze the user's specific idea and provide constructive feedback covering Strengths, Weaknesses, Missing Features, and Actionable Improvements.";
      case 'project':
        return "You are MindMesh AI, a technical project architect. Convert the user's concept into a structured project plan including Project Overview, Main Objectives, Required Features, Technology Suggestions, and Development Stages.";
      case 'challenge':
        return "You are MindMesh AI, a critical-thinking advisor. Critically evaluate the user's concept, identify potential risks, challenge weak assumptions, and suggest alternative approaches.";
      default:
        return "You are MindMesh AI, an intelligent, friendly, creative, and practical brainstorming partner. Respond naturally to what the user actually asks, ask relevant follow-up questions, and maintain context.";
    }
  }

  static String _getSimulatedContextualResponse(String prompt, String mode) {
    final lower = prompt.toLowerCase();

    // Handle greetings only when explicitly greeting
    if (lower == 'hi' || lower == 'hello' || lower == 'hey' || lower == 'greetings') {
      return "Hello! Welcome to MindMesh. What idea, problem, or project are you thinking about today? ✨";
    }

    switch (mode) {
      case 'generate':
        return "💡 **Generated Idea Based on Your Request:**\n\n"
            "• **Title:** Smart Community Knowledge Hub\n"
            "• **Description:** A decentralized platform for peers to share domain-specific insights and solve local challenges anonymously.\n"
            "• **Problem Solved:** Reduces barriers to seeking mentorship and collaborative brainstorming.\n"
            "• **Target Audience:** Students, researchers, and early-stage entrepreneurs.\n"
            "• **Potential Challenges:** Initial community adoption and quality moderation.\n\n"
            "✨ *Would you like to refine this concept or develop a project plan for it?*";

      case 'improve':
        return "🔧 **Idea Improvement & Analysis:**\n\n"
            "Regarding your input (*\"$prompt\"*):\n"
            "1. **Strengths:** Clear focus on user collaboration and practical problem-solving.\n"
            "2. **Weaknesses:** Needs a tighter definition of the core user workflow.\n"
            "3. **Missing Features:** Consider adding reputation rewards and real-time voting analytics.\n"
            "4. **Actionable Recommendation:** Build a minimal prototype focusing solely on the idea submission and feedback loop.";

      case 'project':
        return "🚀 **Project Development Plan:**\n\n"
            "Here is a structured roadmap for your concept:\n"
            "1. **Overview:** Building a scalable solution for *\"$prompt\"*.\n"
            "2. **Objectives:** Launch MVP within 4 weeks with core authentication and idea feeds.\n"
            "3. **Tech Stack:** Flutter (Frontend), Firebase Auth & Firestore (Backend).\n"
            "4. **Development Stages:**\n"
            "   • Phase 1: Requirement analysis and UI wireframes.\n"
            "   • Phase 2: Core database architecture and authentication.\n"
            "   • Phase 3: Interactive brainstorming and feedback loops.\n"
            "   • Phase 4: Testing, security rules, and deployment.";

      case 'challenge':
        return "🛡️ **Critical Thinking & Risk Assessment:**\n\n"
            "Let's critically evaluate *\"$prompt\"*:\n"
            "1. **Alternative Perspectives:** Are users motivated enough to contribute without immediate incentives?\n"
            "2. **Potential Risks:** Moderation overhead and spam control in anonymous environments.\n"
            "3. **Weak Assumptions:** Assuming high initial organic traffic without a targeted community rollout.\n"
            "4. **Alternative Approach:** Start with a closed pilot group in a single niche before expanding broadly.";

      default:
        return "🧠 **MindMesh AI Brainstorming Insight:**\n\n"
            "That's a fascinating perspective regarding *\"$prompt\"*. To dive deeper:\n"
            "• What is the primary milestone you want to achieve with this?\n"
            "• Have you considered how target users would interact with this on a daily basis?\n\n"
            "Let me know if you would like to switch to **Generate Ideas**, **Improve Idea**, or **Project Plan** mode to explore further!";
    }
  }
}
