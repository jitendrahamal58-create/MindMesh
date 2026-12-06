import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityGroupModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final String ownerId;
  final String ownerAlias;
  final List<String> memberIds;
  final List<String> moderatorIds;
  final int memberCount;
  final String announcement;
  final DateTime createdAt;

  CommunityGroupModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.ownerId,
    required this.ownerAlias,
    this.memberIds = const [],
    this.moderatorIds = const [],
    this.memberCount = 1,
    this.announcement = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'ownerId': ownerId,
      'ownerAlias': ownerAlias,
      'memberIds': memberIds,
      'moderatorIds': moderatorIds,
      'memberCount': memberCount,
      'announcement': announcement,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory CommunityGroupModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return CommunityGroupModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? 'Innovation',
      ownerId: data['ownerId'] ?? '',
      ownerAlias: data['ownerAlias'] ?? 'Anonymous Thinker',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      moderatorIds: List<String>.from(data['moderatorIds'] ?? []),
      memberCount: (data['memberCount'] as num?)?.toInt() ?? 0,
      announcement: data['announcement'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class PollOptionModel {
  final String id;
  final String label;
  final int votes;

  PollOptionModel({
    required this.id,
    required this.label,
    required this.votes,
  });

  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'votes': votes};

  factory PollOptionModel.fromMap(Map<String, dynamic> map) {
    return PollOptionModel(
      id: map['id'] ?? '',
      label: map['label'] ?? '',
      votes: (map['votes'] as num?)?.toInt() ?? 0,
    );
  }
}

class PollModel {
  final String id;
  final String question;
  final String category;
  final String authorId;
  final String anonymousAlias;
  final bool allowMultiple;
  final List<PollOptionModel> options;
  final Map<String, List<String>> userVotes; // uid -> [optionIds]
  final DateTime expiresAt;
  final DateTime createdAt;

  PollModel({
    required this.id,
    required this.question,
    required this.category,
    required this.authorId,
    required this.anonymousAlias,
    this.allowMultiple = false,
    required this.options,
    this.userVotes = const {},
    required this.expiresAt,
    required this.createdAt,
  });

  int get totalVotes => options.fold(0, (acc, o) => acc + o.votes);
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'category': category,
      'authorId': authorId,
      'anonymousAlias': anonymousAlias,
      'allowMultiple': allowMultiple,
      'options': options.map((o) => o.toJson()).toList(),
      'userVotes': userVotes,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory PollModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final rawOpts = (data['options'] as List?) ?? [];
    final rawVotes = (data['userVotes'] as Map?) ?? {};
    final parsedVotes = <String, List<String>>{};
    rawVotes.forEach((k, v) {
      parsedVotes[k.toString()] = List<String>.from(v ?? []);
    });

    return PollModel(
      id: doc.id,
      question: data['question'] ?? '',
      category: data['category'] ?? 'Innovation',
      authorId: data['authorId'] ?? '',
      anonymousAlias: data['anonymousAlias'] ?? 'Anonymous Thinker',
      allowMultiple: data['allowMultiple'] ?? false,
      options: rawOpts
          .map((o) => PollOptionModel.fromMap(Map<String, dynamic>.from(o)))
          .toList(),
      userVotes: parsedVotes,
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 7)),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class SavedCollectionModel {
  final String id;
  final String name;
  final List<String> ideaIds;
  final DateTime createdAt;

  SavedCollectionModel({
    required this.id,
    required this.name,
    required this.ideaIds,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'ideaIds': ideaIds,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory SavedCollectionModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return SavedCollectionModel(
      id: doc.id,
      name: data['name'] ?? 'Collection',
      ideaIds: List<String>.from(data['ideaIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class AchievementDefinition {
  final String id;
  final String title;
  final String description;
  final int xpReward;

  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.xpReward,
  });

  static const List<AchievementDefinition> catalog = [
    AchievementDefinition(
      id: 'first_idea',
      title: 'First Idea',
      description: 'Published your first anonymous concept on MindMesh.',
      xpReward: 50,
    ),
    AchievementDefinition(
      id: 'creative_thinker',
      title: 'Creative Thinker',
      description: 'Published 5 or more original ideas across categories.',
      xpReward: 150,
    ),
    AchievementDefinition(
      id: 'daily_explorer',
      title: 'Daily Explorer',
      description: 'Submitted a solution to a Daily MindSpark challenge.',
      xpReward: 75,
    ),
    AchievementDefinition(
      id: 'helpful_contributor',
      title: 'Helpful Contributor',
      description: 'Contributed constructive feedback on community ideas.',
      xpReward: 60,
    ),
    AchievementDefinition(
      id: 'brainstorming_partner',
      title: 'Brainstorming Partner',
      description: 'Collaborated in a live MindMesh Brainstorming Room.',
      xpReward: 80,
    ),
    AchievementDefinition(
      id: 'community_builder',
      title: 'Community Builder',
      description: 'Created or joined topic-based MindMesh communities.',
      xpReward: 100,
    ),
    AchievementDefinition(
      id: 'idea_innovator',
      title: 'Idea Innovator',
      description: 'Remixed an existing idea to evolve it further.',
      xpReward: 120,
    ),
  ];
}
