import 'package:cloud_firestore/cloud_firestore.dart';

class MindSparkModel {
  final String id;
  final String title;
  final String prompt;
  final String category;
  final String cadence; // 'daily', 'weekly', 'monthly'
  final int submissionCount;
  final DateTime date;

  MindSparkModel({
    required this.id,
    required this.title,
    required this.prompt,
    required this.category,
    this.cadence = 'daily',
    required this.submissionCount,
    required this.date,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'prompt': prompt,
      'category': category,
      'cadence': cadence,
      'submissionCount': submissionCount,
      'date': Timestamp.fromDate(date),
    };
  }

  factory MindSparkModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return MindSparkModel(
      id: doc.id,
      title: data['title'] ?? '',
      prompt: data['prompt'] ?? '',
      category: data['category'] ?? 'Innovation',
      cadence: data['cadence'] ?? 'daily',
      submissionCount: (data['submissionCount'] as num?)?.toInt() ?? 0,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class MindSparkSubmissionModel {
  final String id;
  final String challengeId;
  final String authorId;
  final String anonymousAlias;
  final String title;
  final String description;
  final int upvotes;
  final List<String> upvotedUserIds;
  final bool isFeatured;
  final DateTime createdAt;

  MindSparkSubmissionModel({
    required this.id,
    required this.challengeId,
    required this.authorId,
    required this.anonymousAlias,
    required this.title,
    required this.description,
    required this.upvotes,
    this.upvotedUserIds = const [],
    this.isFeatured = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'challengeId': challengeId,
      'authorId': authorId,
      'anonymousAlias': anonymousAlias,
      'title': title,
      'description': description,
      'upvotes': upvotes,
      'upvotedUserIds': upvotedUserIds,
      'isFeatured': isFeatured,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory MindSparkSubmissionModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return MindSparkSubmissionModel(
      id: doc.id,
      challengeId: data['challengeId'] ?? '',
      authorId: data['authorId'] ?? '',
      anonymousAlias: data['anonymousAlias'] ?? 'Anonymous Thinker',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      upvotes: (data['upvotes'] as num?)?.toInt() ?? 0,
      upvotedUserIds: List<String>.from(data['upvotedUserIds'] ?? []),
      isFeatured: data['isFeatured'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
