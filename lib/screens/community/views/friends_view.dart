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

class FriendsView extends StatelessWidget {
  const FriendsView({super.key});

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
      stream: socialService.getFriendsStream(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary));
        }

        final friends = snapshot.data ?? [];
        if (friends.isEmpty) {
          return const MindMeshEmptyState(
            icon: Icons.handshake_outlined,
            title: 'No mutual friends yet',
            subtitle:
                'Send friend requests in Discover to unlock private messaging and direct collaboration.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: friends.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final friend = friends[i];
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: PremiumGlassCard(
                  onTap: () => context.push('/user-profile/${friend.uid}'),
                  child: Row(
                    children: [
                      MindMeshAvatar(seed: friend.avatarSeed, radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              friend.anonymousAlias,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppTheme.deepIndigo,
                              ),
                            ),
                            if (friend.bio.isNotEmpty)
                              Text(
                                friend.bio,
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
                      ElevatedButton.icon(
                        onPressed: () => context.push(
                          '/chat/${friend.uid}',
                          extra: {'targetUserAlias': friend.anonymousAlias},
                        ),
                        icon: const Icon(Icons.forum_outlined, size: 16),
                        label: const Text('Message'),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Remove Friend',
                        icon: const Icon(Icons.person_remove_outlined,
                            color: AppTheme.error),
                        onPressed: () => socialService.removeFriend(
                          currentUserId: user.uid,
                          targetUserId: friend.uid,
                        ),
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
