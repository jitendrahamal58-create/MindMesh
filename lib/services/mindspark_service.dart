import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/mindspark_model.dart';

class MindSparkService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static MindSparkModel defaultChallengeForCadence(String cadence) {
    final now = DateTime.now();
    switch (cadence) {
      case 'weekly':
        return MindSparkModel(
          id: 'weekly_spark_${now.year}_w${((now.day - 1) ~/ 7) + 1}',
          title: 'Reimagine Everyday Learning',
          prompt:
              'Design a collaborative learning experience that turns passive lectures into active peer discovery.',
          category: 'Education',
          cadence: 'weekly',
          submissionCount: 0,
          date: now,
        );
      case 'monthly':
        return MindSparkModel(
          id: 'monthly_spark_${now.year}_${now.month}',
          title: 'Useful AI for Community Good',
          prompt:
              'Invent a practical AI tool that solves a real recurring problem on your university campus or local neighborhood.',
          category: 'Artificial Intelligence',
          cadence: 'monthly',
          submissionCount: 0,
          date: now,
        );
      default:
        return MindSparkModel(
          id: 'daily_spark_${now.year}_${now.month}_${now.day}',
          title: 'Zero-Waste Smart Campus',
          prompt:
              'How can university campuses design an environmentally friendly product or system that eliminates single-use waste?',
          category: 'Environment',
          cadence: 'daily',
          submissionCount: 0,
          date: now,
        );
    }
  }

  Stream<MindSparkModel> getChallengeStream({String cadence = 'daily'}) {
    final fallback = defaultChallengeForCadence(cadence);
    return _firestore
        .collection(AppConstants.mindsparksCollection)
        .doc(fallback.id)
        .snapshots()
        .map((doc) {
      if (doc.exists) {
        return MindSparkModel.fromFirestore(doc);
      }
      return fallback;
    });
  }

  /// Backward-compatible alias
  Stream<MindSparkModel> getTodaysChallengeStream() =>
      getChallengeStream(cadence: 'daily');

  Stream<List<MindSparkSubmissionModel>> getSubmissionsStream(
    String challengeId, {
    String sortBy = 'votes',
  }) {
    return _firestore
        .collection(AppConstants.mindsparksCollection)
        .doc(challengeId)
        .collection('submissions')
        .limit(60)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => MindSparkSubmissionModel.fromFirestore(doc))
          .toList();
      if (sortBy == 'votes') {
        list.sort((a, b) => b.upvotes.compareTo(a.upvotes));
      } else {
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      return list;
    });
  }

  Future<void> submitSolution({
    required MindSparkModel challenge,
    required String authorId,
    required String anonymousAlias,
    required String title,
    required String description,
  }) async {
    if (title.trim().length < 3 || description.trim().length < 10) {
      throw ArgumentError(
          'Please provide a title (3+ chars) and description (10+ chars).');
    }

    final challengeRef = _firestore
        .collection(AppConstants.mindsparksCollection)
        .doc(challenge.id);
    final subRef = challengeRef.collection('submissions').doc();

    final submission = MindSparkSubmissionModel(
      id: subRef.id,
      challengeId: challenge.id,
      authorId: authorId,
      anonymousAlias: anonymousAlias,
      title: title.trim(),
      description: description.trim(),
      upvotes: 0,
      upvotedUserIds: const [],
      createdAt: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(
      challengeRef,
      {
        'id': challenge.id,
        'title': challenge.title,
        'prompt': challenge.prompt,
        'category': challenge.category,
        'cadence': challenge.cadence,
        'date': Timestamp.fromDate(challenge.date),
        'submissionCount': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );
    batch.set(subRef, {
      ...submission.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// Transactional vote toggle preventing duplicate votes per user.
  Future<bool> toggleSubmissionVote({
    required String challengeId,
    required String submissionId,
    required String userId,
  }) async {
    final ref = _firestore
        .collection(AppConstants.mindsparksCollection)
        .doc(challengeId)
        .collection('submissions')
        .doc(submissionId);

    return _firestore.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw StateError('Submission not found.');
      final sub = MindSparkSubmissionModel.fromFirestore(snap);
      final voters = List<String>.from(sub.upvotedUserIds);
      final voted = !voters.contains(userId);
      if (voted) {
        voters.add(userId);
      } else {
        voters.remove(userId);
      }
      tx.update(ref, {
        'upvotedUserIds': voters,
        'upvotes': voters.length,
      });
      return voted;
    });
  }

  /// Admin/moderator method to publish or update a challenge.
  Future<void> upsertChallenge(MindSparkModel challenge) async {
    await _firestore
        .collection(AppConstants.mindsparksCollection)
        .doc(challenge.id)
        .set(challenge.toJson(), SetOptions(merge: true));
  }
}
