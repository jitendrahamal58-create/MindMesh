import 'package:cloud_firestore/cloud_firestore.dart';

enum SocialRelationType {
  none,
  following,
  requested,
  receivedRequest,
  friends,
}

class FriendRequestModel {
  final String id;
  final String senderId;
  final String senderAlias;
  final String senderAvatarSeed;
  final String receiverId;
  final String receiverAlias;
  final String status; // 'pending', 'accepted', 'declined'
  final DateTime createdAt;

  FriendRequestModel({
    required this.id,
    required this.senderId,
    required this.senderAlias,
    required this.senderAvatarSeed,
    required this.receiverId,
    required this.receiverAlias,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'senderAlias': senderAlias,
      'senderAvatarSeed': senderAvatarSeed,
      'receiverId': receiverId,
      'receiverAlias': receiverAlias,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory FriendRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return FriendRequestModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      senderAlias: data['senderAlias'] ?? 'Anonymous Thinker',
      senderAvatarSeed: data['senderAvatarSeed'] ?? (data['senderId'] ?? ''),
      receiverId: data['receiverId'] ?? '',
      receiverAlias: data['receiverAlias'] ?? 'Anonymous Thinker',
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class SocialMemberModel {
  final String uid;
  final String anonymousAlias;
  final String bio;
  final List<String> interests;
  final String avatarSeed;
  final int followerCount;
  final int followingCount;
  final int friendsCount;

  SocialMemberModel({
    required this.uid,
    required this.anonymousAlias,
    required this.bio,
    required this.interests,
    required this.avatarSeed,
    required this.followerCount,
    required this.followingCount,
    required this.friendsCount,
  });

  factory SocialMemberModel.fromUserDoc(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return SocialMemberModel(
      uid: doc.id,
      anonymousAlias: data['anonymousAlias'] ?? 'Anonymous Thinker',
      bio: data['bio'] ?? '',
      interests: List<String>.from(data['interests'] ?? []),
      avatarSeed: (data['avatarSeed'] as String?)?.isNotEmpty == true ? data['avatarSeed'] : doc.id,
      followerCount: data['followerCount'] ?? 0,
      followingCount: data['followingCount'] ?? 0,
      friendsCount: data['friendsCount'] ?? 0,
    );
  }
}
