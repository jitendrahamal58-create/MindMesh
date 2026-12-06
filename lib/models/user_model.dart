import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String anonymousAlias;
  final String bio;
  final List<String> interests;
  final String avatarSeed;
  final int followerCount;
  final int followingCount;
  final int friendsCount;
  final bool isDiscoveryVisible;
  final bool allowFriendRequests;
  final bool isAdmin;
  final List<String> bookmarkedIdeaIds;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.anonymousAlias,
    this.bio = '',
    this.interests = const [],
    this.avatarSeed = '',
    this.followerCount = 0,
    this.followingCount = 0,
    this.friendsCount = 0,
    this.isDiscoveryVisible = true,
    this.allowFriendRequests = true,
    this.isAdmin = false,
    required this.bookmarkedIdeaIds,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'anonymousAlias': anonymousAlias,
      'bio': bio,
      'interests': interests,
      'avatarSeed': avatarSeed.isEmpty ? uid : avatarSeed,
      'followerCount': followerCount,
      'followingCount': followingCount,
      'friendsCount': friendsCount,
      'isDiscoveryVisible': isDiscoveryVisible,
      'allowFriendRequests': allowFriendRequests,
      'isAdmin': isAdmin,
      'bookmarkedIdeaIds': bookmarkedIdeaIds,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = (doc.data() as Map<String, dynamic>?) ?? {};
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      anonymousAlias: data['anonymousAlias'] ?? 'Anonymous Thinker',
      bio: data['bio'] ?? '',
      interests: List<String>.from(data['interests'] ?? []),
      avatarSeed: (data['avatarSeed'] as String?)?.isNotEmpty == true ? data['avatarSeed'] : doc.id,
      followerCount: data['followerCount'] ?? 0,
      followingCount: data['followingCount'] ?? 0,
      friendsCount: data['friendsCount'] ?? 0,
      isDiscoveryVisible: data['isDiscoveryVisible'] ?? true,
      allowFriendRequests: data['allowFriendRequests'] ?? true,
      isAdmin: data['isAdmin'] ?? false,
      bookmarkedIdeaIds: List<String>.from(data['bookmarkedIdeaIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  UserModel copyWith({
    String? name,
    String? anonymousAlias,
    String? bio,
    List<String>? interests,
    String? avatarSeed,
    int? followerCount,
    int? followingCount,
    int? friendsCount,
    bool? isDiscoveryVisible,
    bool? allowFriendRequests,
    bool? isAdmin,
    List<String>? bookmarkedIdeaIds,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      anonymousAlias: anonymousAlias ?? this.anonymousAlias,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
      avatarSeed: avatarSeed ?? this.avatarSeed,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      friendsCount: friendsCount ?? this.friendsCount,
      isDiscoveryVisible: isDiscoveryVisible ?? this.isDiscoveryVisible,
      allowFriendRequests: allowFriendRequests ?? this.allowFriendRequests,
      isAdmin: isAdmin ?? this.isAdmin,
      bookmarkedIdeaIds: bookmarkedIdeaIds ?? this.bookmarkedIdeaIds,
      createdAt: createdAt,
    );
  }
}
