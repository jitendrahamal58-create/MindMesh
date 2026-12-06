import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../models/community_group_model.dart';

class CommunityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ----------------------------------------------------
  // TOPIC COMMUNITIES & GROUPS
  // ----------------------------------------------------
  Stream<List<CommunityGroupModel>> getCommunitiesStream({String? category}) {
    Query<Map<String, dynamic>> query =
        _firestore.collection(AppConstants.communitiesCollection).limit(40);
    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => CommunityGroupModel.fromFirestore(d))
          .toList();
      list.sort((a, b) => b.memberCount.compareTo(a.memberCount));
      return list;
    });
  }

  Future<String> createCommunity({
    required String name,
    required String description,
    required String category,
    required String ownerId,
    required String ownerAlias,
    String announcement = '',
  }) async {
    if (name.trim().length < 3) {
      throw ArgumentError('Community name must be at least 3 characters.');
    }
    final docRef = _firestore.collection(AppConstants.communitiesCollection).doc();
    final community = CommunityGroupModel(
      id: docRef.id,
      name: name.trim(),
      description: description.trim(),
      category: category,
      ownerId: ownerId,
      ownerAlias: ownerAlias,
      memberIds: [ownerId],
      moderatorIds: [ownerId],
      memberCount: 1,
      announcement: announcement.trim(),
      createdAt: DateTime.now(),
    );
    await docRef.set({
      ...community.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  Future<void> toggleJoinCommunity(String communityId, String userId) async {
    final ref = _firestore
        .collection(AppConstants.communitiesCollection)
        .doc(communityId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final members = List<String>.from(snap.data()?['memberIds'] ?? []);
      if (members.contains(userId)) {
        members.remove(userId);
      } else {
        members.add(userId);
      }
      tx.update(ref, {
        'memberIds': members,
        'memberCount': members.length,
      });
    });
  }

  // ----------------------------------------------------
  // POLLS & VOTING (with duplicate vote prevention)
  // ----------------------------------------------------
  Stream<List<PollModel>> getPollsStream() {
    return _firestore
        .collection(AppConstants.pollsCollection)
        .limit(30)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => PollModel.fromFirestore(d)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String> createPoll({
    required String question,
    required String category,
    required String authorId,
    required String anonymousAlias,
    required List<String> optionLabels,
    bool allowMultiple = false,
    int durationDays = 7,
  }) async {
    final validLabels =
        optionLabels.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (question.trim().length < 5 || validLabels.length < 2) {
      throw ArgumentError('Enter a question and at least 2 options.');
    }
    final docRef = _firestore.collection(AppConstants.pollsCollection).doc();
    final options = validLabels
        .map((label) => PollOptionModel(
              id: const Uuid().v4().substring(0, 8),
              label: label,
              votes: 0,
            ))
        .toList();

    final poll = PollModel(
      id: docRef.id,
      question: question.trim(),
      category: category,
      authorId: authorId,
      anonymousAlias: anonymousAlias,
      allowMultiple: allowMultiple,
      options: options,
      userVotes: const {},
      expiresAt: DateTime.now().add(Duration(days: durationDays)),
      createdAt: DateTime.now(),
    );

    await docRef.set({
      ...poll.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Transactional vote ensuring a user cannot duplicate-vote the same option.
  Future<void> castPollVote({
    required String pollId,
    required String userId,
    required List<String> selectedOptionIds,
  }) async {
    if (selectedOptionIds.isEmpty) return;
    final ref = _firestore.collection(AppConstants.pollsCollection).doc(pollId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw StateError('Poll not found.');
      final poll = PollModel.fromFirestore(snap);
      if (poll.isExpired) throw StateError('This poll has closed.');
      if (poll.userVotes.containsKey(userId)) {
        throw StateError('You have already voted in this poll.');
      }

      final chosen = poll.allowMultiple
          ? selectedOptionIds.toSet().toList()
          : [selectedOptionIds.first];

      final updatedOptions = poll.options.map((opt) {
        if (chosen.contains(opt.id)) {
          return PollOptionModel(
            id: opt.id,
            label: opt.label,
            votes: opt.votes + 1,
          );
        }
        return opt;
      }).toList();

      final updatedVotes = Map<String, List<String>>.from(poll.userVotes);
      updatedVotes[userId] = chosen;

      tx.update(ref, {
        'options': updatedOptions.map((o) => o.toJson()).toList(),
        'userVotes': updatedVotes,
      });
    });
  }
}
