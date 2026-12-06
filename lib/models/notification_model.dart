import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String userId; // recipient user UID
  final String title;
  final String body;
  final String? senderId;
  final String? senderAlias;
  final String? senderAvatarSeed;
  final String type; // 'follower', 'friend_request', 'friend_accept', 'comment', 'upvote'
  final String? targetId; // ideaId or profile userId
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.senderId,
    this.senderAlias,
    this.senderAvatarSeed,
    this.type = 'general',
    this.targetId,
    required this.isRead,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'senderId': senderId,
      'senderAlias': senderAlias,
      'senderAvatarSeed': senderAvatarSeed,
      'type': type,
      'targetId': targetId,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = (doc.data() as Map<String, dynamic>?) ?? {};
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      senderId: data['senderId'],
      senderAlias: data['senderAlias'],
      senderAvatarSeed: data['senderAvatarSeed'],
      type: data['type'] ?? 'general',
      targetId: data['targetId'] ?? data['ideaId'],
      isRead: data['isRead'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
