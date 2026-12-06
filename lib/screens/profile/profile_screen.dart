import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/community_group_model.dart';
import '../../models/idea_model.dart';
import '../../models/social_relationship_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/idea_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/idea_card.dart';
import '../../widgets/mindmesh_avatar.dart';
import '../../widgets/social_buttons.dart';

class ProfileScreen extends StatefulWidget {
  final String? targetUserId;
  const ProfileScreen({super.key, this.targetUserId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showEditProfileModal(BuildContext context, UserModel user) {
    final aliasCtrl = TextEditingController(text: user.anonymousAlias);
    final bioCtrl = TextEditingController(text: user.bio);
    final interestsCtrl = TextEditingController(text: user.interests.join(', '));
    String avatarSeed = user.avatarSeed;
    String themeKey = user.profileTheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setMState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Edit Anonymous Profile',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MindMeshAvatar(seed: avatarSeed, radius: 30, showBorder: true),
                      const SizedBox(width: 14),
                      OutlinedButton.icon(
                        onPressed: () => setMState(() {
                          avatarSeed = AuthService.generateAnonymousAlias();
                        }),
                        icon: const Icon(Icons.shuffle_rounded, size: 16),
                        label: const Text('Randomize Avatar'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: aliasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Public Anonymous Alias',
                    prefixIcon: Icon(Icons.shield_outlined, color: AppTheme.primary),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bioCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Short Bio',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: interestsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Interests (comma separated)',
                    hintText: 'AI, Design, Sustainability, Research',
                    prefixIcon: Icon(Icons.tag_rounded, color: AppTheme.primary),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Profile Banner Theme',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['indigo', 'teal', 'midnight', 'sunset'].map((t) {
                    return ChoiceChip(
                      label: Text(t[0].toUpperCase() + t.substring(1)),
                      selected: themeKey == t,
                      selectedColor: AppTheme.primary,
                      labelStyle: TextStyle(
                        color: themeKey == t ? Colors.white : AppTheme.textMain,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setMState(() => themeKey = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    final auth = Provider.of<AuthService>(context, listen: false);
                    final interests = interestsCtrl.text
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    await auth.updateProfileInfo(
                      bio: bioCtrl.text.trim(),
                      interests: interests,
                      alias: aliasCtrl.text.trim(),
                      avatarSeed: avatarSeed,
                      profileTheme: themeKey,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final ideaService = Provider.of<IdeaService>(context, listen: false);
    final currentUser = authService.currentUser;

    final isOwnProfile =
        widget.targetUserId == null || widget.targetUserId == currentUser?.uid;
    final profileUid = isOwnProfile ? currentUser?.uid : widget.targetUserId;

    if (currentUser == null || profileUid == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }

    final content = StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(profileUid)
          .snapshots(),
      builder: (context, userSnap) {
        if (userSnap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary));
        }
        if (!userSnap.hasData || !userSnap.data!.exists) {
          return const MindMeshEmptyState(
            icon: Icons.person_off_outlined,
            title: 'Profile not found',
            subtitle: 'This anonymous profile is no longer available.',
          );
        }

        final profileUser = UserModel.fromFirestore(userSnap.data!);

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1020),
            child: Column(
              children: [
                // Premium Themed Profile Header
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: AppTheme.profileGradient(profileUser.profileTheme),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MindMeshAvatar(
                            seed: profileUser.avatarSeed,
                            radius: 36,
                            showBorder: true,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profileUser.anonymousAlias,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  profileUser.bio.isNotEmpty
                                      ? profileUser.bio
                                      : 'Anonymous MindMesh thinker — real identity protected.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 13.5,
                                    height: 1.4,
                                  ),
                                ),
                                if (profileUser.interests.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: profileUser.interests.map((tag) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '#$tag',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (isOwnProfile)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Share Profile',
                                  icon: const Icon(Icons.share_outlined,
                                      color: Colors.white),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(
                                      text:
                                          'MindMesh Creator: ${profileUser.anonymousAlias}',
                                    ));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Profile alias copied to clipboard.')),
                                    );
                                  },
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _showEditProfileModal(
                                      context, profileUser),
                                  icon: const Icon(Icons.edit_outlined, size: 16),
                                  label: const Text('Edit'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: AppTheme.deepIndigo,
                                  ),
                                ),
                              ],
                            )
                          else
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded,
                                  color: Colors.white),
                              onSelected: (val) async {
                                if (val == 'block') {
                                  await socialService.blockUser(
                                    currentUser.uid,
                                    profileUser.uid,
                                    targetAlias: profileUser.anonymousAlias,
                                  );
                                  if (!context.mounted) return;
                                  context.pop();
                                } else if (val == 'report') {
                                  await socialService.reportUser(
                                    reporterId: currentUser.uid,
                                    reportedUserId: profileUser.uid,
                                    reason: 'Profile Report',
                                    details:
                                        'Reported profile ${profileUser.anonymousAlias}',
                                  );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Profile reported.')),
                                  );
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'report',
                                    child: Text('Report Creator')),
                                PopupMenuItem(
                                  value: 'block',
                                  child: Text('Block Creator',
                                      style: TextStyle(color: AppTheme.error)),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _StatItem(
                                label: 'Followers',
                                value: '${profileUser.followerCount}'),
                            _StatItem(
                                label: 'Following',
                                value: '${profileUser.followingCount}'),
                            _StatItem(
                                label: 'Friends',
                                value: '${profileUser.friendsCount}'),
                            _StatItem(
                                label: 'Contribution XP',
                                value: '${profileUser.xp}'),
                          ],
                        ),
                      ),
                      if (!isOwnProfile) ...[
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            StreamBuilder<bool>(
                              stream: socialService.isFollowingStream(
                                currentUser.uid,
                                profileUser.uid,
                              ),
                              builder: (context, fSnap) {
                                final isFollowing = fSnap.data ?? false;
                                return FollowButton(
                                  isFollowing: isFollowing,
                                  onPressed: () {
                                    if (isFollowing) {
                                      socialService.unfollowUser(
                                        currentUserId: currentUser.uid,
                                        targetUserId: profileUser.uid,
                                      );
                                    } else {
                                      socialService.followUser(
                                        currentUserId: currentUser.uid,
                                        currentUserAlias:
                                            currentUser.anonymousAlias,
                                        currentUserAvatarSeed:
                                            currentUser.avatarSeed,
                                        targetUserId: profileUser.uid,
                                        targetUserAlias:
                                            profileUser.anonymousAlias,
                                        targetUserAvatarSeed:
                                            profileUser.avatarSeed,
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                            const SizedBox(width: 12),
                            if (profileUser.allowFriendRequests)
                              StreamBuilder<SocialRelationType>(
                                stream:
                                    socialService.getRelationshipStatusStream(
                                  currentUserId: currentUser.uid,
                                  targetUserId: profileUser.uid,
                                ),
                                builder: (context, rSnap) {
                                  final rel =
                                      rSnap.data ?? SocialRelationType.none;
                                  return FriendRequestButton(
                                    relationType: rel,
                                    onAddFriend: () =>
                                        socialService.sendFriendRequest(
                                      currentUserId: currentUser.uid,
                                      currentUserAlias:
                                          currentUser.anonymousAlias,
                                      currentUserAvatarSeed:
                                          currentUser.avatarSeed,
                                      targetUserId: profileUser.uid,
                                      targetUserAlias:
                                          profileUser.anonymousAlias,
                                      targetUserAvatarSeed:
                                          profileUser.avatarSeed,
                                    ),
                                    onAcceptRequest: () =>
                                        socialService.acceptFriendRequest(
                                      currentUserId: currentUser.uid,
                                      currentUserAlias:
                                          currentUser.anonymousAlias,
                                      currentUserAvatarSeed:
                                          currentUser.avatarSeed,
                                      senderId: profileUser.uid,
                                      senderAlias: profileUser.anonymousAlias,
                                      senderAvatarSeed: profileUser.avatarSeed,
                                    ),
                                    onCancelRequest: () => socialService
                                        .cancelOutgoingFriendRequest(
                                      currentUserId: currentUser.uid,
                                      targetUserId: profileUser.uid,
                                    ),
                                    onMessageFriend: () => context.push(
                                      '/chat/${profileUser.uid}',
                                      extra: {
                                        'targetUserAlias':
                                            profileUser.anonymousAlias,
                                      },
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Tabs
                TabBar(
                  controller: _tabController,
                  labelColor: AppTheme.primary,
                  unselectedLabelColor: AppTheme.textMuted,
                  indicatorColor: AppTheme.primary,
                  tabs: [
                    const Tab(text: 'Published Ideas'),
                    const Tab(text: 'Achievements & XP'),
                    Tab(text: isOwnProfile ? 'Privacy & Saved' : 'About'),
                  ],
                ),

                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Published Ideas
                      StreamBuilder<List<IdeaModel>>(
                        stream:
                            ideaService.getIdeasByAuthorStream(profileUser.uid),
                        builder: (context, snap) {
                          final ideas = snap.data ?? [];
                          if (ideas.isEmpty) {
                            return MindMeshEmptyState(
                              icon: Icons.lightbulb_outline_rounded,
                              title: 'No published ideas yet',
                              subtitle: isOwnProfile
                                  ? 'Share your first anonymous idea to start earning XP and feedback.'
                                  : 'This creator has not published any public ideas yet.',
                              actionLabel: isOwnProfile ? 'Share Idea' : null,
                              onAction: isOwnProfile
                                  ? () => context.push('/create')
                                  : null,
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: ideas.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) {
                              final idea = ideas[i];
                              return MindMeshIdeaCard(
                                idea: idea,
                                currentUserId: currentUser.uid,
                                isBookmarked: currentUser.bookmarkedIdeaIds
                                    .contains(idea.id),
                                variant: IdeaCardVariant.compact,
                                onUpvote: () => ideaService.toggleUpvote(
                                    idea.id, currentUser.uid),
                                onBookmark: () => ideaService.toggleBookmark(
                                    currentUser.uid, idea.id),
                              );
                            },
                          );
                        },
                      ),

                      // Achievements & Gamification
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          PremiumGlassCard(
                            margin: const EdgeInsets.only(bottom: 14),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primarySoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(Icons.emoji_events_outlined,
                                      color: AppTheme.primary),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${profileUser.xp} Total Contribution XP',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          color: AppTheme.deepIndigo,
                                        ),
                                      ),
                                      Text(
                                        '${profileUser.achievements.length} of ${AchievementDefinition.catalog.length} badges unlocked',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...AchievementDefinition.catalog.map((ach) {
                            final unlocked =
                                profileUser.achievements.contains(ach.id);
                            return PremiumGlassCard(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Icon(
                                    unlocked
                                        ? Icons.verified_rounded
                                        : Icons.lock_outline_rounded,
                                    color: unlocked
                                        ? AppTheme.secondary
                                        : AppTheme.textSubtle,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ach.title,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: unlocked
                                                ? AppTheme.deepIndigo
                                                : AppTheme.textMuted,
                                          ),
                                        ),
                                        Text(
                                          ach.description,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: unlocked
                                          ? AppTheme.secondarySoft
                                          : AppTheme.background,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '+${ach.xpReward} XP',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: unlocked
                                            ? const Color(0xFF0F766E)
                                            : AppTheme.textSubtle,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),

                      // Privacy / Saved / Quick Actions
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          const PremiumGlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.shield_outlined,
                                        color: AppTheme.secondary),
                                    SizedBox(width: 8),
                                    Text(
                                      'Strict Identity Separation',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15.5,
                                        color: AppTheme.deepIndigo,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Private account credentials (email, real name, Firebase Auth tokens) are stored in an owner-only private collection and never shown publicly.',
                                  style: TextStyle(
                                    color: AppTheme.textMuted,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isOwnProfile) ...[
                            const SizedBox(height: 14),
                            PremiumGlassCard(
                              child: Column(
                                children: [
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.bookmark_rounded,
                                        color: AppTheme.primary),
                                    title: Text(
                                      'Private Saved Ideas (${currentUser.bookmarkedIdeaIds.length})',
                                    ),
                                    trailing: const Icon(
                                        Icons.chevron_right_rounded),
                                    onTap: () => context.go('/saved'),
                                  ),
                                  const Divider(height: 1),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.settings_outlined,
                                        color: AppTheme.primary),
                                    title: const Text('Settings & Privacy'),
                                    trailing: const Icon(
                                        Icons.chevron_right_rounded),
                                    onTap: () => context.go('/settings'),
                                  ),
                                  const Divider(height: 1),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.logout_rounded,
                                        color: AppTheme.error),
                                    title: const Text(
                                      'Sign Out',
                                      style: TextStyle(
                                        color: AppTheme.error,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    onTap: () async {
                                      await authService.signOut();
                                      if (!context.mounted) return;
                                      context.go('/login');
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (isOwnProfile) {
      return MindMeshShell(
        activeRoute: '/profile',
        pageTitle: 'Creator Profile',
        child: content,
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Anonymous Creator Profile')),
      body: content,
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}
