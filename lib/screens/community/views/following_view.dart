import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/social_relationship_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/social_service.dart';
import '../../../widgets/design_system/empty_state.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/mindmesh_avatar.dart';

class FollowingView extends StatelessWidget {
  const FollowingView({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final user = authService.currentUser;

    if (user == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.primary));
    }

    return StreamBuilder<List<SocialMemberModel>>(
      stream: socialService.getFollowingStream(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary));
        }

        final following = snapshot.data ?? [];
        if (following.isEmpty) {
          return const MindMeshEmptyState(
            icon: Icons.person_add_alt_outlined,
            title: 'Not following anyone yet',
            subtitle:
                'Follow anonymous creators in Discover to see their latest concepts in your Home feed.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: following.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final member = following[i];
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: PremiumGlassCard(
                  onTap: () => context.push('/user-profile/${member.uid}'),
                  child: Row(
                    children: [
                      MindMeshAvatar(seed: member.avatarSeed, radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.anonymousAlias,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppTheme.deepIndigo,
                              ),
                            ),
                            Text(
                              member.bio.isNotEmpty
                                  ? member.bio
                                  : 'Anonymous MindMesh creator',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => socialService.unfollowUser(
                          currentUserId: user.uid,
                          targetUserId: member.uid,
                        ),
                        child: const Text('Unfollow'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
