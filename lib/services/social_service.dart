import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/social_relationship_model.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';
import '../core/constants/app_constants.dart';

class SocialService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Set<String> _localFollowingUids = {};
  final Set<String> _localFriendRequestedUids = {};
  final Set<String> _localFriendUids = {};

  bool isFollowingLocally(String targetUserId) => _localFollowingUids.contains(targetUserId);
  bool isFriendRequestedLocally(String targetUserId) => _localFriendRequestedUids.contains(targetUserId);
  bool isFriendLocally(String targetUserId) => _localFriendUids.contains(targetUserId);

  static final List<UserModel> _defaultSeedCreators = [
    UserModel(
      uid: 'seed_creator_1',
      name: 'Cosmic Pioneer',
      email: 'pioneer@mindmesh.app',
      anonymousAlias: 'Cosmic Pioneer #802',
      bio: 'Exploring AI agents, quantum computing, and decentralized ideas.',
      interests: ['AI', 'Quantum', 'Technology'],
      avatarSeed: 'Cosmic Pioneer #802',
      followerCount: 42,
      followingCount: 15,
      friendsCount: 12,
      isDiscoveryVisible: true,
      allowFriendRequests: true,
      bookmarkedIdeaIds: [],
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
    UserModel(
      uid: 'seed_creator_2',
      name: 'Silent Creator',
      email: 'creator@mindmesh.app',
      anonymousAlias: 'Silent Creator #419',
      bio: 'Designing zero-waste sustainable packaging and eco materials.',
      interests: ['Eco', 'Design', 'Environment'],
      avatarSeed: 'Silent Creator #419',
      followerCount: 89,
      followingCount: 30,
      friendsCount: 28,
      isDiscoveryVisible: true,
      allowFriendRequests: true,
      bookmarkedIdeaIds: [],
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
    ),
    UserModel(
      uid: 'seed_creator_3',
      name: 'Blue Thinker',
      email: 'thinker@mindmesh.app',
      anonymousAlias: 'Blue Thinker #903',
      bio: 'Passionate about gamified learning tools and student micro-grants.',
      interests: ['Education', 'Funding', 'Innovation'],
      avatarSeed: 'Blue Thinker #903',
      followerCount: 64,
      followingCount: 22,
      friendsCount: 19,
      isDiscoveryVisible: true,
      allowFriendRequests: true,
      bookmarkedIdeaIds: [],
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
    UserModel(
      uid: 'seed_creator_4',
      name: 'Future Explorer',
      email: 'explorer@mindmesh.app',
      anonymousAlias: 'Future Explorer #112',
      bio: 'Building open-source tools for anonymous creative brainstorming.',
      interests: ['OpenSource', 'Flutter', 'Business'],
      avatarSeed: 'Future Explorer #112',
      followerCount: 31,
      followingCount: 10,
      friendsCount: 9,
      isDiscoveryVisible: true,
      allowFriendRequests: true,
      bookmarkedIdeaIds: [],
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
  ];

  // ----------------------------------------------------
  // FOLLOW & UNFOLLOW
  // ----------------------------------------------------
  Future<void> followUser({
    required String currentUserId,
    required String currentUserAlias,
    required String currentUserAvatarSeed,
    required String targetUserId,
    required String targetUserAlias,
    required String targetUserAvatarSeed,
  }) async {
    if (currentUserId == targetUserId) return;

    _localFollowingUids.add(targetUserId);
    notifyListeners();

    try {
      final batch = _firestore.batch();

      final currentUserRef = _firestore.collection(AppConstants.usersCollection).doc(currentUserId);
      final targetUserRef = _firestore.collection(AppConstants.usersCollection).doc(targetUserId);

      final followingRef = currentUserRef
          .collection(AppConstants.followingSubcollection)
          .doc(targetUserId);

      final followerRef = targetUserRef
          .collection(AppConstants.followersSubcollection)
          .doc(currentUserId);

      final now = FieldValue.serverTimestamp();

      batch.set(followingRef, {
        'uid': targetUserId,
        'anonymousAlias': targetUserAlias,
        'avatarSeed': targetUserAvatarSeed,
        'createdAt': now,
      });

      batch.set(followerRef, {
        'uid': currentUserId,
        'anonymousAlias': currentUserAlias,
        'avatarSeed': currentUserAvatarSeed,
        'createdAt': now,
      });

      batch.update(currentUserRef, {'followingCount': FieldValue.increment(1)});
      batch.update(targetUserRef, {'followerCount': FieldValue.increment(1)});

      await batch.commit();

      await sendNotification(
        userId: targetUserId,
        title: 'New Follower ✨',
        body: '$currentUserAlias started following your anonymous ideas.',
        senderId: currentUserId,
        senderAlias: currentUserAlias,
        senderAvatarSeed: currentUserAvatarSeed,
        type: 'follower',
        targetId: currentUserId,
      );
    } catch (e) {
      debugPrint('SocialService Error following user (saved locally): $e');
    }
  }

  Future<void> unfollowUser({
    required String currentUserId,
    required String targetUserId,
  }) async {
    _localFollowingUids.remove(targetUserId);
    notifyListeners();

    try {
      final batch = _firestore.batch();

      final currentUserRef = _firestore.collection(AppConstants.usersCollection).doc(currentUserId);
      final targetUserRef = _firestore.collection(AppConstants.usersCollection).doc(targetUserId);

      final followingRef = currentUserRef.collection(AppConstants.followingSubcollection).doc(targetUserId);
      final followerRef = targetUserRef.collection(AppConstants.followersSubcollection).doc(currentUserId);

      batch.delete(followingRef);
      batch.delete(followerRef);

      batch.update(currentUserRef, {'followingCount': FieldValue.increment(-1)});
      batch.update(targetUserRef, {'followerCount': FieldValue.increment(-1)});

      await batch.commit();
    } catch (e) {
      debugPrint('SocialService Error unfollowing user: $e');
    }
  }

  // ----------------------------------------------------
  // FRIEND REQUEST & FRIENDSHIP
  // ----------------------------------------------------
  Future<void> sendFriendRequest({
    required String currentUserId,
    required String currentUserAlias,
    required String currentUserAvatarSeed,
    required String targetUserId,
    required String targetUserAlias,
    required String targetUserAvatarSeed,
  }) async {
    if (currentUserId == targetUserId) return;

    _localFriendRequestedUids.add(targetUserId);
    notifyListeners();

    try {
      final requestId = '${currentUserId}_$targetUserId';
      final reqDocTarget = _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUserId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId);

      final reqDocSender = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId);

      final requestModel = FriendRequestModel(
        id: requestId,
        senderId: currentUserId,
        senderAlias: currentUserAlias,
        senderAvatarSeed: currentUserAvatarSeed,
        receiverId: targetUserId,
        receiverAlias: targetUserAlias,
        status: 'pending',
        createdAt: DateTime.now(),
      );

      final batch = _firestore.batch();
      batch.set(reqDocTarget, requestModel.toJson());
      batch.set(reqDocSender, requestModel.toJson());
      await batch.commit();

      await sendNotification(
        userId: targetUserId,
        title: 'Friend Request Received 🤝',
        body: '$currentUserAlias sent you an anonymous friend request.',
        senderId: currentUserId,
        senderAlias: currentUserAlias,
        senderAvatarSeed: currentUserAvatarSeed,
        type: 'friend_request',
        targetId: currentUserId,
      );
    } catch (e) {
      debugPrint('SocialService Error sending friend request (saved locally): $e');
    }
  }

  Future<void> acceptFriendRequest({
    required String currentUserId,
    required String currentUserAlias,
    required String currentUserAvatarSeed,
    required String senderId,
    required String senderAlias,
    required String senderAvatarSeed,
  }) async {
    _localFriendRequestedUids.remove(senderId);
    _localFriendUids.add(senderId);
    notifyListeners();

    try {
      final requestId = '${senderId}_$currentUserId';
      final batch = _firestore.batch();

      final myReqDoc = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId);

      final senderReqDoc = _firestore
          .collection(AppConstants.usersCollection)
          .doc(senderId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId);

      batch.delete(myReqDoc);
      batch.delete(senderReqDoc);

      final myFriendsRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendsSubcollection)
          .doc(senderId);

      final senderFriendsRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(senderId)
          .collection(AppConstants.friendsSubcollection)
          .doc(currentUserId);

      final now = FieldValue.serverTimestamp();

      batch.set(myFriendsRef, {
        'uid': senderId,
        'anonymousAlias': senderAlias,
        'avatarSeed': senderAvatarSeed,
        'createdAt': now,
      });

      batch.set(senderFriendsRef, {
        'uid': currentUserId,
        'anonymousAlias': currentUserAlias,
        'avatarSeed': currentUserAvatarSeed,
        'createdAt': now,
      });

      batch.update(_firestore.collection(AppConstants.usersCollection).doc(currentUserId), {
        'friendsCount': FieldValue.increment(1),
      });

      batch.update(_firestore.collection(AppConstants.usersCollection).doc(senderId), {
        'friendsCount': FieldValue.increment(1),
      });

      await batch.commit();

      await sendNotification(
        userId: senderId,
        title: 'Friend Request Accepted 🎉',
        body: '$currentUserAlias accepted your anonymous friend request.',
        senderId: currentUserId,
        senderAlias: currentUserAlias,
        senderAvatarSeed: currentUserAvatarSeed,
        type: 'friend_accept',
        targetId: currentUserId,
      );
    } catch (e) {
      debugPrint('SocialService Error accepting friend request: $e');
    }
  }

  Future<void> declineFriendRequest({
    required String currentUserId,
    required String senderId,
  }) async {
    _localFriendRequestedUids.remove(senderId);
    notifyListeners();

    try {
      final requestId = '${senderId}_$currentUserId';
      final batch = _firestore.batch();

      final myReqDoc = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId);

      final senderReqDoc = _firestore
          .collection(AppConstants.usersCollection)
          .doc(senderId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId);

      batch.delete(myReqDoc);
      batch.delete(senderReqDoc);
      await batch.commit();
    } catch (e) {
      debugPrint('SocialService Error declining friend request: $e');
    }
  }

  Future<void> removeFriend({
    required String currentUserId,
    required String targetUserId,
  }) async {
    _localFriendUids.remove(targetUserId);
    notifyListeners();

    try {
      final batch = _firestore.batch();

      final myFriendsRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendsSubcollection)
          .doc(targetUserId);

      final targetFriendsRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUserId)
          .collection(AppConstants.friendsSubcollection)
          .doc(currentUserId);

      batch.delete(myFriendsRef);
      batch.delete(targetFriendsRef);

      batch.update(_firestore.collection(AppConstants.usersCollection).doc(currentUserId), {
        'friendsCount': FieldValue.increment(-1),
      });

      batch.update(_firestore.collection(AppConstants.usersCollection).doc(targetUserId), {
        'friendsCount': FieldValue.increment(-1),
      });

      await batch.commit();
    } catch (e) {
      debugPrint('SocialService Error removing friend: $e');
    }
  }

  // ----------------------------------------------------
  // RELATIONSHIP STATUS STREAM
  // ----------------------------------------------------
  Stream<SocialRelationType> getRelationshipStatusStream({
    required String currentUserId,
    required String targetUserId,
  }) async* {
    if (currentUserId == targetUserId) {
      yield SocialRelationType.none;
      return;
    }

    if (_localFriendUids.contains(targetUserId)) {
      yield SocialRelationType.friends;
    } else if (_localFriendRequestedUids.contains(targetUserId)) {
      yield SocialRelationType.requested;
    } else if (_localFollowingUids.contains(targetUserId)) {
      yield SocialRelationType.following;
    } else {
      yield SocialRelationType.none;
    }

    try {
      final friendsRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendsSubcollection)
          .doc(targetUserId);

      await for (final _ in friendsRef.snapshots()) {
        final isFriend = _localFriendUids.contains(targetUserId) || (await friendsRef.get()).exists;
        if (isFriend) {
          yield SocialRelationType.friends;
          continue;
        }

        final reqSentRef = _firestore
            .collection(AppConstants.usersCollection)
            .doc(targetUserId)
            .collection(AppConstants.friendRequestsSubcollection)
            .doc('${currentUserId}_$targetUserId');

        final isReqSent = _localFriendRequestedUids.contains(targetUserId) || (await reqSentRef.get()).exists;
        if (isReqSent) {
          yield SocialRelationType.requested;
          continue;
        }

        final reqReceivedRef = _firestore
            .collection(AppConstants.usersCollection)
            .doc(currentUserId)
            .collection(AppConstants.friendRequestsSubcollection)
            .doc('${targetUserId}_$currentUserId');

        final isReqReceived = (await reqReceivedRef.get()).exists;
        if (isReqReceived) {
          yield SocialRelationType.receivedRequest;
          continue;
        }

        final followingRef = _firestore
            .collection(AppConstants.usersCollection)
            .doc(currentUserId)
            .collection(AppConstants.followingSubcollection)
            .doc(targetUserId);

        final isFollowing = _localFollowingUids.contains(targetUserId) || (await followingRef.get()).exists;
        if (isFollowing) {
          yield SocialRelationType.following;
          continue;
        }

        yield SocialRelationType.none;
      }
    } catch (e) {
      debugPrint('getRelationshipStatusStream fallback: $e');
    }
  }

  // ----------------------------------------------------
  // DISCOVERY & USERS QUERY (WITH COMMUNITY SEEDS)
  // ----------------------------------------------------
  Stream<List<UserModel>> discoverUsersStream(String currentUserId) async* {
    yield _defaultSeedCreators.where((u) => u.uid != currentUserId).toList();

    try {
      await for (var snapshot in _firestore.collection(AppConstants.usersCollection).snapshots()) {
        final firestoreUsers = snapshot.docs
            .map((doc) => UserModel.fromFirestore(doc))
            .where((u) => u.uid != currentUserId && u.isDiscoveryVisible)
            .toList();

        final Map<String, UserModel> merged = {};
        for (var u in _defaultSeedCreators) {
          if (u.uid != currentUserId) merged[u.uid] = u;
        }
        for (var u in firestoreUsers) {
          if (u.uid != currentUserId) merged[u.uid] = u;
        }

        yield merged.values.toList();
      }
    } catch (e) {
      debugPrint('SocialService discoverUsersStream error: $e');
      yield _defaultSeedCreators.where((u) => u.uid != currentUserId).toList();
    }
  }

  // ----------------------------------------------------
  // RELATIONSHIP LIST STREAMS
  // ----------------------------------------------------
  Stream<List<SocialMemberModel>> getFollowersStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.followersSubcollection)
        .snapshots()
        .asyncMap((snapshot) async {
      List<SocialMemberModel> members = [];
      for (var doc in snapshot.docs) {
        final targetUid = doc.id;
        final userDoc = await _firestore.collection(AppConstants.usersCollection).doc(targetUid).get();
        if (userDoc.exists) {
          members.add(SocialMemberModel.fromUserDoc(userDoc));
        }
      }
      return members;
    });
  }

  Stream<List<SocialMemberModel>> getFollowingStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.followingSubcollection)
        .snapshots()
        .asyncMap((snapshot) async {
      List<SocialMemberModel> members = [];
      for (var doc in snapshot.docs) {
        final targetUid = doc.id;
        final userDoc = await _firestore.collection(AppConstants.usersCollection).doc(targetUid).get();
        if (userDoc.exists) {
          members.add(SocialMemberModel.fromUserDoc(userDoc));
        }
      }
      return members;
    });
  }

  Stream<List<SocialMemberModel>> getFriendsStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.friendsSubcollection)
        .snapshots()
        .asyncMap((snapshot) async {
      List<SocialMemberModel> members = [];
      for (var doc in snapshot.docs) {
        final targetUid = doc.id;
        final userDoc = await _firestore.collection(AppConstants.usersCollection).doc(targetUid).get();
        if (userDoc.exists) {
          members.add(SocialMemberModel.fromUserDoc(userDoc));
        }
      }
      return members;
    });
  }

  Stream<List<FriendRequestModel>> getIncomingFriendRequestsStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.friendRequestsSubcollection)
        .where('receiverId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => FriendRequestModel.fromFirestore(doc)).toList());
  }

  // ----------------------------------------------------
  // NOTIFICATIONS SYSTEM
  // ----------------------------------------------------
  Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
    String? senderId,
    String? senderAlias,
    String? senderAvatarSeed,
    required String type,
    String? targetId,
  }) async {
    try {
      final docRef = _firestore.collection(AppConstants.notificationsCollection).doc();
      final notification = NotificationModel(
        id: docRef.id,
        userId: userId,
        title: title,
        body: body,
        senderId: senderId,
        senderAlias: senderAlias,
        senderAvatarSeed: senderAvatarSeed,
        type: type,
        targetId: targetId,
        isRead: false,
        createdAt: DateTime.now(),
      );

      await docRef.set(notification.toJson());
    } catch (e) {
      debugPrint('Error sending notification: $e');
    }
  }

  Stream<List<NotificationModel>> getNotificationsStream(String userId) {
    return _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      var list = snapshot.docs.map((doc) => NotificationModel.fromFirestore(doc)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _firestore.collection(AppConstants.notificationsCollection).doc(notificationId).update({'isRead': true});
    } catch (e) {
      debugPrint('Error marking notification read: $e');
    }
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.notificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error marking all notifications read: $e');
    }
  }

  // ----------------------------------------------------
  // BLOCK & REPORT
  // ----------------------------------------------------
  Future<void> blockUser(String currentUserId, String targetUserId) async {
    try {
      final blockId = '${currentUserId}_$targetUserId';
      await _firestore.collection(AppConstants.blocksCollection).doc(blockId).set({
        'blockerId': currentUserId,
        'blockedId': targetUserId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Remove relationship
      await unfollowUser(currentUserId: currentUserId, targetUserId: targetUserId).catchError((_) {});
      await removeFriend(currentUserId: currentUserId, targetUserId: targetUserId).catchError((_) {});
    } catch (e) {
      debugPrint('Error blocking user: $e');
    }
  }

  Future<void> reportUser({
    required String reporterId,
    required String reportedUserId,
    required String reason,
    required String details,
  }) async {
    try {
      final docRef = _firestore.collection(AppConstants.reportsCollection).doc();
      await docRef.set({
        'reportId': docRef.id,
        'reporterId': reporterId,
        'reportedUserId': reportedUserId,
        'reason': reason,
        'details': details,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error reporting user: $e');
    }
  }
}
