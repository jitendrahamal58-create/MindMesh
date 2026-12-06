import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/mindspark_model.dart';

class MindSparkService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static final MindSparkModel _todaysDefaultChallenge = MindSparkModel(
    id: 'daily_spark_today',
    title: 'Smart Campus & Community Sustainability',
    prompt: 'How can university campuses and local cities eliminate single-use plastics using AI and community incentives?',
    category: 'Environment',
    submissionCount: 18,
    date: DateTime.now(),
  );

  Stream<MindSparkModel> getTodaysChallengeStream() async* {
    yield _todaysDefaultChallenge;

    try {
      final snapshot = await _firestore.collection('mindsparks').doc('daily_spark_today').get();
      if (snapshot.exists) {
        yield MindSparkModel.fromFirestore(snapshot);
      }
    } catch (e) {
      debugPrint('MindSparkService Error fetching daily spark: $e');
    }
  }

  Stream<List<MindSparkSubmissionModel>> getSubmissionsStream(String challengeId) {
    return _firestore
        .collection('mindsparks')
        .doc(challengeId)
        .collection('submissions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => MindSparkSubmissionModel.fromFirestore(doc)).toList());
  }

  Future<void> submitSolution({
    required String challengeId,
    required String authorId,
    required String anonymousAlias,
    required String title,
    required String description,
  }) async {
    try {
      final docRef = _firestore
          .collection('mindsparks')
          .doc(challengeId)
          .collection('submissions')
          .doc();

      final submission = MindSparkSubmissionModel(
        id: docRef.id,
        challengeId: challengeId,
        authorId: authorId,
        anonymousAlias: anonymousAlias,
        title: title,
        description: description,
        upvotes: 0,
        createdAt: DateTime.now(),
      );

      await docRef.set(submission.toJson());

      // Increment submission count
      await _firestore.collection('mindsparks').doc(challengeId).update({
        'submissionCount': FieldValue.increment(1),
      }).catchError((_) {});
    } catch (e) {
      debugPrint('MindSparkService Error submitting solution: $e');
      rethrow;
    }
  }
}
