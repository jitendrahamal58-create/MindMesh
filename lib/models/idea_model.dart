import 'package:cloud_firestore/cloud_firestore.dart';

class IdeaModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String authorId;
  final String anonymousAlias;
  final List<String> tags;
  final List<String> searchKeywords;
  final int upvotes;
  final List<String> upvotedUserIds;
  final int commentCount;
  final String? imageUrl;
  final List<String> imageUrls;
  final String? parentIdeaId;
  final String? parentIdeaTitle;
  final String? parentAuthorAlias;
  final String? remixSummary;
  final bool isRemix;
  final int remixCount;
  final String? communityId;
  final Map<String, int> reactions;
  final DateTime createdAt;
  final DateTime? updatedAt;

  IdeaModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.authorId,
    required this.anonymousAlias,
    required this.tags,
    this.searchKeywords = const [],
    required this.upvotes,
    required this.upvotedUserIds,
    required this.commentCount,
    this.imageUrl,
    this.imageUrls = const [],
    this.parentIdeaId,
    this.parentIdeaTitle,
    this.parentAuthorAlias,
    this.remixSummary,
    this.isRemix = false,
    this.remixCount = 0,
    this.communityId,
    this.reactions = const {'inspired': 0, 'genius': 0, 'creative': 0},
    required this.createdAt,
    this.updatedAt,
  });

  static List<String> buildSearchKeywords({
    required String title,
    required String category,
    required List<String> tags,
  }) {
    final raw = <String>{
      category.toLowerCase(),
      ...tags.map((t) => t.toLowerCase().trim()),
      ...title
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
          .split(RegExp(r'\s+'))
          .where((w) => w.length >= 2),
    };
    return raw.where((k) => k.isNotEmpty).take(30).toList();
  }

  Map<String, dynamic> toJson() {
    final computedKeywords = searchKeywords.isNotEmpty
        ? searchKeywords
        : buildSearchKeywords(title: title, category: category, tags: tags);
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'authorId': authorId,
      'anonymousAlias': anonymousAlias,
      'tags': tags,
      'searchKeywords': computedKeywords,
      'upvotes': upvotes,
      'upvotedUserIds': upvotedUserIds,
      'commentCount': commentCount,
      'imageUrl': imageUrl,
      'imageUrls': imageUrls,
      'parentIdeaId': parentIdeaId,
      'parentIdeaTitle': parentIdeaTitle,
      'parentAuthorAlias': parentAuthorAlias,
      'remixSummary': remixSummary,
      'isRemix': isRemix,
      'remixCount': remixCount,
      'communityId': communityId,
      'reactions': reactions,
      'createdAt': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
    };
  }

  factory IdeaModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final rawReactions = (data['reactions'] as Map?) ?? {};
    final parsedReactions = <String, int>{
      'inspired': (rawReactions['inspired'] as num?)?.toInt() ?? 0,
      'genius': (rawReactions['genius'] as num?)?.toInt() ?? 0,
      'creative': (rawReactions['creative'] as num?)?.toInt() ?? 0,
    };

    return IdeaModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? 'Technology',
      authorId: data['authorId'] ?? '',
      anonymousAlias: data['anonymousAlias'] ?? 'Anonymous Thinker',
      tags: List<String>.from(data['tags'] ?? []),
      searchKeywords: List<String>.from(data['searchKeywords'] ?? []),
      upvotes: (data['upvotes'] as num?)?.toInt() ?? 0,
      upvotedUserIds: List<String>.from(data['upvotedUserIds'] ?? []),
      commentCount: (data['commentCount'] as num?)?.toInt() ?? 0,
      imageUrl: data['imageUrl'] as String?,
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      parentIdeaId: data['parentIdeaId'] as String?,
      parentIdeaTitle: data['parentIdeaTitle'] as String?,
      parentAuthorAlias: data['parentAuthorAlias'] as String?,
      remixSummary: data['remixSummary'] as String?,
      isRemix: data['isRemix'] ?? false,
      remixCount: (data['remixCount'] as num?)?.toInt() ?? 0,
      communityId: data['communityId'] as String?,
      reactions: parsedReactions,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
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
    List<String>? imageUrls,
    String? remixSummary,
    int? remixCount,
    Map<String, int>? reactions,
    DateTime? updatedAt,
  }) {
    return IdeaModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      authorId: authorId,
      anonymousAlias: anonymousAlias,
      tags: tags ?? this.tags,
      searchKeywords: buildSearchKeywords(
        title: title ?? this.title,
        category: category ?? this.category,
        tags: tags ?? this.tags,
      ),
      upvotes: upvotes ?? this.upvotes,
      upvotedUserIds: upvotedUserIds ?? this.upvotedUserIds,
      commentCount: commentCount ?? this.commentCount,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      parentIdeaId: parentIdeaId,
      parentIdeaTitle: parentIdeaTitle,
      parentAuthorAlias: parentAuthorAlias,
      remixSummary: remixSummary ?? this.remixSummary,
      isRemix: isRemix,
      remixCount: remixCount ?? this.remixCount,
      communityId: communityId,
      reactions: reactions ?? this.reactions,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
