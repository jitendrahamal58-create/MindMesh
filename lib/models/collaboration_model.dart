import 'package:cloud_firestore/cloud_firestore.dart';

class BrainstormRoomModel {
  final String id;
  final String title;
  final String topic;
  final String category;
  final String ownerId;
  final String ownerAlias;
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
      activeMemberCount: data['activeMemberCount'] ?? 1,
      isPublic: data['isPublic'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class StickyNoteModel {
  final String id;
  final String roomId;
  final String authorAlias;
  final String text;
  final int colorHex;
  final int upvotes;
  final DateTime createdAt;

  StickyNoteModel({
    required this.id,
    required this.roomId,
    required this.authorAlias,
    required this.text,
    this.colorHex = 0xFFFEF3C7,
    required this.upvotes,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'roomId': roomId,
      'authorAlias': authorAlias,
      'text': text,
      'colorHex': colorHex,
      'upvotes': upvotes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory StickyNoteModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return StickyNoteModel(
      id: doc.id,
      roomId: data['roomId'] ?? '',
      authorAlias: data['authorAlias'] ?? 'Anonymous Thinker',
      text: data['text'] ?? '',
      colorHex: data['colorHex'] ?? 0xFFFEF3C7,
      upvotes: data['upvotes'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
