import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/social_service.dart';
import '../../../models/social_relationship_model.dart';
import '../../../widgets/mindmesh_avatar.dart';
import '../../../widgets/social_buttons.dart';
import '../../../widgets/glass_card.dart';
import '../../../core/theme/app_theme.dart';

class FollowersView extends StatelessWidget {
  const FollowersView({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
    }

    return StreamBuilder<List<SocialMemberModel>>(
      stream: socialService.getFollowersStream(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
        }

        final followers = snapshot.data ?? [];

        if (followers.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('👥', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                const Text(
                  'No followers yet',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Share innovative ideas to attract anonymous followers!',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: followers.length,
          itemBuilder: (context, index) {
            final member = followers[index];
            return PremiumGlassCard(
              margin: const EdgeInsets.only(bottom: 12),
              onTap: () => context.push('/user-profile/${member.uid}'),
              child: Row(
                children: [
                  MindMeshAvatar(seed: member.avatarSeed, radius: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.anonymousAlias,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textMain),
                        ),
                        if (member.bio.isNotEmpty)
                          Text(
                            member.bio,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  StreamBuilder<SocialRelationType>(
                    stream: socialService.getRelationshipStatusStream(
                      currentUserId: currentUser.uid,
                      targetUserId: member.uid,
                    ),
                    builder: (context, statusSnapshot) {
                      final status = statusSnapshot.data ?? SocialRelationType.none;
                      final isFollowingBack = status == SocialRelationType.following || status == SocialRelationType.friends;

                      return FollowButton(
                        isFollowing: isFollowingBack,
                        isCompact: true,
                        onPressed: () async {
                          if (isFollowingBack) {
                            await socialService.unfollowUser(
                              currentUserId: currentUser.uid,
                              targetUserId: member.uid,
                            );
                          } else {
                            await socialService.followUser(
                              currentUserId: currentUser.uid,
                              currentUserAlias: currentUser.anonymousAlias,
                              currentUserAvatarSeed: currentUser.avatarSeed,
                              targetUserId: member.uid,
                              targetUserAlias: member.anonymousAlias,
                              targetUserAvatarSeed: member.avatarSeed,
                            );
                          }
                        },
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
