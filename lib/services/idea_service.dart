import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/idea_model.dart';
import '../models/comment_model.dart';
import '../core/constants/app_constants.dart';

class IdeaService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _localIdeasKey = 'local_mindmesh_ideas_v2';

  static final List<IdeaModel> _defaultSeedIdeas = [
    IdeaModel(
      id: 'seed_idea_1',
      title: 'Decentralized Anonymous Peer Mentorship Platform',
      description: 'An AI-matched collaborative network where students and professionals exchange skill feedback without identity bias, focusing purely on work quality.',
      category: 'Technology',
      authorId: 'seed_author_1',
      anonymousAlias: 'Cosmic Pioneer #802',
      tags: ['ai', 'education', 'decentralized'],
      upvotes: 42,
      upvotedUserIds: ['seed_user_1'],
      commentCount: 8,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
    IdeaModel(
      id: 'seed_idea_2',
      title: 'AI-Powered Micro-Grant Funding for Student Creators',
      description: 'An open algorithmic evaluation engine that allocates small grants (\$100-\$1000) to promising student brainstorming projects based on community upvotes and technical feasibility.',
      category: 'Innovation',
      authorId: 'seed_author_2',
      anonymousAlias: 'Silent Creator #419',
      tags: ['funding', 'innovation', 'students'],
      upvotes: 89,
      upvotedUserIds: [],
      commentCount: 14,
      createdAt: DateTime.now().subtract(const Duration(hours: 6)),
    ),
    IdeaModel(
      id: 'seed_idea_3',
      title: 'Open Source Sustainable Design Systems for Eco Packaging',
      description: 'A global repository of zero-waste biodegradable packaging blueprints that local manufacturers can print using local organic materials.',
      category: 'Environment',
      authorId: 'seed_author_3',
      anonymousAlias: 'Blue Thinker #903',
      tags: ['sustainability', 'eco', 'design'],
      upvotes: 64,
      upvotedUserIds: [],
      commentCount: 5,
      createdAt: DateTime.now().subtract(const Duration(hours: 12)),
    ),
    IdeaModel(
      id: 'seed_idea_4',
      title: 'Gamified Focus & Deep Work Brainstorming Hub',
      description: 'A virtual study hall combining pomodoro sprint timers with anonymous micro-brainstorming breaks where users solve quick creative puzzles together.',
      category: 'Education',
      authorId: 'seed_author_4',
      anonymousAlias: 'Future Explorer #112',
      tags: ['productivity', 'gamification', 'focus'],
      upvotes: 31,
      upvotedUserIds: [],
      commentCount: 3,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  // Stream all ideas with Firestore + Local SharedPreferences fallback & seed initialization
  Stream<List<IdeaModel>> getIdeasStream({String? category}) async* {
    // Yield local or default seed ideas immediately for instant UI response
    var initialIdeas = await _getLocalIdeas(category: category);
    if (initialIdeas.isEmpty) {
      initialIdeas = _defaultSeedIdeas;
      if (category != null && category != 'All') {
        initialIdeas = initialIdeas.where((i) => i.category.toLowerCase() == category.toLowerCase()).toList();
      }
    }
    yield initialIdeas;

    // Listen to Firestore stream
    try {
      await for (var snapshot in _firestore.collection(AppConstants.ideasCollection).snapshots()) {
        try {
          var firestoreIdeas = snapshot.docs.map((doc) => IdeaModel.fromFirestore(doc)).toList();
          var localIdeas = await _getLocalIdeas(category: category);

          // Merge default seed ideas, local ideas, and firestore ideas
          final Map<String, IdeaModel> mergedMap = {};
          for (var idea in _defaultSeedIdeas) {
            mergedMap[idea.id] = idea;
          }
          for (var idea in firestoreIdeas) {
            mergedMap[idea.id] = idea;
          }
          for (var idea in localIdeas) {
            mergedMap[idea.id] = idea;
          }

          var allIdeas = mergedMap.values.toList();

          // Filter by category if specified and not 'All'
          if (category != null && category != 'All') {
            allIdeas = allIdeas.where((idea) => idea.category.toLowerCase() == category.toLowerCase()).toList();
          }

          // Sort by creation date descending (newest first)
          allIdeas.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          yield allIdeas;
        } catch (e) {
          debugPrint('IdeaService Error parsing firestore snapshot: $e');
        }
      }
    } catch (e) {
      debugPrint('IdeaService Stream error (falling back to local): $e');
      yield initialIdeas;
    }
  }

  Future<List<IdeaModel>> _getLocalIdeas({String? category}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> jsonList = prefs.getStringList(_localIdeasKey) ?? [];
      var ideas = jsonList.map((str) {
        try {
          final map = jsonDecode(str);
          return IdeaModel(
            id: map['id'] ?? '',
            title: map['title'] ?? '',
            description: map['description'] ?? '',
            category: map['category'] ?? 'Technology',
            authorId: map['authorId'] ?? '',
            anonymousAlias: map['anonymousAlias'] ?? 'Anonymous Thinker',
            tags: List<String>.from(map['tags'] ?? []),
            upvotes: map['upvotes'] ?? 0,
            upvotedUserIds: List<String>.from(map['upvotedUserIds'] ?? []),
            commentCount: map['commentCount'] ?? 0,
            createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
          );
        } catch (e) {
          return null;
        }
      }).whereType<IdeaModel>().toList();

      if (category != null && category != 'All') {
        ideas = ideas.where((idea) => idea.category.toLowerCase() == category.toLowerCase()).toList();
      }
      ideas.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return ideas;
    } catch (e) {
      debugPrint('Error loading local ideas: $e');
      return [];
    }
  }

  Future<void> _saveIdeaLocally(IdeaModel idea) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> jsonList = prefs.getStringList(_localIdeasKey) ?? [];

      final ideaMap = {
        'id': idea.id,
        'title': idea.title,
        'description': idea.description,
        'category': idea.category,
        'authorId': idea.authorId,
        'anonymousAlias': idea.anonymousAlias,
        'tags': idea.tags,
        'upvotes': idea.upvotes,
        'upvotedUserIds': idea.upvotedUserIds,
        'commentCount': idea.commentCount,
        'createdAt': idea.createdAt.toIso8601String(),
      };

      jsonList.removeWhere((str) {
        try {
          return jsonDecode(str)['id'] == idea.id;
        } catch (_) {
          return false;
        }
      });

      jsonList.add(jsonEncode(ideaMap));
      await prefs.setStringList(_localIdeasKey, jsonList);
      debugPrint('IdeaService: Idea saved locally to SharedPreferences successfully.');
    } catch (e) {
      debugPrint('Error saving idea locally: $e');
    }
  }

  // Create an idea with Firestore write + Local SharedPreferences fallback
  Future<void> createIdea(IdeaModel idea) async {
    await _saveIdeaLocally(idea);

    try {
      debugPrint('IdeaService: Attempting Firestore write for idea ID: ${idea.id}');
      await _firestore.collection(AppConstants.ideasCollection).doc(idea.id).set(idea.toJson());
      debugPrint('IdeaService: Idea successfully written to Firestore.');
    } catch (e) {
      debugPrint('IdeaService Firestore write warning (saved locally successfully): $e');
    }
  }

  // Upvote or remove upvote
  Future<void> toggleUpvote(String ideaId, String userId) async {
    try {
      final docRef = _firestore.collection(AppConstants.ideasCollection).doc(ideaId);
      final snapshot = await docRef.get();
      if (snapshot.exists) {
        final idea = IdeaModel.fromFirestore(snapshot);
        List<String> upvotedUsers = List.from(idea.upvotedUserIds);
        int upvotes = idea.upvotes;

        if (upvotedUsers.contains(userId)) {
          upvotedUsers.remove(userId);
          upvotes -= 1;
        } else {
          upvotedUsers.add(userId);
          upvotes += 1;
        }

        await docRef.update({
          'upvotes': upvotes < 0 ? 0 : upvotes,
          'upvotedUserIds': upvotedUsers,
        });
      }
    } catch (e) {
      debugPrint('IdeaService Error toggling upvote: $e');
    }
  }

  // Toggle Bookmark
  Future<void> toggleBookmark(String userId, String ideaId) async {
    try {
      final userRef = _firestore.collection(AppConstants.usersCollection).doc(userId);
      final snapshot = await userRef.get();
      if (snapshot.exists) {
        List<String> bookmarks = List<String>.from(snapshot.data()?['bookmarkedIdeaIds'] ?? []);
        if (bookmarks.contains(ideaId)) {
          bookmarks.remove(ideaId);
        } else {
          bookmarks.add(ideaId);
        }

        await userRef.update({'bookmarkedIdeaIds': bookmarks});
      }
    } catch (e) {
      debugPrint('IdeaService Error toggling bookmark: $e');
    }
  }

  // Comments stream
  Stream<List<CommentModel>> getCommentsStream(String ideaId) {
    return _firestore
        .collection(AppConstants.commentsCollection)
        .where('ideaId', isEqualTo: ideaId)
        .snapshots()
        .map((snapshot) {
      try {
        var comments = snapshot.docs.map((doc) => CommentModel.fromFirestore(doc)).toList();
        comments.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return comments;
      } catch (e) {
        debugPrint('IdeaService Error parsing comments stream: $e');
        return <CommentModel>[];
      }
    });
  }

  // Add comment
  Future<void> addComment(CommentModel comment) async {
    try {
      await _firestore.collection(AppConstants.commentsCollection).doc(comment.id).set(comment.toJson());

      // Increment comment count on idea
      final ideaRef = _firestore.collection(AppConstants.ideasCollection).doc(comment.ideaId);
      final snapshot = await ideaRef.get();
      if (snapshot.exists) {
        int currentCount = snapshot.data()?['commentCount'] ?? 0;
        await ideaRef.update({'commentCount': currentCount + 1});
      }
    } catch (e) {
      debugPrint('IdeaService Error adding comment: $e');
      rethrow;
    }
  }
}
