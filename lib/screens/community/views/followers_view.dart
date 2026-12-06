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

class FollowersView extends StatelessWidget {
  const FollowersView({super.key});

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
      stream: socialService.getFollowersStream(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary));
        }

        final followers = snapshot.data ?? [];
        if (followers.isEmpty) {
          return const MindMeshEmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No followers yet',
            subtitle:
                'Publish compelling anonymous ideas and engage in discussions to attract followers.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: followers.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final member = followers[i];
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
                                  : 'Following your ideas',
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
                      const Icon(Icons.chevron_right_rounded,
                          color: AppTheme.textSubtle),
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
