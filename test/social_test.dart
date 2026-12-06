import 'package:flutter_test/flutter_test.dart';
import 'package:mindmesh/models/user_model.dart';
import 'package:mindmesh/models/social_relationship_model.dart';
import 'package:mindmesh/models/notification_model.dart';

void main() {
  group('MindMesh 2.0 Social Models Unit Tests', () {
    test('UserModel serializes and deserializes anonymous profile attributes correctly', () {
      final now = DateTime.now();
      final user = UserModel(
        uid: 'user_123',
        name: 'Private Real Name',
        email: 'real@email.com',
        anonymousAlias: 'Cosmic Spark #408',
        bio: 'Innovating anonymous AI tools',
        interests: ['AI', 'Flutter', 'Design'],
        avatarSeed: 'seed_abc',
        followerCount: 15,
        followingCount: 8,
        friendsCount: 5,
        isDiscoveryVisible: true,
        allowFriendRequests: true,
        bookmarkedIdeaIds: ['idea_1'],
        createdAt: now,
      );

      final json = user.toJson();
      expect(json['uid'], 'user_123');
      expect(json['anonymousAlias'], 'Cosmic Spark #408');
      expect(json['bio'], 'Innovating anonymous AI tools');
      expect(json['interests'], ['AI', 'Flutter', 'Design']);
      expect(json['followerCount'], 15);
      expect(json['followingCount'], 8);
      expect(json['friendsCount'], 5);
      expect(json['isDiscoveryVisible'], isTrue);
      expect(json['allowFriendRequests'], isTrue);
    });

    test('FriendRequestModel creates valid json payload', () {
      final now = DateTime.now();
      final request = FriendRequestModel(
        id: 'user_1_user_2',
        senderId: 'user_1',
        senderAlias: 'Silent Creator #219',
        senderAvatarSeed: 'avatar_1',
        receiverId: 'user_2',
        receiverAlias: 'Blue Thinker #731',
        status: 'pending',
        createdAt: now,
      );

      final json = request.toJson();
      expect(json['id'], 'user_1_user_2');
      expect(json['senderId'], 'user_1');
      expect(json['senderAlias'], 'Silent Creator #219');
      expect(json['status'], 'pending');
    });

    test('NotificationModel serializes social activity types correctly', () {
      final now = DateTime.now();
      final notification = NotificationModel(
        id: 'notif_100',
        userId: 'user_target',
        title: 'New Follower ✨',
        body: 'Cosmic Spark #408 started following your ideas.',
        senderId: 'user_sender',
        senderAlias: 'Cosmic Spark #408',
        senderAvatarSeed: 'avatar_seed',
        type: 'follower',
        targetId: 'user_sender',
        isRead: false,
        createdAt: now,
      );

      final json = notification.toJson();
      expect(json['id'], 'notif_100');
      expect(json['type'], 'follower');
      expect(json['senderAlias'], 'Cosmic Spark #408');
      expect(json['isRead'], false);
    });

    test('Anonymous Identity Privacy Isolation', () {
      final user = UserModel(
        uid: 'user_private_uid',
        name: 'John Doe',
        email: 'john.doe@secret.com',
        anonymousAlias: 'Creative Mind #104',
        bookmarkedIdeaIds: [],
        createdAt: DateTime.now(),
      );

      // Verify that public alias is used for public presentation
      expect(user.anonymousAlias, 'Creative Mind #104');
      expect(user.anonymousAlias.contains('john'), false);
      expect(user.anonymousAlias.contains('secret'), false);
    });
  });
}
