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

class RequestsView extends StatelessWidget {
  const RequestsView({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final socialService = Provider.of<SocialService>(context, listen: false);
    final user = authService.currentUser;

    if (user == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.primary));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Incoming Friend Requests',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepIndigo,
                ),
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<FriendRequestModel>>(
                stream: socialService.getIncomingFriendRequestsStream(user.uid),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.primary));
                  }
                  final incoming = snap.data ?? [];
                  if (incoming.isEmpty) {
                    return const PremiumGlassCard(
                      child: Text(
                        'No incoming friend requests right now.',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    );
                  }
                  return Column(
                    children: incoming.map((req) {
                      return PremiumGlassCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        onTap: () =>
                            context.push('/user-profile/${req.senderId}'),
                        child: Row(
                          children: [
                            MindMeshAvatar(
                                seed: req.senderAvatarSeed, radius: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    req.senderAlias,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const Text(
                                    'Wants to connect as anonymous friends',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  socialService.declineFriendRequest(
                                currentUserId: user.uid,
                                senderId: req.senderId,
                              ),
                              child: const Text('Decline'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () =>
                                  socialService.acceptFriendRequest(
                                currentUserId: user.uid,
                                currentUserAlias: user.anonymousAlias,
                                currentUserAvatarSeed: user.avatarSeed,
                                senderId: req.senderId,
                                senderAlias: req.senderAlias,
                                senderAvatarSeed: req.senderAvatarSeed,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.secondary,
                              ),
                              child: const Text('Accept'),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 26),
              const Text(
                'Sent Requests (Outgoing)',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepIndigo,
                ),
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<FriendRequestModel>>(
                stream: socialService.getOutgoingFriendRequestsStream(user.uid),
                builder: (context, snap) {
                  final outgoing = snap.data ?? [];
                  if (outgoing.isEmpty) {
                    return const MindMeshEmptyState(
                      icon: Icons.mark_email_read_outlined,
                      title: 'No pending outgoing requests',
                      subtitle:
                          'Friend requests you send to other anonymous creators will appear here until accepted or cancelled.',
                    );
                  }
                  return Column(
                    children: outgoing.map((req) {
                      return PremiumGlassCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            MindMeshAvatar(seed: req.receiverAlias, radius: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    req.receiverAlias,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const Text(
                                    'Awaiting mutual acceptance',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSubtle,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  socialService.cancelOutgoingFriendRequest(
                                currentUserId: user.uid,
                                targetUserId: req.receiverId,
                              ),
                              child: const Text('Cancel Request'),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
