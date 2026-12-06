import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/comment_model.dart';
import '../models/community_group_model.dart';
import '../models/idea_model.dart';

class IdeaService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Stream real Firestore ideas with pagination limit.
  /// Never merges fake seed ideas into production feeds.
  Stream<List<IdeaModel>> getIdeasStream({
    String? category,
    String sortBy = 'recent', // 'recent', 'likes', 'discussed'
    int limit = 40,
  }) {
    Query<Map<String, dynamic>> query =
        _firestore.collection(AppConstants.ideasCollection);

    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }

    query = query.limit(limit);

    return query.snapshots().map((snapshot) {
      final ideas = snapshot.docs
          .map((doc) => IdeaModel.fromFirestore(doc))
          .toList();

      switch (sortBy) {
        case 'likes':
          ideas.sort((a, b) => b.upvotes.compareTo(a.upvotes));
          break;
        case 'discussed':
          ideas.sort((a, b) => b.commentCount.compareTo(a.commentCount));
          break;
        default:
          ideas.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      return ideas;
    });
  }

  Stream<IdeaModel?> getIdeaByIdStream(String ideaId) {
    return _firestore
        .collection(AppConstants.ideasCollection)
        .doc(ideaId)
        .snapshots()
        .map((doc) => doc.exists ? IdeaModel.fromFirestore(doc) : null);
  }

  Stream<List<IdeaModel>> getIdeasByAuthorStream(String authorId, {int limit = 30}) {
    return _firestore
        .collection(AppConstants.ideasCollection)
        .where('authorId', isEqualTo: authorId)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((d) => IdeaModel.fromFirestore(d)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<IdeaModel>> getRemixesStream(String parentIdeaId) {
    return _firestore
        .collection(AppConstants.ideasCollection)
        .where('parentIdeaId', isEqualTo: parentIdeaId)
        .limit(25)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((d) => IdeaModel.fromFirestore(d)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Efficient keyword-indexed search with bounded limit.
  Future<List<IdeaModel>> searchIdeas({
    required String queryText,
    String? category,
    int limit = 30,
  }) async {
    final cleaned = queryText.trim().toLowerCase();
    if (cleaned.isEmpty) {
      Query<Map<String, dynamic>> q =
          _firestore.collection(AppConstants.ideasCollection);
      if (category != null && category != 'All') {
        q = q.where('category', isEqualTo: category);
      }
      final snap = await q.limit(limit).get();
      return snap.docs.map((d) => IdeaModel.fromFirestore(d)).toList();
    }

    final firstToken = cleaned.split(RegExp(r'\s+')).first;
    Query<Map<String, dynamic>> keywordQuery = _firestore
        .collection(AppConstants.ideasCollection)
        .where('searchKeywords', arrayContains: firstToken)
        .limit(limit);

    final keywordSnap = await keywordQuery.get();
    var results =
        keywordSnap.docs.map((d) => IdeaModel.fromFirestore(d)).toList();

    // Fallback bounded scan for older docs created before searchKeywords existed
    if (results.isEmpty) {
      Query<Map<String, dynamic>> bounded =
          _firestore.collection(AppConstants.ideasCollection).limit(60);
      final snap = await bounded.get();
      results = snap.docs
          .map((d) => IdeaModel.fromFirestore(d))
          .where((idea) =>
              idea.title.toLowerCase().contains(cleaned) ||
              idea.description.toLowerCase().contains(cleaned) ||
              idea.category.toLowerCase().contains(cleaned) ||
              idea.anonymousAlias.toLowerCase().contains(cleaned) ||
              idea.tags.any((t) => t.toLowerCase().contains(cleaned)))
          .toList();
    }

    if (category != null && category != 'All') {
      results = results
          .where((i) => i.category.toLowerCase() == category.toLowerCase())
          .toList();
    }
    return results;
  }

  /// Uploads an image attachment to Firebase Storage under user-owned path.
  Future<String> uploadIdeaImage({
    required String userId,
    required String ideaId,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    final ext = contentType.contains('png') ? 'png' : 'jpg';
    final ref = _storage.ref().child('idea_images/$userId/$ideaId.$ext');
    final task = await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return task.ref.getDownloadURL();
  }

  /// Publishes a real idea to Cloud Firestore.
  /// Strictly requires authenticated Firebase Auth user and NEVER hides write errors.
  Future<void> createIdea(IdeaModel idea) async {
    final fbUser = fb.FirebaseAuth.instance.currentUser;
    if (fbUser == null) {
      throw StateError(
        'Authentication required. Please sign in before publishing an idea.',
      );
    }
    if (idea.authorId != fbUser.uid) {
      throw StateError('Author ID mismatch with authenticated session.');
    }
    if (idea.title.trim().length < 3) {
      throw ArgumentError('Idea title must be at least 3 characters.');
    }
    if (idea.description.trim().length < 10) {
      throw ArgumentError('Idea description must be at least 10 characters.');
    }

    final docRef =
        _firestore.collection(AppConstants.ideasCollection).doc(idea.id);
    final payload = {
      ...idea.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (idea.isRemix && idea.parentIdeaId != null && idea.parentIdeaId!.isNotEmpty) {
      final parentRef = _firestore
          .collection(AppConstants.ideasCollection)
          .doc(idea.parentIdeaId);
      final batch = _firestore.batch();
      batch.set(docRef, payload);
      batch.update(parentRef, {'remixCount': FieldValue.increment(1)});
      await batch.commit();
    } else {
      await docRef.set(payload);
    }
  }

  Future<void> updateIdea({
    required String ideaId,
    required String currentUserId,
    required String title,
    required String description,
    required String category,
    required List<String> tags,
    String? imageUrl,
  }) async {
    final docRef = _firestore.collection(AppConstants.ideasCollection).doc(ideaId);
    final snap = await docRef.get();
    if (!snap.exists) throw StateError('Idea not found.');
    final existing = IdeaModel.fromFirestore(snap);
    if (existing.authorId != currentUserId) {
      throw StateError('Only the idea author can edit this idea.');
    }

    await docRef.update({
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'tags': tags,
      'searchKeywords': IdeaModel.buildSearchKeywords(
        title: title.trim(),
        category: category,
        tags: tags,
      ),
      if (imageUrl != null) 'imageUrl': imageUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteIdea({
    required String ideaId,
    required String currentUserId,
    bool isAdmin = false,
  }) async {
    final docRef = _firestore.collection(AppConstants.ideasCollection).doc(ideaId);
    final snap = await docRef.get();
    if (!snap.exists) return;
    final existing = IdeaModel.fromFirestore(snap);
    if (!isAdmin && existing.authorId != currentUserId) {
      throw StateError('You do not have permission to delete this idea.');
    }
    await docRef.delete();
  }

  /// Transactional upvote toggle preventing race conditions & duplicate likes.
  Future<bool> toggleUpvote(String ideaId, String userId) async {
    final docRef = _firestore.collection(AppConstants.ideasCollection).doc(ideaId);
    return _firestore.runTransaction<bool>((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) throw StateError('Idea no longer exists.');
      final idea = IdeaModel.fromFirestore(snap);
      final upvotedUsers = List<String>.from(idea.upvotedUserIds);
      final alreadyUpvoted = upvotedUsers.contains(userId);

      if (alreadyUpvoted) {
        upvotedUsers.remove(userId);
      } else {
        upvotedUsers.add(userId);
      }

      tx.update(docRef, {
        'upvotes': upvotedUsers.length,
        'upvotedUserIds': upvotedUsers,
      });
      return !alreadyUpvoted;
    });
  }

  Future<void> reactToIdea(String ideaId, String reactionKey) async {
    if (!['inspired', 'genius', 'creative'].contains(reactionKey)) return;
    final docRef = _firestore.collection(AppConstants.ideasCollection).doc(ideaId);
    await docRef.update({
      'reactions.$reactionKey': FieldValue.increment(1),
    });
  }

  Future<bool> toggleBookmark(String userId, String ideaId) async {
    final userRef = _firestore.collection(AppConstants.usersCollection).doc(userId);
    return _firestore.runTransaction<bool>((tx) async {
      final snap = await tx.get(userRef);
      if (!snap.exists) throw StateError('User profile not found.');
      final bookmarks =
          List<String>.from(snap.data()?['bookmarkedIdeaIds'] ?? []);
      final isNowSaved = !bookmarks.contains(ideaId);
      if (isNowSaved) {
        bookmarks.add(ideaId);
      } else {
        bookmarks.remove(ideaId);
      }
      tx.update(userRef, {'bookmarkedIdeaIds': bookmarks});
      return isNowSaved;
    });
  }

  // Saved Collections CRUD
  Stream<List<SavedCollectionModel>> getSavedCollectionsStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedCollectionsSubcollection)
        .snapshots()
        .map((snap) {
      final list =
          snap.docs.map((d) => SavedCollectionModel.fromFirestore(d)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> createSavedCollection(String userId, String name) async {
    final docRef = _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedCollectionsSubcollection)
        .doc();
    await docRef.set({
      'id': docRef.id,
      'name': name.trim(),
      'ideaIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> toggleIdeaInCollection(
    String userId,
    String collectionId,
    String ideaId,
  ) async {
    final ref = _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedCollectionsSubcollection)
        .doc(collectionId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final ids = List<String>.from(snap.data()?['ideaIds'] ?? []);
      if (ids.contains(ideaId)) {
        ids.remove(ideaId);
      } else {
        ids.add(ideaId);
      }
      tx.update(ref, {'ideaIds': ids});
    });
  }

  Future<void> deleteSavedCollection(String userId, String collectionId) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedCollectionsSubcollection)
        .doc(collectionId)
        .delete();
  }

  // Comments & Replies
  Stream<List<CommentModel>> getCommentsStream(String ideaId) {
    return _firestore
        .collection(AppConstants.commentsCollection)
        .where('ideaId', isEqualTo: ideaId)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      final comments = snapshot.docs
          .map((doc) => CommentModel.fromFirestore(doc))
          .toList();
      comments.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return comments;
    });
  }

  Future<void> addComment(CommentModel comment) async {
    final fbUser = fb.FirebaseAuth.instance.currentUser;
    if (fbUser == null) {
      throw StateError('Please sign in to post a comment.');
    }
    if (comment.content.trim().isEmpty) {
      throw ArgumentError('Comment cannot be empty.');
    }

    final commentRef =
        _firestore.collection(AppConstants.commentsCollection).doc(comment.id);
    final ideaRef =
        _firestore.collection(AppConstants.ideasCollection).doc(comment.ideaId);

    final batch = _firestore.batch();
    batch.set(commentRef, {
      ...comment.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(ideaRef, {'commentCount': FieldValue.increment(1)});
    await batch.commit();
  }

  Future<void> deleteComment(CommentModel comment, String currentUserId) async {
    if (comment.authorId != currentUserId) {
      throw StateError('You can only delete your own comments.');
    }
    final commentRef =
        _firestore.collection(AppConstants.commentsCollection).doc(comment.id);
    final ideaRef =
        _firestore.collection(AppConstants.ideasCollection).doc(comment.ideaId);
    final batch = _firestore.batch();
    batch.delete(commentRef);
    batch.update(ideaRef, {'commentCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  /// Compute real related ideas based on shared tags, category, or remix lineage.
  static List<IdeaModel> findRelatedIdeas(
    IdeaModel target,
    List<IdeaModel> pool, {
    int maxResults = 4,
  }) {
    final targetTags = target.tags.map((t) => t.toLowerCase()).toSet();
    final scored = <MapEntry<IdeaModel, int>>[];

    for (final candidate in pool) {
      if (candidate.id == target.id) continue;
      int score = 0;
      if (candidate.parentIdeaId == target.id ||
          target.parentIdeaId == candidate.id) {
        score += 10;
      }
      if (candidate.category.toLowerCase() == target.category.toLowerCase()) {
        score += 3;
      }
      final candTags = candidate.tags.map((t) => t.toLowerCase()).toSet();
      score += targetTags.intersection(candTags).length * 4;

      if (score > 0) {
        scored.add(MapEntry(candidate, score));
      }
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(maxResults).map((e) => e.key).toList();
  }
}
