import 'package:cloud_firestore/cloud_firestore.dart';

class IdeaModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String authorId;
  final String anonymousAlias;
  final List<String> tags;
  final int upvotes;
  final List<String> upvotedUserIds;
  final int commentCount;
  final String? imageUrl;
  final String? parentIdeaId;
  final String? parentIdeaTitle;
  final bool isRemix;
  final int remixCount;
  final Map<String, int> reactions; // e.g. {'inspired': 5, 'genius': 12, 'creative': 8}
  final DateTime createdAt;

  IdeaModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.authorId,
    required this.anonymousAlias,
    required this.tags,
    required this.upvotes,
    required this.upvotedUserIds,
    required this.commentCount,
    this.imageUrl,
    this.parentIdeaId,
    this.parentIdeaTitle,
    this.isRemix = false,
    this.remixCount = 0,
    this.reactions = const {'inspired': 0, 'genius': 0, 'creative': 0},
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'authorId': authorId,
      'anonymousAlias': anonymousAlias,
      'tags': tags,
      'upvotes': upvotes,
      'upvotedUserIds': upvotedUserIds,
      'commentCount': commentCount,
      'imageUrl': imageUrl,
      'parentIdeaId': parentIdeaId,
      'parentIdeaTitle': parentIdeaTitle,
      'isRemix': isRemix,
      'remixCount': remixCount,
      'reactions': reactions,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory IdeaModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = (doc.data() as Map<String, dynamic>?) ?? {};
    return IdeaModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? 'Technology',
      authorId: data['authorId'] ?? '',
      anonymousAlias: data['anonymousAlias'] ?? 'Anonymous Thinker',
      tags: List<String>.from(data['tags'] ?? []),
      upvotes: data['upvotes'] ?? 0,
      upvotedUserIds: List<String>.from(data['upvotedUserIds'] ?? []),
      commentCount: data['commentCount'] ?? 0,
      imageUrl: data['imageUrl'],
      parentIdeaId: data['parentIdeaId'],
      parentIdeaTitle: data['parentIdeaTitle'],
      isRemix: data['isRemix'] ?? false,
      remixCount: data['remixCount'] ?? 0,
      reactions: Map<String, int>.from(data['reactions'] ?? {'inspired': 0, 'genius': 0, 'creative': 0}),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  IdeaModel copyWith({
    String? title,
    String? description,
    String? category,
    List<String>? tags,
    int? upvotes,
    List<String>? upvotedUserIds,
    int? commentCount,
    String? imageUrl,
    int? remixCount,
    Map<String, int>? reactions,
  }) {
    return IdeaModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      authorId: authorId,
      anonymousAlias: anonymousAlias,
      tags: tags ?? this.tags,
      upvotes: upvotes ?? this.upvotes,
      upvotedUserIds: upvotedUserIds ?? this.upvotedUserIds,
      commentCount: commentCount ?? this.commentCount,
      imageUrl: imageUrl ?? this.imageUrl,
      parentIdeaId: parentIdeaId,
      parentIdeaTitle: parentIdeaTitle,
      isRemix: isRemix,
      remixCount: remixCount ?? this.remixCount,
      reactions: reactions ?? this.reactions,
      createdAt: createdAt,
    );
  }
}
