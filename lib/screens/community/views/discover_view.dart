import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/social_service.dart';
import '../../../models/user_model.dart';
import '../../../models/social_relationship_model.dart';
import '../../../widgets/mindmesh_avatar.dart';
import '../../../widgets/social_buttons.dart';
import '../../../widgets/glass_card.dart';
import '../../../core/theme/app_theme.dart';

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
      return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
    }

    return Column(
      children: [
        // Search Input
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.deepIndigo.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase().trim()),
              decoration: InputDecoration(
                hintText: 'Discover creators, aliases, or interests...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
            ),
          ),
        ),

        // Discover Users Stream
        Expanded(
          child: StreamBuilder<List<UserModel>>(
            stream: socialService.discoverUsersStream(currentUser.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
              }

              final allUsers = snapshot.data ?? [];
              final filteredUsers = allUsers.where((u) {
                if (_searchQuery.isEmpty) return true;
                final aliasMatch = u.anonymousAlias.toLowerCase().contains(_searchQuery);
                final bioMatch = u.bio.toLowerCase().contains(_searchQuery);
                final interestMatch = u.interests.any((i) => i.toLowerCase().contains(_searchQuery));
                return aliasMatch || bioMatch || interestMatch;
              }).toList();

              if (filteredUsers.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🪐', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      const Text(
                        'No creators found in discovery.',
                        style: TextStyle(color: AppTheme.textMuted, fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Try searching for different keywords or check back later!',
                        style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: filteredUsers.length,
                itemBuilder: (context, index) {
                  final targetUser = filteredUsers[index];
                  return _DiscoverUserCard(
                    currentUser: currentUser,
                    targetUser: targetUser,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DiscoverUserCard extends StatelessWidget {
  final UserModel currentUser;
  final UserModel targetUser;

  const _DiscoverUserCard({
    required this.currentUser,
    required this.targetUser,
  });

  @override
  Widget build(BuildContext context) {
    final socialService = Provider.of<SocialService>(context, listen: false);

    return PremiumGlassCard(
      margin: const EdgeInsets.only(bottom: 14),
      onTap: () => context.push('/user-profile/${targetUser.uid}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MindMeshAvatar(seed: targetUser.avatarSeed, radius: 26, showBorder: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      targetUser.anonymousAlias,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMain),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text('${targetUser.followerCount} followers', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                        const Text(' • ', style: TextStyle(color: AppTheme.textMuted)),
                        Text('${targetUser.friendsCount} friends', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                      ],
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
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13, height: 1.4),
            ),
          ],
          if (targetUser.interests.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: targetUser.interests.map((interest) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('#$interest', style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600)),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),

          // Relationship Action Stream
          StreamBuilder<SocialRelationType>(
            stream: socialService.getRelationshipStatusStream(
              currentUserId: currentUser.uid,
              targetUserId: targetUser.uid,
            ),
            builder: (context, statusSnapshot) {
              final status = statusSnapshot.data ?? SocialRelationType.none;
              final isFollowing = status == SocialRelationType.following || status == SocialRelationType.friends;

              return Row(
                children: [
                  FollowButton(
                    isFollowing: isFollowing,
                    isCompact: true,
                    onPressed: () async {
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
                    },
                  ),
                  const SizedBox(width: 10),
                  FriendRequestButton(
                    relationType: status,
                    onAddFriend: () async {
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
                        const SnackBar(content: Text('Friend request sent! 🤝'), duration: Duration(seconds: 2)),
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
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
