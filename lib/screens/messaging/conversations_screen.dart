import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/social_relationship_model.dart';
import '../../services/auth_service.dart';
import '../../services/messaging_service.dart';
import '../../services/social_service.dart';
import '../../widgets/design_system/empty_state.dart';
import '../../widgets/design_system/mindmesh_shell.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mindmesh_avatar.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final messaging = Provider.of<MessagingService>(context, listen: false);
    final social = Provider.of<SocialService>(context, listen: false);
    final user = auth.currentUser;

    return MindMeshShell(
      activeRoute: '/messages',
      pageTitle: 'Private Friend Messages',
      child: user == null
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Quick start chat with accepted friends
                      StreamBuilder<List<SocialMemberModel>>(
                        stream: social.getFriendsStream(user.uid),
                        builder: (context, fSnap) {
                          final friends = fSnap.data ?? [];
                          if (friends.isEmpty) return const SizedBox.shrink();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Accepted Friends',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppTheme.deepIndigo,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 74,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: friends.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (context, i) {
                                    final f = friends[i];
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () => context.push(
                                        '/chat/${f.uid}',
                                        extra: {
                                          'targetUserAlias': f.anonymousAlias
                                        },
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: AppTheme.surface,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                              color: AppTheme.divider),
                                        ),
                                        child: Row(
                                          children: [
                                            MindMeshAvatar(
                                                seed: f.avatarSeed, radius: 20),
                                            const SizedBox(width: 10),
                                            Text(
                                              f.anonymousAlias,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          );
                        },
                      ),

                      const Text(
                        'Recent Conversations',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppTheme.deepIndigo,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: StreamBuilder<List<ConversationPreview>>(
                          stream: messaging.getConversationsStream(user.uid),
                          builder: (context, snap) {
                            if (snap.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(
                                    color: AppTheme.primary),
                              );
                            }
                            final convs = snap.data ?? [];
                            if (convs.isEmpty) {
                              return MindMeshEmptyState(
                                icon: Icons.forum_outlined,
                                title: 'No private messages yet',
                                subtitle:
                                    'Private 1-to-1 messaging is unlocked between accepted anonymous friends. Visit Community to connect with thinkers.',
                                actionLabel: 'Open Community',
                                onAction: () => context.go('/community'),
                              );
                            }
                            return ListView.separated(
                              itemCount: convs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, i) {
                                final c = convs[i];
                                final otherId = c.participants.firstWhere(
                                  (p) => p != user.uid,
                                  orElse: () => '',
                                );
                                final otherAlias =
                                    c.participantAliases[otherId] ??
                                        'Anonymous Friend';
                                return PremiumGlassCard(
                                  onTap: () => context.push(
                                    '/chat/$otherId',
                                    extra: {'targetUserAlias': otherAlias},
                                  ),
                                  child: Row(
                                    children: [
                                      MindMeshAvatar(
                                          seed: otherAlias, radius: 22),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              otherAlias,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: AppTheme.deepIndigo,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              c.lastMessage,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        DateFormat('MMM d · HH:mm')
                                            .format(c.updatedAt),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.textSubtle,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
