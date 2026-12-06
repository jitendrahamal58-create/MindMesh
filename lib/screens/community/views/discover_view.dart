import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/social_relationship_model.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/social_service.dart';
import '../../../widgets/design_system/empty_state.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/mindmesh_avatar.dart';
import '../../../widgets/social_buttons.dart';

class DiscoverView extends StatefulWidget {
  const DiscoverView({super.key});

  @override
  State<DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<DiscoverView> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.primary));
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: TextField(
                onChanged: (val) =>
                    setState(() => _searchQuery = val.toLowerCase().trim()),
                decoration: InputDecoration(
                  hintText: 'Search real anonymous creators by alias, bio, or interest...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppTheme.primary),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() => _searchQuery = ''),
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<UserModel>>(
                stream: socialService.discoverUsersStream(currentUser.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child:
                            CircularProgressIndicator(color: AppTheme.primary));
                  }

                  final allUsers = snapshot.data ?? [];
                  final filtered = allUsers.where((u) {
                    if (_searchQuery.isEmpty) return true;
                    return u.anonymousAlias
                            .toLowerCase()
                            .contains(_searchQuery) ||
                        u.bio.toLowerCase().contains(_searchQuery) ||
                        u.interests.any(
                            (i) => i.toLowerCase().contains(_searchQuery));
                  }).toList();

                  if (filtered.isEmpty) {
                    return const MindMeshEmptyState(
                      icon: Icons.person_search_outlined,
                      title: 'No discoverable creators found',
                      subtitle:
                          'MindMesh never shows fake seed accounts here. As real members join and enable discovery visibility, they will appear here.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _CreatorDiscoveryCard(
                        currentUser: currentUser,
                        targetUser: filtered[index],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreatorDiscoveryCard extends StatelessWidget {
  final UserModel currentUser;
  final UserModel targetUser;

  const _CreatorDiscoveryCard({
    required this.currentUser,
    required this.targetUser,
  });

  @override
  Widget build(BuildContext context) {
    final socialService = Provider.of<SocialService>(context, listen: false);

    return PremiumGlassCard(
      onTap: () => context.push('/user-profile/${targetUser.uid}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MindMeshAvatar(
                seed: targetUser.avatarSeed,
                radius: 24,
                showBorder: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      targetUser.anonymousAlias,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: AppTheme.deepIndigo,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${targetUser.followerCount} followers · ${targetUser.friendsCount} friends',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (targetUser.bio.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              targetUser.bio,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
          if (targetUser.interests.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: targetUser.interests.map((interest) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$interest',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          // Separate Follow stream & Friendship stream
          Row(
            children: [
              StreamBuilder<bool>(
                stream: socialService.isFollowingStream(
                  currentUser.uid,
                  targetUser.uid,
                ),
                builder: (context, followSnap) {
                  final isFollowing = followSnap.data ?? false;
                  return FollowButton(
                    isFollowing: isFollowing,
                    isCompact: true,
                    onPressed: () async {
                      try {
                        if (isFollowing) {
                          await socialService.unfollowUser(
                            currentUserId: currentUser.uid,
                            targetUserId: targetUser.uid,
                          );
                        } else {
                          await socialService.followUser(
                            currentUserId: currentUser.uid,
                            currentUserAlias: currentUser.anonymousAlias,
                            currentUserAvatarSeed: currentUser.avatarSeed,
                            targetUserId: targetUser.uid,
                            targetUserAlias: targetUser.anonymousAlias,
                            targetUserAvatarSeed: targetUser.avatarSeed,
                          );
                        }
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Follow failed: $e'),
                              backgroundColor: AppTheme.error),
                        );
                      }
                    },
                  );
                },
              ),
              const SizedBox(width: 10),
              if (targetUser.allowFriendRequests)
                StreamBuilder<SocialRelationType>(
                  stream: socialService.getRelationshipStatusStream(
                    currentUserId: currentUser.uid,
                    targetUserId: targetUser.uid,
                  ),
                  builder: (context, relSnap) {
                    final status = relSnap.data ?? SocialRelationType.none;
                    return FriendRequestButton(
                      relationType: status,
                      onAddFriend: () async {
                        try {
                          await socialService.sendFriendRequest(
                            currentUserId: currentUser.uid,
                            currentUserAlias: currentUser.anonymousAlias,
                            currentUserAvatarSeed: currentUser.avatarSeed,
                            targetUserId: targetUser.uid,
                            targetUserAlias: targetUser.anonymousAlias,
                            targetUserAvatarSeed: targetUser.avatarSeed,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Friend request sent.')),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('Request failed: $e'),
                                backgroundColor: AppTheme.error),
                          );
                        }
                      },
                      onCancelRequest: () async {
                        await socialService.cancelOutgoingFriendRequest(
                          currentUserId: currentUser.uid,
                          targetUserId: targetUser.uid,
                        );
                      },
                      onAcceptRequest: () async {
                        await socialService.acceptFriendRequest(
                          currentUserId: currentUser.uid,
                          currentUserAlias: currentUser.anonymousAlias,
                          currentUserAvatarSeed: currentUser.avatarSeed,
                          senderId: targetUser.uid,
                          senderAlias: targetUser.anonymousAlias,
                          senderAvatarSeed: targetUser.avatarSeed,
                        );
                      },
                      onMessageFriend: () => context.push(
                        '/chat/${targetUser.uid}',
                        extra: {'targetUserAlias': targetUser.anonymousAlias},
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
