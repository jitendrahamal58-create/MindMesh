import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/notification_model.dart';
import '../models/social_relationship_model.dart';
import '../models/user_model.dart';

class SocialService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ----------------------------------------------------
  // FOLLOW & UNFOLLOW (Strictly separated from Friendship)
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

    final batch = _firestore.batch();
    final currentUserRef =
        _firestore.collection(AppConstants.usersCollection).doc(currentUserId);
    final targetUserRef =
        _firestore.collection(AppConstants.usersCollection).doc(targetUserId);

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

    await batch.commit();

    // Update target counter cleanly (handled by Cloud Function in prod, fallback here if permitted)
    await targetUserRef
        .update({'followerCount': FieldValue.increment(1)})
        .catchError((_) {});

    await sendNotification(
      userId: targetUserId,
      title: 'New Follower',
      body: '$currentUserAlias started following your anonymous ideas.',
      senderId: currentUserId,
      senderAlias: currentUserAlias,
      senderAvatarSeed: currentUserAvatarSeed,
      type: 'follower',
      targetId: currentUserId,
    );
    notifyListeners();
  }

  Future<void> unfollowUser({
    required String currentUserId,
    required String targetUserId,
  }) async {
    final batch = _firestore.batch();
    final currentUserRef =
        _firestore.collection(AppConstants.usersCollection).doc(currentUserId);
    final targetUserRef =
        _firestore.collection(AppConstants.usersCollection).doc(targetUserId);

    batch.delete(currentUserRef
        .collection(AppConstants.followingSubcollection)
        .doc(targetUserId));
    batch.delete(targetUserRef
        .collection(AppConstants.followersSubcollection)
        .doc(currentUserId));
    batch.update(currentUserRef, {'followingCount': FieldValue.increment(-1)});

    await batch.commit();
    await targetUserRef
        .update({'followerCount': FieldValue.increment(-1)})
        .catchError((_) {});
    notifyListeners();
  }

  Stream<Set<String>> getFollowingIdsStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.followingSubcollection)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet());
  }

  // ----------------------------------------------------
  // FRIEND REQUEST & MUTUAL FRIENDSHIP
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

    final requestId = '${currentUserId}_$targetUserId';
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
    batch.set(
      _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUserId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId),
      requestModel.toJson(),
    );
    batch.set(
      _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendRequestsSubcollection)
          .doc(requestId),
      requestModel.toJson(),
    );
    await batch.commit();

    await sendNotification(
      userId: targetUserId,
      title: 'Friend Request',
      body: '$currentUserAlias sent you an anonymous friend request.',
      senderId: currentUserId,
      senderAlias: currentUserAlias,
      senderAvatarSeed: currentUserAvatarSeed,
      type: 'friend_request',
      targetId: currentUserId,
    );
    notifyListeners();
  }

  Future<void> cancelOutgoingFriendRequest({
    required String currentUserId,
    required String targetUserId,
  }) async {
    final requestId = '${currentUserId}_$targetUserId';
    final batch = _firestore.batch();
    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(currentUserId)
        .collection(AppConstants.friendRequestsSubcollection)
        .doc(requestId));
    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(targetUserId)
        .collection(AppConstants.friendRequestsSubcollection)
        .doc(requestId));
    await batch.commit();
    notifyListeners();
  }

  Future<void> acceptFriendRequest({
    required String currentUserId,
    required String currentUserAlias,
    required String currentUserAvatarSeed,
    required String senderId,
    required String senderAlias,
    required String senderAvatarSeed,
  }) async {
    final requestId = '${senderId}_$currentUserId';
    final batch = _firestore.batch();

    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(currentUserId)
        .collection(AppConstants.friendRequestsSubcollection)
        .doc(requestId));
    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(senderId)
        .collection(AppConstants.friendRequestsSubcollection)
        .doc(requestId));

    final now = FieldValue.serverTimestamp();
    batch.set(
      _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .collection(AppConstants.friendsSubcollection)
          .doc(senderId),
      {
        'uid': senderId,
        'anonymousAlias': senderAlias,
        'avatarSeed': senderAvatarSeed,
        'createdAt': now,
      },
    );
    batch.set(
      _firestore
          .collection(AppConstants.usersCollection)
          .doc(senderId)
          .collection(AppConstants.friendsSubcollection)
          .doc(currentUserId),
      {
        'uid': currentUserId,
        'anonymousAlias': currentUserAlias,
        'avatarSeed': currentUserAvatarSeed,
        'createdAt': now,
      },
    );
    batch.update(
      _firestore.collection(AppConstants.usersCollection).doc(currentUserId),
      {'friendsCount': FieldValue.increment(1)},
    );

    await batch.commit();
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(senderId)
        .update({'friendsCount': FieldValue.increment(1)})
        .catchError((_) {});

    await sendNotification(
      userId: senderId,
      title: 'Friend Request Accepted',
      body: '$currentUserAlias accepted your anonymous friend request.',
      senderId: currentUserId,
      senderAlias: currentUserAlias,
      senderAvatarSeed: currentUserAvatarSeed,
      type: 'friend_accept',
      targetId: currentUserId,
    );
    notifyListeners();
  }

  Future<void> declineFriendRequest({
    required String currentUserId,
    required String senderId,
  }) async {
    final requestId = '${senderId}_$currentUserId';
    final batch = _firestore.batch();
    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(currentUserId)
        .collection(AppConstants.friendRequestsSubcollection)
        .doc(requestId));
    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(senderId)
        .collection(AppConstants.friendRequestsSubcollection)
        .doc(requestId));
    await batch.commit();
    notifyListeners();
  }

  Future<void> removeFriend({
    required String currentUserId,
    required String targetUserId,
  }) async {
    final batch = _firestore.batch();
    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(currentUserId)
        .collection(AppConstants.friendsSubcollection)
        .doc(targetUserId));
    batch.delete(_firestore
        .collection(AppConstants.usersCollection)
        .doc(targetUserId)
        .collection(AppConstants.friendsSubcollection)
        .doc(currentUserId));
    batch.update(
      _firestore.collection(AppConstants.usersCollection).doc(currentUserId),
      {'friendsCount': FieldValue.increment(-1)},
    );
    await batch.commit();
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(targetUserId)
        .update({'friendsCount': FieldValue.increment(-1)})
        .catchError((_) {});
    notifyListeners();
  }

  // ----------------------------------------------------
  // RELATIONSHIP STATUS STREAM (Real Firestore Only)
  // ----------------------------------------------------
  Stream<SocialRelationType> getRelationshipStatusStream({
    required String currentUserId,
    required String targetUserId,
  }) async* {
    if (currentUserId == targetUserId) {
      yield SocialRelationType.none;
      return;
    }

    final userRef =
        _firestore.collection(AppConstants.usersCollection).doc(currentUserId);
    final friendsRef =
        userRef.collection(AppConstants.friendsSubcollection).doc(targetUserId);

    await for (final friendSnap in friendsRef.snapshots()) {
      if (friendSnap.exists) {
        yield SocialRelationType.friends;
        continue;
      }

      final reqSent = await userRef
          .collection(AppConstants.friendRequestsSubcollection)
          .doc('${currentUserId}_$targetUserId')
          .get();
      if (reqSent.exists) {
        yield SocialRelationType.requested;
        continue;
      }

      final reqReceived = await userRef
          .collection(AppConstants.friendRequestsSubcollection)
          .doc('${targetUserId}_$currentUserId')
          .get();
      if (reqReceived.exists) {
        yield SocialRelationType.receivedRequest;
        continue;
      }

      final following = await userRef
          .collection(AppConstants.followingSubcollection)
          .doc(targetUserId)
          .get();
      if (following.exists) {
        yield SocialRelationType.following;
        continue;
      }

      yield SocialRelationType.none;
    }
  }

  /// Independent stream to check Following separately from Friendship
  Stream<bool> isFollowingStream(String currentUserId, String targetUserId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(currentUserId)
        .collection(AppConstants.followingSubcollection)
        .doc(targetUserId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  // ----------------------------------------------------
  // REAL CREATOR DISCOVERY (NO HARDCODED FAKE PROFILES)
  // ----------------------------------------------------
  Stream<List<UserModel>> discoverUsersStream(String currentUserId, {int limit = 40}) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .where('isDiscoveryVisible', isEqualTo: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .where((u) => u.uid != currentUserId && !u.isSuspended)
          .toList();
    });
  }

  // ----------------------------------------------------
  // RELATIONSHIP LIST STREAMS
  // ----------------------------------------------------
  Stream<List<SocialMemberModel>> getFollowersStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.followersSubcollection)
        .limit(50)
        .snapshots()
        .asyncMap((snapshot) async {
      final members = <SocialMemberModel>[];
      for (final doc in snapshot.docs) {
        final userDoc = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(doc.id)
            .get();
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
        .limit(50)
        .snapshots()
        .asyncMap((snapshot) async {
      final members = <SocialMemberModel>[];
      for (final doc in snapshot.docs) {
        final userDoc = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(doc.id)
            .get();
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
        .limit(50)
        .snapshots()
        .asyncMap((snapshot) async {
      final members = <SocialMemberModel>[];
      for (final doc in snapshot.docs) {
        final userDoc = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(doc.id)
            .get();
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
        .map((snap) =>
            snap.docs.map((d) => FriendRequestModel.fromFirestore(d)).toList());
  }

  Stream<List<FriendRequestModel>> getOutgoingFriendRequestsStream(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.friendRequestsSubcollection)
        .where('senderId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => FriendRequestModel.fromFirestore(d)).toList());
  }

  // ----------------------------------------------------
  // NOTIFICATIONS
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
      final docRef =
          _firestore.collection(AppConstants.notificationsCollection).doc();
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
      await docRef.set({
        ...notification.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('SocialService sendNotification notice: $e');
    }
  }

  Stream<List<NotificationModel>> getNotificationsStream(String userId) {
    return _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .limit(60)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => NotificationModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<int> getUnreadNotificationCountStream(String userId) {
    return _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore
        .collection(AppConstants.notificationsCollection)
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    final snapshot = await _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    if (snapshot.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ----------------------------------------------------
  // BLOCK & REPORT
  // ----------------------------------------------------
  Future<void> blockUser(String currentUserId, String targetUserId, {String targetAlias = ''}) async {
    final blockId = '${currentUserId}_$targetUserId';
    await _firestore.collection(AppConstants.blocksCollection).doc(blockId).set({
      'blockerId': currentUserId,
      'blockedId': targetUserId,
      'blockedAlias': targetAlias,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await unfollowUser(currentUserId: currentUserId, targetUserId: targetUserId)
        .catchError((_) {});
    await removeFriend(currentUserId: currentUserId, targetUserId: targetUserId)
        .catchError((_) {});
  }

  Future<void> unblockUser(String currentUserId, String targetUserId) async {
    final blockId = '${currentUserId}_$targetUserId';
    await _firestore.collection(AppConstants.blocksCollection).doc(blockId).delete();
  }

  Stream<List<Map<String, dynamic>>> getBlockedUsersStream(String currentUserId) {
    return _firestore
        .collection(AppConstants.blocksCollection)
        .where('blockerId', isEqualTo: currentUserId)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  Future<void> reportUser({
    required String reporterId,
    required String reportedUserId,
    required String reason,
    required String details,
    String? targetIdeaId,
  }) async {
    final docRef = _firestore.collection(AppConstants.reportsCollection).doc();
    await docRef.set({
      'reportId': docRef.id,
      'reporterId': reporterId,
      'reportedUserId': reportedUserId,
      'targetIdeaId': targetIdeaId,
      'reason': reason,
      'details': details,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
