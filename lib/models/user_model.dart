import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String anonymousAlias;
  final String bio;
  final List<String> interests;
  final String avatarSeed;
  final String profileTheme; // 'indigo', 'teal', 'midnight', 'sunset'
  final int followerCount;
  final int followingCount;
  final int friendsCount;
  final int xp;
  final int streakDays;
  final List<String> achievements;
  final bool isDiscoveryVisible;
  final bool allowFriendRequests;
  final bool pushNotificationsEnabled;
  final bool emailDigestEnabled;
  final bool isAdmin;
  final bool isSuspended;
  final bool isAnonymousAccount;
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
    this.profileTheme = 'indigo',
    this.followerCount = 0,
    this.followingCount = 0,
    this.friendsCount = 0,
    this.xp = 0,
    this.streakDays = 0,
    this.achievements = const [],
    this.isDiscoveryVisible = true,
    this.allowFriendRequests = true,
    this.pushNotificationsEnabled = true,
    this.emailDigestEnabled = false,
    this.isAdmin = false,
    this.isSuspended = false,
    this.isAnonymousAccount = false,
    required this.bookmarkedIdeaIds,
    required this.createdAt,
  });

  /// Public document fields written to `/users/{uid}` (NEVER contains private email/real name)
  Map<String, dynamic> toPublicJson() {
    return {
      'uid': uid,
      'anonymousAlias': anonymousAlias,
      'bio': bio,
      'interests': interests,
      'avatarSeed': avatarSeed.isEmpty ? uid : avatarSeed,
      'profileTheme': profileTheme,
      'followerCount': followerCount,
      'followingCount': followingCount,
      'friendsCount': friendsCount,
      'xp': xp,
      'streakDays': streakDays,
      'achievements': achievements,
      'isDiscoveryVisible': isDiscoveryVisible,
      'allowFriendRequests': allowFriendRequests,
      'pushNotificationsEnabled': pushNotificationsEnabled,
      'emailDigestEnabled': emailDigestEnabled,
      'isAdmin': isAdmin,
      'isSuspended': isSuspended,
      'isAnonymousAccount': isAnonymousAccount,
      'bookmarkedIdeaIds': bookmarkedIdeaIds,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Private account fields written strictly to `/users_private/{uid}` (owner-only)
  Map<String, dynamic> toPrivateJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Full serialization preserved for backward compatibility with existing tests & exports
  Map<String, dynamic> toJson() {
    return {
      ...toPublicJson(),
      'name': name,
      'email': email,
    };
  }

  factory UserModel.fromFirestore(
    DocumentSnapshot doc, {
    Map<String, dynamic>? privateData,
  }) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return UserModel(
      uid: doc.id,
      name: (privateData?['name'] ?? data['name'] ?? '').toString(),
      email: (privateData?['email'] ?? data['email'] ?? '').toString(),
      anonymousAlias: (data['anonymousAlias'] as String?)?.isNotEmpty == true
          ? data['anonymousAlias']
          : 'Anonymous Thinker',
      bio: data['bio'] ?? '',
      interests: List<String>.from(data['interests'] ?? []),
      avatarSeed: (data['avatarSeed'] as String?)?.isNotEmpty == true
          ? data['avatarSeed']
          : doc.id,
      profileTheme: data['profileTheme'] ?? 'indigo',
      followerCount: (data['followerCount'] as num?)?.toInt() ?? 0,
      followingCount: (data['followingCount'] as num?)?.toInt() ?? 0,
      friendsCount: (data['friendsCount'] as num?)?.toInt() ?? 0,
      xp: (data['xp'] as num?)?.toInt() ?? 0,
      streakDays: (data['streakDays'] as num?)?.toInt() ?? 0,
      achievements: List<String>.from(data['achievements'] ?? []),
      isDiscoveryVisible: data['isDiscoveryVisible'] ?? true,
      allowFriendRequests: data['allowFriendRequests'] ?? true,
      pushNotificationsEnabled: data['pushNotificationsEnabled'] ?? true,
      emailDigestEnabled: data['emailDigestEnabled'] ?? false,
      isAdmin: data['isAdmin'] ?? false,
      isSuspended: data['isSuspended'] ?? false,
      isAnonymousAccount: data['isAnonymousAccount'] ?? false,
      bookmarkedIdeaIds: List<String>.from(data['bookmarkedIdeaIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? anonymousAlias,
    String? bio,
    List<String>? interests,
    String? avatarSeed,
    String? profileTheme,
    int? followerCount,
    int? followingCount,
    int? friendsCount,
    int? xp,
    int? streakDays,
    List<String>? achievements,
    bool? isDiscoveryVisible,
    bool? allowFriendRequests,
    bool? pushNotificationsEnabled,
    bool? emailDigestEnabled,
    bool? isAdmin,
    bool? isSuspended,
    bool? isAnonymousAccount,
    List<String>? bookmarkedIdeaIds,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      anonymousAlias: anonymousAlias ?? this.anonymousAlias,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
      avatarSeed: avatarSeed ?? this.avatarSeed,
      profileTheme: profileTheme ?? this.profileTheme,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      friendsCount: friendsCount ?? this.friendsCount,
      xp: xp ?? this.xp,
      streakDays: streakDays ?? this.streakDays,
      achievements: achievements ?? this.achievements,
      isDiscoveryVisible: isDiscoveryVisible ?? this.isDiscoveryVisible,
      allowFriendRequests: allowFriendRequests ?? this.allowFriendRequests,
      pushNotificationsEnabled:
          pushNotificationsEnabled ?? this.pushNotificationsEnabled,
      emailDigestEnabled: emailDigestEnabled ?? this.emailDigestEnabled,
      isAdmin: isAdmin ?? this.isAdmin,
      isSuspended: isSuspended ?? this.isSuspended,
      isAnonymousAccount: isAnonymousAccount ?? this.isAnonymousAccount,
      bookmarkedIdeaIds: bookmarkedIdeaIds ?? this.bookmarkedIdeaIds,
      createdAt: createdAt,
    );
  }
}
