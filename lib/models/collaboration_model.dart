import 'package:cloud_firestore/cloud_firestore.dart';

class BrainstormRoomModel {
  final String id;
  final String title;
  final String topic;
  final String category;
  final String ownerId;
  final String ownerAlias;
  final List<String> memberIds;
  final List<String> moderatorIds;
  final int activeMemberCount;
  final bool isPublic;
  final DateTime createdAt;

  BrainstormRoomModel({
    required this.id,
    required this.title,
    required this.topic,
    required this.category,
    required this.ownerId,
    required this.ownerAlias,
    this.memberIds = const [],
    this.moderatorIds = const [],
    required this.activeMemberCount,
    this.isPublic = true,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'topic': topic,
      'category': category,
      'ownerId': ownerId,
      'ownerAlias': ownerAlias,
      'memberIds': memberIds,
      'moderatorIds': moderatorIds,
      'activeMemberCount': activeMemberCount,
      'isPublic': isPublic,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory BrainstormRoomModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return BrainstormRoomModel(
      id: doc.id,
      title: data['title'] ?? '',
      topic: data['topic'] ?? '',
      category: data['category'] ?? 'Technology',
      ownerId: data['ownerId'] ?? '',
      ownerAlias: data['ownerAlias'] ?? 'Anonymous Thinker',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      moderatorIds: List<String>.from(data['moderatorIds'] ?? []),
      activeMemberCount: (data['activeMemberCount'] as num?)?.toInt() ?? 1,
      isPublic: data['isPublic'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class StickyNoteModel {
  final String id;
  final String roomId;
  final String authorId;
  final String authorAlias;
  final String text;
  final int colorHex;
  final double posX;
  final double posY;
  final int upvotes;
  final List<String> upvotedUserIds;
  final DateTime createdAt;

  StickyNoteModel({
    required this.id,
    required this.roomId,
    this.authorId = '',
    required this.authorAlias,
    required this.text,
    this.colorHex = 0xFFFEF3C7,
    this.posX = 40,
    this.posY = 40,
    required this.upvotes,
    this.upvotedUserIds = const [],
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'roomId': roomId,
      'authorId': authorId,
      'authorAlias': authorAlias,
      'text': text,
      'colorHex': colorHex,
      'posX': posX,
      'posY': posY,
      'upvotes': upvotes,
      'upvotedUserIds': upvotedUserIds,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory StickyNoteModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return StickyNoteModel(
      id: doc.id,
      roomId: data['roomId'] ?? '',
      authorId: data['authorId'] ?? '',
      authorAlias: data['authorAlias'] ?? 'Anonymous Thinker',
      text: data['text'] ?? '',
      colorHex: (data['colorHex'] as num?)?.toInt() ?? 0xFFFEF3C7,
      posX: (data['posX'] as num?)?.toDouble() ?? 40,
      posY: (data['posY'] as num?)?.toDouble() ?? 40,
      upvotes: (data['upvotes'] as num?)?.toInt() ?? 0,
      upvotedUserIds: List<String>.from(data['upvotedUserIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
